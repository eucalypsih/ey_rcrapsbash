# 

```bash
set indentchar " "

```

```bash
set tabstospaces true

```

```bash
set showchars "itab=▏,ispace=▏"

```

```bash
set tabsize 2

```

```bash
retab

```




qs: 
penjelasan untuk micro -plugin install fzf

---

aa: 
Perintah `micro -plugin install fzf` adalah **perintah terminal untuk mengunduh dan memasang plugin penghubung antara editor Micro dengan `fzf` (*fuzzy finder*)**, sehingga Anda bisa mencari dan membuka file secara interaktif langsung dari dalam editor.

## 1. Rincian Bagian Perintah

* `micro` : Memanggil program utama editor teks Micro di terminal.
* `-plugin` : *Flag* atau opsi khusus untuk menjalankan manajer paket plugin bawaan Micro tanpa membuka tampilan editor.
* `install fzf` : Instruksi untuk mengunduh plugin bernama `fzf` dari repositori resmi **Micro Plugins Directory** dan menyimpannya ke dalam direktori `~/.config/micro/plug/fzf`.

---

## 2. Syarat Wajib Sebelum Menggunakannya

Plugin ini hanya berfungsi sebagai jembatan (*wrapper*), bukan program pencari itu sendiri. Anda **wajib menginstal program `fzf` secara terpisah** di sistem operasi Anda agar plugin ini dapat berjalan:

* **Ubuntu / Debian:** `sudo apt install fzf`
* **Arch Linux:** `sudo pacman -S fzf`
* **macOS (Homebrew):** `brew install fzf`

---

## 3. Cara Pakai Setelah Terpasang

1. **Jalankan dari dalam Micro:** Tekan `Ctrl + E` untuk membuka *command bar*, ketik `fzf`, lalu tekan **Enter** —daftar seluruh file di folder proyek saat ini akan muncul dan bisa disaring cukup dengan mengetik beberapa huruf namanya.
2. **Pasang Tombol Pintas (Opsional):** Agar lebih cepat tanpa mengetik perintah, tambahkan pintasan berikut ke dalam file `~/.config/micro/bindings.json` (misalnya menggunakan `Ctrl + P` atau `Alt + F`):

   ```json
   {
       "Alt-f": "command:fzf"
   }
   
   ```

Apakah Anda ingin bantuan untuk:

* **Mengatur `fzf` agar menampilkan pratinjau isi file (*file preview*)** saat memilih file di dalam Micro
* **Menghubungkan `fzf` dengan `ripgrep` (`rg`)** supaya Anda bisa mencari baris teks/kode di seluruh folder sekaligus dari Micro

---

<br>

---

<br>

---

qc: 
ingin bantuan untuk **Menghubungkan `fzf` dengan `ripgrep` (`rg`)** supaya Anda bisa mencari baris teks/kode di seluruh folder sekaligus dari Micro

---

aa: 
Untuk mencari baris teks atau kode di seluruh folder proyek (*live grep*) dan langsung melompat ke file beserta nomor baris yang dipilih di Micro, Anda bisa membuat perintah khusus di `~/.config/micro/init.lua` menggunakan modul `micro/shell` yang memadukan `ripgrep` (`rg`) dan `fzf`.

## 1. Syarat Wajib di Sistem Anda

Pastikan program `ripgrep` (`rg`) dan `fzf` sudah terinstal di terminal Anda:

* **Ubuntu / Debian:** `sudo apt install ripgrep fzf`
* **Arch Linux:** `sudo pacman -S ripgrep fzf`
* **macOS:** `brew install ripgrep fzf`

---

## 2. Tambahkan Kode ke `~/.config/micro/init.lua`

Impor modul `micro/shell` di bagian paling atas `init.lua` Anda, lalu tambahkan fungsi `fzfRipgrep` berikut:

```lua
local shell = import("micro/shell")

```

Tambahkan fungsi pencarian teks di bawah ini ke dalam `init.lua`:

```lua
-- Mencari teks di seluruh folder dengan ripgrep + fzf dan membuka hasil di baris yang tepat
function fzfRipgrep(bp)
    -- Perintah rg mencari baris teks dengan nomor baris, lalu disaring oleh fzf
    local cmd = [[sh -c "rg --line-number --no-heading --color=always --smart-case '' | fzf --ansi --delimiter : --nth 3.. --preview 'head -n 100 {1}'"]]

    -- RunInteractiveShell menghentikan sementara tampilan Micro agar fzf interaktif tampil penuh
    local output, err = shell.RunInteractiveShell(cmd, false, true)

    if err == nil and output ~= nil and output ~= "" then
        -- Format hasil dari rg adalah: nama_file:nomor_baris:isi_teks
        local file, line = output:match("^([^:]+):(%d+):")
        if file and line then
            -- Buka file yang dipilih di tab baru atau buffer aktif
            local buf, bufErr = buffer.NewBufferFromFile(file)
            if bufErr == nil then
                bp:OpenBuffer(buf)
                -- Pindahkan kursor langsung ke nomor baris hasil pencarian (berbasis 0)
                local targetLine = tonumber(line) - 1
                if targetLine < 0 then targetLine = 0 end
                bp.Cursor:GotoLoc(buffer.Loc(0, targetLine))
                bp:Relocate()
            end
        end
    end
end

```

