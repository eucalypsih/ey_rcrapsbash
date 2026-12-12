# 






Modul-modul internal seperti `micro`, `micro/config`, `micro/buffer`, `micro/shell`, dan `micro/util` **sudah tertanam langsung di dalam program Micro** (bukan file terpisah yang perlu Anda unduh), dan seluruh daftar API serta contoh penggunaannya bisa Anda temukan melalui dokumentasi resmi maupun sistem bantuan bawaan editor:

## 1. Langsung dari Dalam Editor Micro (Paling Cepat & Offline)

Anda bisa membaca seluruh panduan pembuatan plugin dan daftar fungsi internalnya langsung di terminal:

1. Buka `micro`.
2. Tekan `Ctrl + E` untuk membuka *command bar* di bagian bawah.
3. Ketik `help plugins` lalu tekan **Enter**.

---

## 2. Dokumentasi Resmi & Kode Sumber di GitHub

* **Panduan API Plugin Lua:** Lihat file **Dokumentasi Plugins Micro di GitHub** yang merinci semua paket bawaan (`micro`, `micro/config`, `micro/buffer`, `micro/shell`, `micro/util`), *event hooks* (`onCursorUp`, `onRune`, `init`, dll.), serta fungsi-fungsi Go yang diekspos ke Lua.
* **Contoh Plugin Bawaan Micro:** Anda bisa melihat langsung kode sumber plugin standar seperti `status`, `comment`, `linter`, atau `autoclose` di folder [Runtime Plugins Micro di GitHub](https://github.com/micro-editor/micro/blob/master/runtime/help/plugins.md) untuk mempelajari cara developer Micro memanggil berbagai modul dan *method* internalnya.
* **Daftar Plugin Komunitas Resmi:** Jika ingin mencari plugin siap pakai yang dibuat pengguna lain, kunjungi halaman [Micro Plugins Directory](https://micro-editor.github.io/plugins.html) atau jalankan perintah `micro -plugin available` di terminal Anda.

---

## 3. Lokasi Folder Plugin di Komputer Anda

* **Skrip Pribadi Cepat:** `~/.config/micro/init.lua` (seperti yang sedang Anda gunakan).
* **Plugin Terinstal / Kustom Penuh:** `~/.config/micro/plug/<nama-plugin>/` (berisi `main.lua` dan `repo.json` jika Anda ingin membungkus skrip Anda menjadi plugin terpisah).

Apakah Anda ingin bantuan untuk:

* **Mengubah skrip `init.lua` Anda menjadi folder plugin mandiri** di `~/.config/micro/plug/` agar lebih modular
* **Melihat daftar fungsi spesifik** dari modul `micro/buffer` atau `micro/config` untuk ide fitur tambahan lainnya

---

<br>

---

<br>

---

qc: 
Membuat **skrip plugin Lua (`init.lua`)** sederhana agar Micro bisa menyorot pasangan kata kunci `if` / `fi` saat kursor berada di atasnya

---

aa: 
Karena API Lua pada Micro tidak memiliki fungsi untuk mewarnai karakter teks secara bebas di luar sistem *syntax highlighting* bawaan, cara paling bersih dan native untuk menyorot pasangan `if` / `fi` secara dinamis adalah memanfaatkan sistem **Buffer Message (`NewMessage`)** yang otomatis menggarisbawahi kata target.

Berikut adalah skrip `~/.config/micro/init.lua` siap pakai yang mendeteksi kata `if` atau `fi` di bawah kursor secara otomatis (baik saat bergerak dengan panah, klik mouse, maupun mengetik), melacak blok bersarang (*nested `if`*), lalu memberi garis bawah sorotan pada kata pembuka dan penutupnya:

## 1. Kode Skrip `~/.config/micro/init.lua`

Simpan kode berikut ke dalam file `~/.config/micro/init.lua`:

```lua
local buffer = import("micro/buffer")

-- Fungsi untuk mengecek apakah karakter adalah bagian dari kata (alfanumerik/underscore)
local function isWordChar(c)
    return c:match("[%w_]") ~= nil
end

-- Mengambil kata tepat di posisi kursor beserta koordinat awal & akhirnya
local function getWordUnderCursor(buf, loc)
    local line = buf:Line(loc.Y)
    local len = #line
    if len == 0 then return nil end

    -- Posisi X berbasis 0; konversi ke indeks Lua (berbasis 1)
    local idx = loc.X + 1
    if idx > len then idx = len end

    -- Jika kursor tepat di sebelah kanan kata, mundur 1 karakter
    if not isWordChar(line:sub(idx, idx)) and idx > 1 and isWordChar(line:sub(idx - 1, idx - 1)) then
        idx = idx - 1
    end

    if not isWordChar(line:sub(idx, idx)) then
        return nil
    end

    local startIdx = idx
    while startIdx > 1 and isWordChar(line:sub(startIdx - 1, startIdx - 1)) do
        startIdx = startIdx - 1
    end

    local endIdx = idx
    while endIdx < len and isWordChar(line:sub(endIdx + 1, endIdx + 1)) do
        endIdx = endIdx + 1
    end

    local word = line:sub(startIdx, endIdx)
    return word, startIdx - 1, endIdx
end

-- Mencari pasangan 'if' atau 'fi' dengan memperhitungkan blok bersarang (nested)
local function findMatchingIfFi(buf, lineNum, word)
    local totalLines = buf:LinesNum()
    local depth = 0

    if word == "if" then
        for y = lineNum, totalLines - 1 do
            local text = buf:Line(y)
            -- Iterasi tiap kata pada baris beserta posisi kolomnya
            for s, token, e in text:gmatch("()([%w_]+)()") do
                if token == "if" then
                    depth = depth + 1
                elseif token == "fi" then
                    depth = depth - 1
                    if depth == 0 then
                        return y, s - 1, e - 1
                    end
                end
            end
        end
    elseif word == "fi" then
        for y = lineNum, 0, -1 do
            local text = buf:Line(y)
            local tokens = {}
            for s, token, e in text:gmatch("()([%w_]+)()") do
                table.insert(tokens, {word = token, startX = s - 1, endX = e - 1})
            end
            -- Pindai mundur dari akhir baris ke awal baris
            for i = #tokens, 1, -1 do
                local t = tokens[i]
                if t.word == "fi" then
                    depth = depth + 1
                elseif t.word == "if" then
                    depth = depth - 1
                    if depth == 0 then
                        return y, t.startX, t.endX
                    end
                end
            end
        end
    end

    return nil
end

-- Fungsi utama untuk memperbarui sorotan
local function updateIfHighlight(bp)
    if bp == nil or bp.Buf == nil then return end
    local buf = bp.Buf

    -- Bersihkan sorotan sebelumnya milik plugin ini
    buf:ClearMessages("if_matcher")

    local loc = bp.Cursor.Loc
    local word, startX, endX = getWordUnderCursor(buf, loc)

    if word == "if" or word == "fi" then
        local matchY, matchStartX, matchEndX = findMatchingIfFi(buf, loc.Y, word)
        if matchY ~= nil then
            -- Sorot kata yang sedang disentuh kursor
            local msg1 = buffer.NewMessage("if_matcher", "", buffer.Loc(startX, loc.Y), buffer.Loc(endX, loc.Y), buffer.MTInfo)
            -- Sorot kata pasangannya
            local msg2 = buffer.NewMessage("if_matcher", "", buffer.Loc(matchStartX, matchY), buffer.Loc(matchEndX, matchY), buffer.MTInfo)
            buf:AddMessage(msg1)
            buf:AddMessage(msg2)
        end
    end
end

-- Hook ke berbagai aksi kursor dan pengetikan di Micro
function onCursorUp(bp) updateIfHighlight(bp) end
function onCursorDown(bp) updateIfHighlight(bp) end
function onCursorLeft(bp) updateIfHighlight(bp) end
function onCursorRight(bp) updateIfHighlight(bp) end
function onWordLeft(bp) updateIfHighlight(bp) end
function onWordRight(bp) updateIfHighlight(bp) end
function onStartOfLine(bp) updateIfHighlight(bp) end
function onEndOfLine(bp) updateIfHighlight(bp) end
function onCursorPageUp(bp) updateIfHighlight(bp) end
function onCursorPageDown(bp) updateIfHighlight(bp) end
function onMousePress(bp, event) updateIfHighlight(bp) end
function onRune(bp, rune) updateIfHighlight(bp) end
function onBackspace(bp) updateIfHighlight(bp) end
function onDelete(bp) updateIfHighlight(bp) end

```

---

## 2. Mengatur Warna Sorotan (Opsional)

Secara default, pesan bertipe `MTInfo` akan memberi **garis bawah berwarna biru/cyan** pada kata `if` dan `fi` yang cocok, serta memunculkan tanda panah kecil di *gutter* (pinggir nomor baris).

Jika Anda ingin warnanya lebih terang atau kontras, tambahkan baris berikut ke file tema kustom Anda (`~/.config/micro/colorschemes/custom-indent.micro`):

```text
color-link gutter-info "#00FF00"
```

*(Ganti `#00FF00` dengan warna hex atau nama warna terminal yang paling mencolok bagi Anda).*

---

## 3. Cara Mengaktifkan

1. Simpan file `~/.config/micro/init.lua` di atas.
2. Tutup dan buka kembali editor `micro` pada skrip Bash/Shell Anda.
3. Arahkan kursor tepat ke atas kata `if` atau `fi` —kedua pasangan kata tersebut akan langsung tersorot secara otomatis.

---

qa: 
Apakah Anda ingin skrip ini juga disesuaikan agar:

* Bisa **melompat langsung** antara `if` dan `fi` menggunakan tombol pintas (misalnya `Alt + ]`)
* Ikut menyorot kata kunci `else` dan `elif` yang berada di dalam blok `if` tersebut

---

qc: 
ingin skrip ini juga disesuaikan agar bisa **melompat langsung** antara `if` dan `fi` menggunakan tombol pintas (misalnya `Alt + ]`)

---

aa: 
Berikut pembaruan lengkap untuk `~/.config/micro/init.lua` yang menambahkan fitur lompat cepat (*jump*) antara `if` dan `fi` menggunakan pintasan `Alt + ]`.

## 1. Perbarui `~/.config/micro/init.lua`

Ganti seluruh isi file `~/.config/micro/init.lua` Anda dengan kode di bawah ini:

```lua
local config = import("micro/config")
local buffer = import("micro/buffer")

-- Fungsi untuk mengecek apakah karakter adalah bagian dari kata (alfanumerik/underscore)
local function isWordChar(c)
    return c:match("[%w_]") ~= nil
end

-- Mengambil kata tepat di posisi kursor beserta koordinat awal & akhirnya
local function getWordUnderCursor(buf, loc)
    local line = buf:Line(loc.Y)
    local len = #line
    if len == 0 then return nil end

    -- Posisi X berbasis 0; konversi ke indeks Lua (berbasis 1)
    local idx = loc.X + 1
    if idx > len then idx = len end

    -- Jika kursor tepat di sebelah kanan kata, mundur 1 karakter
    if not isWordChar(line:sub(idx, idx)) and idx > 1 and isWordChar(line:sub(idx - 1, idx - 1)) then
        idx = idx - 1
    end

    if not isWordChar(line:sub(idx, idx)) then
        return nil
    end

    local startIdx = idx
    while startIdx > 1 and isWordChar(line:sub(startIdx - 1, startIdx - 1)) do
        startIdx = startIdx - 1
    end

    local endIdx = idx
    while endIdx < len and isWordChar(line:sub(endIdx + 1, endIdx + 1)) do
        endIdx = endIdx + 1
    end

    local word = line:sub(startIdx, endIdx)
    return word, startIdx - 1, endIdx
end

-- Mencari pasangan 'if' atau 'fi' dengan memperhitungkan blok bersarang (nested)
local function findMatchingIfFi(buf, lineNum, word)
    local totalLines = buf:LinesNum()
    local depth = 0

    if word == "if" then
        for y = lineNum, totalLines - 1 do
            local text = buf:Line(y)
            for s, token, e in text:gmatch("()([%w_]+)()") do
                if token == "if" then
                    depth = depth + 1
                elseif token == "fi" then
                    depth = depth - 1
                    if depth == 0 then
                        return y, s - 1, e - 1
                    end
                end
            end
        end
    elseif word == "fi" then
        for y = lineNum, 0, -1 do
            local text = buf:Line(y)
            local tokens = {}
            for s, token, e in text:gmatch("()([%w_]+)()") do
                table.insert(tokens, {word = token, startX = s - 1, endX = e - 1})
            end
            for i = #tokens, 1, -1 do
                local t = tokens[i]
                if t.word == "fi" then
                    depth = depth + 1
                elseif t.word == "if" then
                    depth = depth - 1
                    if depth == 0 then
                        return y, t.startX, t.endX
                    end
                end
            end
        end
    end

    return nil
end

-- Fungsi utama untuk memperbarui sorotan
local function updateIfHighlight(bp)
    if bp == nil or bp.Buf == nil then return end
    local buf = bp.Buf

    buf:ClearMessages("if_matcher")

    local loc = bp.Cursor.Loc
    local word, startX, endX = getWordUnderCursor(buf, loc)

    if word == "if" or word == "fi" then
        local matchY, matchStartX, matchEndX = findMatchingIfFi(buf, loc.Y, word)
        if matchY ~= nil then
            local msg1 = buffer.NewMessage("if_matcher", "", buffer.Loc(startX, loc.Y), buffer.Loc(endX, loc.Y), buffer.MTInfo)
            local msg2 = buffer.NewMessage("if_matcher", "", buffer.Loc(matchStartX, matchY), buffer.Loc(matchEndX, matchY), buffer.MTInfo)
            buf:AddMessage(msg1)
            buf:AddMessage(msg2)
        end
    end
end

-- Fungsi untuk melompat langsung antara 'if' dan 'fi'
function jumpIfFi(bp)
    if bp == nil or bp.Buf == nil then return end
    local buf = bp.Buf
    local loc = bp.Cursor.Loc
    local word = getWordUnderCursor(buf, loc)

    if word == "if" or word == "fi" then
        local matchY, matchStartX = findMatchingIfFi(buf, loc.Y, word)
        if matchY ~= nil then
            -- Pindahkan kursor ke awal kata pasangan dan gulir layar jika di luar jangkauan
            bp.Cursor:GotoLoc(buffer.Loc(matchStartX, matchY))
            bp:Relocate()
            updateIfHighlight(bp)
        end
    end
end

-- Inisialisasi perintah dan tombol pintas saat Micro dimulai
function init()
    config.MakeCommand("jumpiffi", jumpIfFi, config.NoComplete)
    config.TryBindKey("Alt-]", "command:jumpiffi", false)
end

-- Hook ke berbagai aksi kursor dan pengetikan di Micro
function onCursorUp(bp) updateIfHighlight(bp) end
function onCursorDown(bp) updateIfHighlight(bp) end
function onCursorLeft(bp) updateIfHighlight(bp) end
function onCursorRight(bp) updateIfHighlight(bp) end
function onWordLeft(bp) updateIfHighlight(bp) end
function onWordRight(bp) updateIfHighlight(bp) end
function onStartOfLine(bp) updateIfHighlight(bp) end
function onEndOfLine(bp) updateIfHighlight(bp) end
function onCursorPageUp(bp) updateIfHighlight(bp) end
function onCursorPageDown(bp) updateIfHighlight(bp) end
function onMousePress(bp, event) updateIfHighlight(bp) end
function onRune(bp, rune) updateIfHighlight(bp) end
function onBackspace(bp) updateIfHighlight(bp) end
function onDelete(bp) updateIfHighlight(bp) end

```

---

## 2. Cara Menggunakan

1. Simpan perubahan di `~/.config/micro/init.lua` lalu **tutup dan buka kembali Micro** (fungsi `init()` hanya dijalankan saat editor pertama kali dibuka).
2. Letakkan kursor di atas kata `if` atau `fi`.
3. Tekan `Alt + ]` untuk melompat seketika ke kata pasangannya—layar editor juga akan otomatis menggulir (*auto-scroll*) apabila pasangan `fi` atau `if` berada di luar tampilan layar saat ini.

> **Catatan:** Jika terminal Anda memblokir atau menggunakan `Alt + ]` untuk fungsi lain, Anda bisa mengganti `"Alt-]"` di baris `config.TryBindKey(...)` dengan kombinasi lain seperti `"Alt-m"` atau `"F4"`, atau jalankan manual lewat `Ctrl + E` lalu ketik `jumpiffi`.

---

qa: 
Apakah Anda ingin skrip ini diperluas lagi untuk:

* Menambahkan **perintah otomatis memberi komentar penanda** pada setiap `fi` (seperti `# end if [ kondisi ]`) langsung dari dalam editor Micro
* Mendukung pasangan blok Bash lainnya seperti `do` / `done` dan `case` / `esac`


---

qc: 
ingin skrip ini juga disesuaikan agar mendukung pasangan blok Bash lainnya seperti `do` / `done` dan `case` / `esac`

---

aa: 
Berikut pembaruan lengkap untuk `~/.config/micro/init.lua` agar mendukung penyorotan otomatis dan lompat cepat (`Alt + ]`) untuk ketiga pasangan blok Bash sekaligus: `if` / `fi`, `do` / `done`, dan `case` / `esac`.

### 1. Perbarui `~/.config/micro/init.lua`

Ganti seluruh isi file `~/.config/micro/init.lua` Anda dengan kode di bawah ini:

```lua
local config = import("micro/config")
local buffer = import("micro/buffer")

-- Daftar pasangan kata kunci pembuka dan penutup blok Bash
local pairsMap = {
    ["if"]   = { match = "fi",   dir = 1 },
    ["fi"]   = { match = "if",   dir = -1 },
    ["do"]   = { match = "done", dir = 1 },
    ["done"] = { match = "do",   dir = -1 },
    ["case"] = { match = "esac", dir = 1 },
    ["esac"] = { match = "case", dir = -1 }
}

-- Mengecek apakah karakter adalah bagian dari kata (alfanumerik/underscore)
local function isWordChar(c)
    return c:match("[%w_]") ~= nil
end

-- Mengambil kata tepat di posisi kursor beserta koordinat awal & akhirnya
local function getWordUnderCursor(buf, loc)
    local line = buf:Line(loc.Y)
    local len = #line
    if len == 0 then return nil end

    local idx = loc.X + 1
    if idx > len then idx = len end

    -- Jika kursor tepat di sebelah kanan kata, mundur 1 karakter
    if not isWordChar(line:sub(idx, idx)) and idx > 1 and isWordChar(line:sub(idx - 1, idx - 1)) then
        idx = idx - 1
    end

    if not isWordChar(line:sub(idx, idx)) then
        return nil
    end

    local startIdx = idx
    while startIdx > 1 and isWordChar(line:sub(startIdx - 1, startIdx - 1)) do
        startIdx = startIdx - 1
    end

    local endIdx = idx
    while endIdx < len and isWordChar(line:sub(endIdx + 1, endIdx + 1)) do
        endIdx = endIdx + 1
    end

    local word = line:sub(startIdx, endIdx)
    return word, startIdx - 1, endIdx
end

-- Mencari pasangan blok (if/fi, do/done, case/esac) dengan memperhitungkan blok bersarang
local function findMatchingBlock(buf, lineNum, startX, word)
    local info = pairsMap[word]
    if not info then return nil end

    local target = info.match
    local dir = info.dir
    local totalLines = buf:LinesNum()
    local depth = 0

    if dir == 1 then
        -- Pindai maju ke bawah (if -> fi, do -> done, case -> esac)
        for y = lineNum, totalLines - 1 do
            local text = buf:Line(y)
            for s, token, e in text:gmatch("()([%w_]+)()") do
                local tokenX = s - 1
                -- Lewati token yang posisinya sebelum kursor pada baris awal
                if y > lineNum or tokenX >= startX then
                    if token == word then
                        depth = depth + 1
                    elseif token == target then
                        depth = depth - 1
                        if depth == 0 then
                            return y, tokenX, e - 1
                        end
                    end
                end
            end
        end
    else
        -- Pindai mundur ke atas (fi -> if, done -> do, esac -> case)
        for y = lineNum, 0, -1 do
            local text = buf:Line(y)
            local tokens = {}
            for s, token, e in text:gmatch("()([%w_]+)()") do
                table.insert(tokens, { word = token, startX = s - 1, endX = e - 1 })
            end
            for i = #tokens, 1, -1 do
                local t = tokens[i]
                -- Lewati token yang posisinya setelah kursor pada baris awal
                if y < lineNum or t.startX <= startX then
                    if t.word == word then
                        depth = depth + 1
                    elseif t.word == target then
                        depth = depth - 1
                        if depth == 0 then
                            return y, t.startX, t.endX
                        end
                    end
                end
            end
        end
    end

    return nil
end

-- Memperbarui sorotan garis bawah pada pasangan kata kunci
local function updateBlockHighlight(bp)
    if bp == nil or bp.Buf == nil then return end
    local buf = bp.Buf

    buf:ClearMessages("bash_matcher")

    local loc = bp.Cursor.Loc
    local word, startX, endX = getWordUnderCursor(buf, loc)

    if pairsMap[word] then
        local matchY, matchStartX, matchEndX = findMatchingBlock(buf, loc.Y, startX, word)
        if matchY ~= nil then
            local msg1 = buffer.NewMessage("bash_matcher", "", buffer.Loc(startX, loc.Y), buffer.Loc(endX, loc.Y), buffer.MTInfo)
            local msg2 = buffer.NewMessage("bash_matcher", "", buffer.Loc(matchStartX, matchY), buffer.Loc(matchEndX, matchY), buffer.MTInfo)
            buf:AddMessage(msg1)
            buf:AddMessage(msg2)
        end
    end
end

-- Melompat langsung antara kata pembuka dan penutup blok
function jumpBashBlock(bp)
    if bp == nil or bp.Buf == nil then return end
    local buf = bp.Buf
    local loc = bp.Cursor.Loc
    local word, startX = getWordUnderCursor(buf, loc)

    if pairsMap[word] then
        local matchY, matchStartX = findMatchingBlock(buf, loc.Y, startX, word)
        if matchY ~= nil then
            bp.Cursor:GotoLoc(buffer.Loc(matchStartX, matchY))
            bp:Relocate()
            updateBlockHighlight(bp)
        end
    end
end

-- Inisialisasi perintah dan tombol pintas saat Micro dimulai
function init()
    config.MakeCommand("jumpbashblock", jumpBashBlock, config.NoComplete)
    config.TryBindKey("Alt-]", "command:jumpbashblock", false)
end

-- Hook ke berbagai aksi kursor dan pengetikan di Micro
function onCursorUp(bp) updateBlockHighlight(bp) end
function onCursorDown(bp) updateBlockHighlight(bp) end
function onCursorLeft(bp) updateBlockHighlight(bp) end
function onCursorRight(bp) updateBlockHighlight(bp) end
function onWordLeft(bp) updateBlockHighlight(bp) end
function onWordRight(bp) updateBlockHighlight(bp) end
function onStartOfLine(bp) updateBlockHighlight(bp) end
function onEndOfLine(bp) updateBlockHighlight(bp) end
function onCursorPageUp(bp) updateBlockHighlight(bp) end
function onCursorPageDown(bp) updateBlockHighlight(bp) end
function onMousePress(bp, event) updateBlockHighlight(bp) end
function onRune(bp, rune) updateBlockHighlight(bp) end
function onBackspace(bp) updateBlockHighlight(bp) end
function onDelete(bp) updateBlockHighlight(bp) end

```

## 2. Apa yang Ditingkatkan pada Versi Ini?

* **Dukungan Tiga Pasangan Blok:** Mendukung `if` / `fi`, `do` / `done` (untuk loop `for`, `while`, `until`), dan `case` / `esac` secara menyeluruh.
* **Akurasi Baris Tunggal (*One-Liner*):** Logika pemindaian kini memeriksa koordinat kolom (`startX`), sehingga tetap akurat meskipun ada dua blok ditulis dalam satu baris yang sama (misalnya `if [ -z "$x" ]; then echo 1; fi`).
* **Satu Pintasan Universal:** Cukup tekan `Alt + ]` di atas salah satu kata kunci tersebut untuk melompat bolak-balik ke pasangannya.

*(Jangan lupa simpan file dan restart Micro agar perubahan `init()` aktif).*

Apakah Anda ingin skrip ini disempurnakan lagi agar:

* **Mengabaikan kata kunci di dalam komentar (`#`) dan tanda kutip (`"..."` / `'...'`)** supaya tidak salah menghitung pasangan blok
* Menambahkan **perintah otomatis memberi komentar penanda pada penutup blok (`# end if ...`, `# end do ...`)** langsung di dalam Micro


qa: 









---

<br>

---

<br>

---

qs: 
menampilkan jumlah saat "Alt-n": "SpawnMultiCursor",

---

aa: 
**Micro tidak menampilkan jumlah kursor aktif secara bawaan**, namun Anda bisa menambahkannya dengan mudah menggunakan fungsi di `~/.config/micro/init.lua` yang menampilkan total kursor di status bar (atau *infobar*) setiap kali Anda menekan `Alt + n` atau membatalkannya dengan `Esc`.

Berikut cara mengaturnya agar terintegrasi langsung dengan konfigurasi `init.lua` Anda:

## 1. Tambahkan Kode Ini ke `~/.config/micro/init.lua`

Tambahkan baris di bawah ini ke dalam file `init.lua` Anda (pastikan untuk menggabungkan bagian `init()` dan `onEscape()` jika sudah ada):

```lua
local micro = import("micro")

-- Fungsi untuk memunculkan multi-cursor dan menghitung jumlahnya
function spawnAndCountCursors(bp)
    bp:SpawnMultiCursor()
    local count = bp.Buf:NumCursors()
    micro.InfoBar():Message("Multi-cursor aktif: " .. count)
end

-- Fungsi untuk menghapus multi-cursor saat menekan Escape dan memberi info
function removeAndCountCursors(bp)
    bp:RemoveAllMultiCursors()
    micro.InfoBar():Message("Multi-cursor dihapus (1 kursor aktif)")
end

```

## 2. Gabungkan pada Bagian `init()` dan Hook di `init.lua`

Pastikan fungsi `init()` dan hook `onEscape` di bagian bawah file `init.lua` Anda mencakup perintah berikut:

```lua
function init()
    -- Perintah blok Bash yang sudah ada sebelumnya:
    config.MakeCommand("jumpbashblock", jumpBashBlock, config.NoComplete)
    config.TryBindKey("Alt-]", "command:jumpbashblock", false)

    -- Perintah baru untuk menghitung multi-cursor saat Alt-n:
    config.MakeCommand("spawncount", spawnAndCountCursors, config.NoComplete)
    config.TryBindKey("Alt-n", "command:spawncount", true)
end

-- Perbarui pesan jika multi-cursor dibatalkan dengan Esc
function onEscape(bp)
    if bp.Buf:NumCursors() > 1 then
        micro.InfoBar():Message("Multi-cursor dibatalkan")
    end
end

```

*(Catatan: Parameter `true` pada `config.TryBindKey("Alt-n", "command:spawncount", true)` memastikan ikatan tombol ini menimpa bawaan `SpawnMultiCursor` yang lama).*

---

## 3. Alternatif: Tampilkan Permanen di Status Bar (`settings.json`)

Jika Anda ingin angka jumlah kursor muncul **terus-menerus di bilah status bawah** (bukan hanya sekilas di pesan bawah), tambahkan fungsi berikut ke `init.lua`:

```lua
function cursorCount(buf)
    local count = buf:NumCursors()
    if count > 1 then
        return "[" .. count .. " cursors] "
    end
    return ""
end

```
Lalu daftarkan `$(init.cursorCount)` ke dalam opsi `"statusformatr"` di file `~/.config/micro/settings.json`:

```json
{
    "statusformatr": "$(init.cursorCount)$(opt:filetype) | $(opt:fileformat) | $(opt:encoding)"
}

```

Dengan cara ini, indikator `[3 cursors]` akan otomatis muncul di sudut kanan bawah selama mode multi-kursor aktif, dan hilang kembali saat Anda menekan `Esc`.

---

qa: 
Apakah Anda ingin bantuan untuk:

* **Menggabungkan seluruh kode ini menjadi satu file `init.lua` utuh** agar tinggal salin-tempel tanpa risiko bentrok fungsi
* Menambahkan **pintasan lain untuk multi-cursor** (seperti melewati kemunculan kata berikutnya / `SkipMultiCursor` dengan penghitung otomatis)

---

<br>

---

<br>

---

qs: 
apakah bisa di taruh di bilah status bagian main.sh (10,1) | ft:shell | unix | utf-8

---

aa: 
**Bisa sekali.** Bagian kiri bilah status (`main.sh (10,1)`) diatur oleh opsi `statusformatl` di file `~/.config/micro/settings.json`.

Anda cukup menyisipkan fungsi `$(init.cursorCount)` ke dalam `statusformatl` tepat setelah koordinat baris dan kolom (`($(line),$(col))`).

### 1. Tambahkan Fungsi di `~/.config/micro/init.lua`

Pastikan fungsi berikut sudah ada di dalam file `init.lua` Anda:

```lua
function cursorCount(buf)
    local count = buf:NumCursors()
    if count > 1 then
        return " [" .. count .. " cursors]"
    end
    return ""
end

```
*(Anda tidak perlu menimpa pintasan `Alt-n` di `init.lua` jika memakai cara ini, karena fungsi ini otomatis membaca jumlah kursor dari metode apa pun—baik `Alt-n`, klik mouse, maupun perintah lainnya).*

## 2. Atur `statusformatl` di `~/.config/micro/settings.json`

Buka `~/.config/micro/settings.json` dan tambahkan konfigurasi `statusformatl` berikut:

```json
{
    "statusformatl": "$(filename) $(modified)($(line),$(col))$(init.cursorCount) | ft:$(opt:filetype) | $(opt:fileformat) | $(opt:encoding)"
}

```

---

## 3. Hasil Tampilan di Bilah Status

* **Saat 1 kursor (normal):**
  `main.sh (10,1) | ft:shell | unix | utf-8`
* **Saat multi-cursor aktif (misalnya 4 kursor via `Alt-n`):**
  `main.sh (10,1) [4 cursors] | ft:shell | unix | utf-8`

Simpan kedua file lalu restart Micro agar format bilah status yang baru langsung diterapkan.

Apakah Anda ingin bantuan untuk:

* **Menggabungkan seluruh kode `init.lua`** (penyorot & lompat blok Bash + penghitung kursor) menjadi satu file utuh yang rapi
* **Menyesuaikan format teks indikatornya** (misalnya hanya angka `[4]` atau `x4` agar lebih ringkas)

```lua
local config = import("micro/config")
local buffer = import("micro/buffer")
local micro = import("micro")

-- Daftar pasangan kata kunci pembuka dan penutup blok Bash
local pairsMap = {
    ["if"]   = { match = "fi",   dir = 1 },
    ["fi"]   = { match = "if",   dir = -1 },
    ["do"]   = { match = "done", dir = 1 },
    ["done"] = { match = "do",   dir = -1 },
    ["case"] = { match = "esac", dir = 1 },
    ["esac"] = { match = "case", dir = -1 }
}

-- Mengecek apakah karakter adalah bagian dari kata (alfanumerik/underscore)
local function isWordChar(c)
    return c:match("[%w_]") ~= nil
end

-- Mengambil kata tepat di posisi kursor beserta koordinat awal & akhirnya
local function getWordUnderCursor(buf, loc)
    local line = buf:Line(loc.Y)
    local len = #line
    if len == 0 then return nil end

    local idx = loc.X + 1
    if idx > len then idx = len end

    -- Jika kursor tepat di sebelah kanan kata, mundur 1 karakter
    if not isWordChar(line:sub(idx, idx)) and idx > 1 and isWordChar(line:sub(idx - 1, idx - 1)) then
        idx = idx - 1
    end

    if not isWordChar(line:sub(idx, idx)) then
        return nil
    end

    local startIdx = idx
    while startIdx > 1 and isWordChar(line:sub(startIdx - 1, startIdx - 1)) do
        startIdx = startIdx - 1
    end

    local endIdx = idx
    while endIdx < len and isWordChar(line:sub(endIdx + 1, endIdx + 1)) do
        endIdx = endIdx + 1
    end

    local word = line:sub(startIdx, endIdx)
    return word, startIdx - 1, endIdx
end

-- Mencari pasangan blok (if/fi, do/done, case/esac) dengan memperhitungkan blok bersarang
local function findMatchingBlock(buf, lineNum, startX, word)
    local info = pairsMap[word]
    if not info then return nil end

    local target = info.match
    local dir = info.dir
    local totalLines = buf:LinesNum()
    local depth = 0

    if dir == 1 then
        for y = lineNum, totalLines - 1 do
            local text = buf:Line(y)
            for s, token, e in text:gmatch("()([%w_]+)()") do
                local tokenX = s - 1
                if y > lineNum or tokenX >= startX then
                    if token == word then
                        depth = depth + 1
                    elseif token == target then
                        depth = depth - 1
                        if depth == 0 then
                            return y, tokenX, e - 1
                        end
                    end
                end
            end
        end
    else
        for y = lineNum, 0, -1 do
            local text = buf:Line(y)
            local tokens = {}
            for s, token, e in text:gmatch("()([%w_]+)()") do
                table.insert(tokens, { word = token, startX = s - 1, endX = e - 1 })
            end
            for i = #tokens, 1, -1 do
                local t = tokens[i]
                if y < lineNum or t.startX <= startX then
                    if t.word == word then
                        depth = depth + 1
                    elseif t.word == target then
                        depth = depth - 1
                        if depth == 0 then
                            return y, t.startX, t.endX
                        end
                    end
                end
            end
        end
    end

    return nil
end

-- Memperbarui sorotan garis bawah pada pasangan kata kunci
local function updateBlockHighlight(bp)
    if bp == nil or bp.Buf == nil then return end
    local buf = bp.Buf

    buf:ClearMessages("bash_matcher")

    local loc = bp.Cursor.Loc
    local word, startX, endX = getWordUnderCursor(buf, loc)

    if pairsMap[word] then
        local matchY, matchStartX, matchEndX = findMatchingBlock(buf, loc.Y, startX, word)
        if matchY ~= nil then
            local msg1 = buffer.NewMessage("bash_matcher", "", buffer.Loc(startX, loc.Y), buffer.Loc(endX, loc.Y), buffer.MTInfo)
            local msg2 = buffer.NewMessage("bash_matcher", "", buffer.Loc(matchStartX, matchY), buffer.Loc(matchEndX, matchY), buffer.MTInfo)
            buf:AddMessage(msg1)
            buf:AddMessage(msg2)
        end
    end
end

-- Melompat langsung antara kata pembuka dan penutup blok
function jumpBashBlock(bp)
    if bp == nil or bp.Buf == nil then return end
    local buf = bp.Buf
    local loc = bp.Cursor.Loc
    local word, startX = getWordUnderCursor(buf, loc)

    if pairsMap[word] then
        local matchY, matchStartX = findMatchingBlock(buf, loc.Y, startX, word)
        if matchY ~= nil then
            bp.Cursor:GotoLoc(buffer.Loc(matchStartX, matchY))
            bp:Relocate()
            updateBlockHighlight(bp)
        end
    end
end

-- Memunculkan multi-cursor dan menghitung jumlahnya
function spawnAndCountCursors(bp)
    bp:SpawnMultiCursor()
    local count = bp.Buf:NumCursors()
    micro.InfoBar():Message("Multi-cursor aktif: " .. count)
end

-- Menampilkan jumlah kursor aktif di bilah status
function cursorCount(buf)
    local count = buf:NumCursors()
    if count > 1 then
        return " [" .. count .. " cursors]"
    end
    return ""
end

-- Inisialisasi perintah dan tombol pintas saat Micro dimulai
function init()
    config.MakeCommand("jumpbashblock", jumpBashBlock, config.NoComplete)
    config.TryBindKey("Alt-]", "command:jumpbashblock", false)

    config.MakeCommand("spawncount", spawnAndCountCursors, config.NoComplete)
    config.TryBindKey("Alt-n", "command:spawncount", true)
end

-- Hook ke berbagai aksi kursor dan pengetikan di Micro
function onEscape(bp)
    if bp.Buf:NumCursors() > 1 then
        micro.InfoBar():Message("Multi-cursor dibatalkan")
    end
end

function onCursorUp(bp) updateBlockHighlight(bp) end
function onCursorDown(bp) updateBlockHighlight(bp) end
function onCursorLeft(bp) updateBlockHighlight(bp) end
function onCursorRight(bp) updateBlockHighlight(bp) end
function onWordLeft(bp) updateBlockHighlight(bp) end
function onWordRight(bp) updateBlockHighlight(bp) end
function onStartOfLine(bp) updateBlockHighlight(bp) end
function onEndOfLine(bp) updateBlockHighlight(bp) end
function onCursorPageUp(bp) updateBlockHighlight(bp) end
function onCursorPageDown(bp) updateBlockHighlight(bp) end
function onMousePress(bp, event) updateBlockHighlight(bp) end
function onRune(bp, rune) updateBlockHighlight(bp) end
function onBackspace(bp) updateBlockHighlight(bp) end
function onDelete(bp) updateBlockHighlight(bp) end

```






---

<br>

---

<br>

---

**Penyebab utamanya adalah fungsi Lua di `init.lua` wajib didaftarkan terlebih dahulu menggunakan `micro.SetStatusInfoFn(...)` agar bisa dipanggil di `statusformatl`.** Tanpa pendaftaran tersebut, Micro mengabaikan `$(initlua.cursorCount)` meskipun fungsinya sudah ditulis.

Berikut langkah lengkap untuk memperbaikinya:

## 1. Daftarkan `cursorCount` di dalam `init()` pada `~/.config/micro/init.lua`

Tambahkan baris `micro.SetStatusInfoFn("initlua.cursorCount")` di dalam fungsi `init()` Anda:

```lua
function init()
    config.MakeCommand("jumpbashblock", jumpBashBlock, config.NoComplete)
    config.TryBindKey("Alt-]", "command:jumpbashblock", false)

    config.MakeCommand("spawncount", spawnAndCountCursors, config.NoComplete)
    config.TryBindKey("Alt-n", "command:spawncount", true)

    -- Daftarkan fungsi agar terbaca oleh statusformatl / statusformatr:
    micro.SetStatusInfoFn("initlua.cursorCount")
end

```

## 2. Pastikan `statusformatl` di `~/.config/micro/settings.json` Sudah Sesuai

Pastikan opsi `statusformatl` Anda menggunakan `$(initlua.cursorCount)`:

```json
{
    "statusformatl": "$(filename) $(modified)($(line),$(col))$(initlua.cursorCount) | ft:$(opt:filetype) | $(opt:fileformat) | $(opt:encoding)"
}

```

---

## 3. Uji Coba

1. Simpan kedua file tersebut dan **restart Micro** (karena `init()` dan `SetStatusInfoFn` dijalankan saat Micro pertama kali dibuka).
2. Tekan `Alt + n` pada sebuah kata—sekarang bilah status kiri akan langsung menampilkan:
   `main.sh (10,1) [2 cursors] | ft:shell | unix | utf-8`

---

qa: 
Apakah setelah menambahkan `micro.SetStatusInfoFn("initlua.cursorCount")` indikatornya sudah tampil di bilah status, atau ada pesan error Lua saat Micro dibuka?

---

**Pesan tersebut muncul karena fungsi `spawnAndCountCursors` dan `onEscape` di `init.lua` masih memanggil `micro.InfoBar():Message(...)` untuk menampilkan teks di baris paling bawah (*infobar*), sementara indikator di bilah status sudah diatur terpisah.**

Untuk menghilangkan pesan tersebut dari bagian bawah dan hanya mengandalkan indikator bilah status (`[4 cursors]`), hapus kode `spawnAndCountCursors`, `onEscape`, serta ikatan tombol `Alt-n` di `init.lua`.

## 1. Perbarui `~/.config/micro/init.lua`

Hapus bagian `spawncount`, `spawnAndCountCursors`, dan `onEscape` sehingga bagian bawah `init.lua` Anda hanya berisi ini:

```lua
-- Menampilkan jumlah kursor aktif di bilah status
function cursorCount(buf)
    local count = buf:NumCursors()
    if count > 1 then
        return " [" .. count .. " cursors]"
    end
    return ""
end

-- Inisialisasi perintah dan tombol pintas saat Micro dimulai
function init()
    config.MakeCommand("jumpbashblock", jumpBashBlock, config.NoComplete)
    config.TryBindKey("Alt-]", "command:jumpbashblock", false)

    -- Daftarkan fungsi untuk bilah status
    micro.SetStatusInfoFn("initlua.cursorCount")
end

```

*(Pastikan fungsi `spawnAndCountCursors` dan `onEscape` sudah dihapus sepenuhnya dari file `init.lua` Anda, dan tidak ada penimpaan `Alt-n` di file `~/.config/micro/bindings.json`).*

## 2. Simpan dan Restart Micro

Setelah disimpan dan Micro dibuka ulang:

* Tombol `Alt + n` akan kembali memakai fungsi bawaan Micro secara bersih tanpa memunculkan pesan teks di *infobar* paling bawah.
* Jumlah kursor hanya akan tampil rapi di bilah status: `main.sh (10,1) [4 cursors] | ft:shell | unix | utf-8`.

Apakah setelah bagian `spawnAndCountCursors` dan `onEscape` dihapus, pesan di bagian bawah sudah hilang sepenuhnya saat menekan `Alt + n`?

```lua
local config = import("micro/config")
local buffer = import("micro/buffer")
local micro = import("micro")

-- Daftar pasangan kata kunci pembuka dan penutup blok Bash
local pairsMap = {
    ["if"]   = { match = "fi",   dir = 1 },
    ["fi"]   = { match = "if",   dir = -1 },
    ["do"]   = { match = "done", dir = 1 },
    ["done"] = { match = "do",   dir = -1 },
    ["case"] = { match = "esac", dir = 1 },
    ["esac"] = { match = "case", dir = -1 }
}

-- Mengecek apakah karakter adalah bagian dari kata (alfanumerik/underscore)
local function isWordChar(c)
    return c:match("[%w_]") ~= nil
end

-- Mengambil kata tepat di posisi kursor beserta koordinat awal & akhirnya
local function getWordUnderCursor(buf, loc)
    local line = buf:Line(loc.Y)
    local len = #line
    if len == 0 then return nil end

    local idx = loc.X + 1
    if idx > len then idx = len end

    -- Jika kursor tepat di sebelah kanan kata, mundur 1 karakter
    if not isWordChar(line:sub(idx, idx)) and idx > 1 and isWordChar(line:sub(idx - 1, idx - 1)) then
        idx = idx - 1
    end

    if not isWordChar(line:sub(idx, idx)) then
        return nil
    end

    local startIdx = idx
    while startIdx > 1 and isWordChar(line:sub(startIdx - 1, startIdx - 1)) do
        startIdx = startIdx - 1
    end

    local endIdx = idx
    while endIdx < len and isWordChar(line:sub(endIdx + 1, endIdx + 1)) do
        endIdx = endIdx + 1
    end

    local word = line:sub(startIdx, endIdx)
    return word, startIdx - 1, endIdx
end

-- Mencari pasangan blok (if/fi, do/done, case/esac) dengan memperhitungkan blok bersarang
local function findMatchingBlock(buf, lineNum, startX, word)
    local info = pairsMap[word]
    if not info then return nil end

    local target = info.match
    local dir = info.dir
    local totalLines = buf:LinesNum()
    local depth = 0

    if dir == 1 then
        for y = lineNum, totalLines - 1 do
            local text = buf:Line(y)
            for s, token, e in text:gmatch("()([%w_]+)()") do
                local tokenX = s - 1
                if y > lineNum or tokenX >= startX then
                    if token == word then
                        depth = depth + 1
                    elseif token == target then
                        depth = depth - 1
                        if depth == 0 then
                            return y, tokenX, e - 1
                        end
                    end
                end
            end
        end
    else
        for y = lineNum, 0, -1 do
            local text = buf:Line(y)
            local tokens = {}
            for s, token, e in text:gmatch("()([%w_]+)()") do
                table.insert(tokens, { word = token, startX = s - 1, endX = e - 1 })
            end
            for i = #tokens, 1, -1 do
                local t = tokens[i]
                if y < lineNum or t.startX <= startX then
                    if t.word == word then
                        depth = depth + 1
                    elseif t.word == target then
                        depth = depth - 1
                        if depth == 0 then
                            return y, t.startX, t.endX
                        end
                    end
                end
            end
        end
    end

    return nil
end

-- Memperbarui sorotan garis bawah pada pasangan kata kunci
local function updateBlockHighlight(bp)
    if bp == nil or bp.Buf == nil then return end
    local buf = bp.Buf

    buf:ClearMessages("bash_matcher")

    local loc = bp.Cursor.Loc
    local word, startX, endX = getWordUnderCursor(buf, loc)

    if pairsMap[word] then
        local matchY, matchStartX, matchEndX = findMatchingBlock(buf, loc.Y, startX, word)
        if matchY ~= nil then
            local msg1 = buffer.NewMessage("bash_matcher", "", buffer.Loc(startX, loc.Y), buffer.Loc(endX, loc.Y), buffer.MTInfo)
            local msg2 = buffer.NewMessage("bash_matcher", "", buffer.Loc(matchStartX, matchY), buffer.Loc(matchEndX, matchY), buffer.MTInfo)
            buf:AddMessage(msg1)
            buf:AddMessage(msg2)
        end
    end
end

-- Melompat langsung antara kata pembuka dan penutup blok
function jumpBashBlock(bp)
    if bp == nil or bp.Buf == nil then return end
    local buf = bp.Buf
    local loc = bp.Cursor.Loc
    local word, startX = getWordUnderCursor(buf, loc)

    if pairsMap[word] then
        local matchY, matchStartX = findMatchingBlock(buf, loc.Y, startX, word)
        if matchY ~= nil then
            bp.Cursor:GotoLoc(buffer.Loc(matchStartX, matchY))
            bp:Relocate()
            updateBlockHighlight(bp)
        end
    end
end

-- Menampilkan jumlah kursor aktif di bilah status
function cursorCount(buf)
    local count = buf:NumCursors()
    if count > 1 then
        return " [" .. count .. " cursors]"
    end
    return ""
end

-- Inisialisasi perintah dan tombol pintas saat Micro dimulai
function init()
    config.MakeCommand("jumpbashblock", jumpBashBlock, config.NoComplete)
    config.TryBindKey("Alt-]", "command:jumpbashblock", false)

    -- Daftarkan fungsi agar terbaca oleh statusformatl / statusformatr:
    micro.SetStatusInfoFn("initlua.cursorCount")
end


function onCursorUp(bp) updateBlockHighlight(bp) end
function onCursorDown(bp) updateBlockHighlight(bp) end
function onCursorLeft(bp) updateBlockHighlight(bp) end
function onCursorRight(bp) updateBlockHighlight(bp) end
function onWordLeft(bp) updateBlockHighlight(bp) end
function onWordRight(bp) updateBlockHighlight(bp) end
function onStartOfLine(bp) updateBlockHighlight(bp) end
function onEndOfLine(bp) updateBlockHighlight(bp) end
function onCursorPageUp(bp) updateBlockHighlight(bp) end
function onCursorPageDown(bp) updateBlockHighlight(bp) end
function onMousePress(bp, event) updateBlockHighlight(bp) end
function onRune(bp, rune) updateBlockHighlight(bp) end
function onBackspace(bp) updateBlockHighlight(bp) end
function onDelete(bp) updateBlockHighlight(bp) end

```

---

<br>

---

<br>

---

aa: 
**Bisa.** Meskipun Micro tidak memiliki fitur bawaan untuk memunculkan kursor di semua kata yang cocok sekaligus (*select all occurrences*), Anda dapat membuatnya dengan fungsi perulangan (*loop*) sederhana di `~/.config/micro/init.lua` yang menjalankan `bp:SpawnMultiCursor()` secara otomatis hingga tidak ada lagi kemunculan kata baru yang bertambah.

Berikut cara menambahkannya ke konfigurasi Anda dengan pintasan `Alt + Shift + n` (atau `Alt + m`):

## 1. Tambahkan Fungsi di `~/.config/micro/init.lua`

Tambahkan fungsi `spawnMultiCursorAll` berikut ke dalam `init.lua` Anda, lalu daftarkan perintah dan tombol pintasnya di dalam `init()`:

```lua
-- Memunculkan multi-cursor pada semua kemunculan kata yang cocok sekaligus
function spawnMultiCursorAll(bp)
    bp:SpawnMultiCursor()
    local previousCount = -1
    local currentCount = bp.Buf:NumCursors()

    while currentCount > previousCount do
        previousCount = currentCount
        bp:SpawnMultiCursor()
        currentCount = bp.Buf:NumCursors()
    end
end

```

Lalu perbarui bagian `init()` di `init.lua` agar mencakup perintah tersebut:

```lua
function init()
    -- Perintah lompat blok Bash (Alt + ])
    config.MakeCommand("jumpbashblock", jumpBashBlock, config.NoComplete)
    config.TryBindKey("Alt-]", "command:jumpbashblock", false)

    -- Perintah multi-cursor untuk semua kemunculan kata (Alt + m)
    config.MakeCommand("multicursorall", spawnMultiCursorAll, config.NoComplete)
    config.TryBindKey("Alt-m", "command:multicursorall", false)

    -- Daftarkan indikator jumlah kursor di bilah status
    micro.SetStatusInfoFn("initlua.cursorCount")
end

```

## 2. Cara Menggunakan

1. Simpan file `~/.config/micro/init.lua` dan **restart Micro**.
2. Letakkan kursor di atas kata atau variabel yang ingin diubah secara massal (atau blok teks tertentu).
3. Tekan `Alt + m`—seluruh kemunculan kata yang sama di dalam file akan langsung tersorot dengan kursor masing-masing, dan indikator `[X cursors]` di bilah status kiri Anda juga akan otomatis menampilkan total seluruh kursor yang aktif.
4. Tekan `Esc` untuk membatalkan dan kembali ke 1 kursor.

> **Tips:** Jika `Alt + m` bentrok dengan pintasan lain, Anda bisa mengganti `"Alt-m"` dengan `"Alt-N"` (`Alt + Shift + N`) atau memanggilnya langsung lewat `Ctrl + E` lalu ketik `multicursorall`.

Apakah Anda ingin bantuan untuk:

* **Menggabungkan seluruh fitur yang sudah dibuat** menjadi satu file `init.lua` lengkap agar rapi dan bebas duplikasi
* **Mengganti tombol pintas `Alt-m`** ke kombinasi tombol lain sesuai kebiasaan Anda






















<br>