---

## 3. Daftarkan Perintah & Tombol Pintas di `init()`

Masukkan perintah `rgfzf` dan tombol pintasnya (misalnya `Alt + g` untuk Grep) ke dalam fungsi `init()` di `init.lua` Anda:

```lua
function init()
    -- Perintah lompat blok Bash (Alt + ])
    config.MakeCommand("jumpbashblock", jumpBashBlock, config.NoComplete)
    config.TryBindKey("Alt-]", "command:jumpbashblock", false)

    -- Perintah multi-cursor untuk semua kemunculan kata (Alt + m)
    config.MakeCommand("multicursorall", spawnMultiCursorAll, config.NoComplete)
    config.TryBindKey("Alt-m", "command:multicursorall", false)

    -- Perintah pencarian teks global ripgrep + fzf (Alt + g)
    config.MakeCommand("rgfzf", fzfRipgrep, config.NoComplete)
    config.TryBindKey("Alt-g", "command:rgfzf", false)

    -- Daftarkan indikator jumlah kursor di bilah status
    micro.SetStatusInfoFn("initlua.cursorCount")
end

```

---

## 4. Cara Menggunakan

1. Simpan file `~/.config/micro/init.lua` dan **restart Micro**.
2. Tekan `Alt + g` (atau tekan `Ctrl + E` lalu ketik `rgfzf`).
3. Ketik potongan kata, nama variabel, atau fungsi yang ingin dicari—`fzf` akan menyaring seluruh baris dari semua file di direktori saat ini secara instan.
4. Tekan **Enter** pada hasil yang diinginkan—Micro akan otomatis membuka file tersebut dan meletakkan kursor tepat di baris tempat kode ditemukan.

Apakah Anda ingin bantuan untuk:

* **Menggabungkan seluruh kode `init.lua`** dari awal sampai fitur `rgfzf` ini menjadi satu file utuh yang siap salin-tempel
* **Meningkatkan tampilan preview `fzf` menggunakan `bat`** (jika terinstal) agar cuplikan kode di jendela pratinjau memiliki pewarnaan sintaks dan menyorot baris yang dicari


```lua
local config = import("micro/config")
local buffer = import("micro/buffer")
local micro = import("micro")
local shell = import("micro/shell")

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

-- Mencari teks di seluruh folder dengan ripgrep + fzf dan membuka hasil di baris yang tepat
function fzfRipgrep(bp)
    -- Perintah rg mencari baris teks dengan nomor baris, lalu disaring oleh fzf
    local cmd = [[sh -c "rg --line-number --no-heading --color=always --smart-case '' | fzf --ansi --delimiter : --nth 3.. --preview 'head -n 100 {1}'"]]

    -- RunInteractiveShell menghentikan sementara tampilan Micro agar fzf interaktif tampil penuh
    local output, err = shell.RunInteractiveShell(cmd, false, true)

    if err == nil and output ~= nil and output ~= "" then
        -- Format hasil dari rg adalah: nama_file:nomor_baris:isi_teks
        local file, line = output:match("^([^:]+):(%d+):")
        if file and line then
            -- Buka file yang dipilih di tab baru atau buffer aktif
            local buf, bufErr = buffer.NewBufferFromFile(file)
            if bufErr == nil then
                bp:OpenBuffer(buf)
                -- Pindahkan kursor langsung ke nomor baris hasil pencarian (berbasis 0)
                local targetLine = tonumber(line) - 1
                if targetLine < 0 then targetLine = 0 end
                bp.Cursor:GotoLoc(buffer.Loc(0, targetLine))
                bp:Relocate()
            end
        end
    end
end

-- Inisialisasi perintah dan tombol pintas saat Micro dimulai
function init()
    config.MakeCommand("jumpbashblock", jumpBashBlock, config.NoComplete)
    config.TryBindKey("Alt-]", "command:jumpbashblock", false)

    -- Perintah multi-cursor untuk semua kemunculan kata (Alt + m)
    config.MakeCommand("multicursorall", spawnMultiCursorAll, config.NoComplete)
    config.TryBindKey("Alt-m", "command:multicursorall", false)

    -- Perintah pencarian teks global ripgrep + fzf (Alt + g)
    config.MakeCommand("rgfzf", fzfRipgrep, config.NoComplete)
    config.TryBindKey("Alt-g", "command:rgfzf", false)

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














<br>
