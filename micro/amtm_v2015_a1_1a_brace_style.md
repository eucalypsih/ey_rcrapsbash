# 

qs: 
apakah bisa lompat if ke fi menggunakan kombinasi yang tersedia micro text editor berdasarkan source code yang tersedia didalamnya

---

aa: 
**Tidak bisa secara bawaan.** Berdasarkan *source code* resmi **Micro text editor**, tidak ada fungsi atau kombinasi tombol (*keybinding*) bawaan yang mendukung lompatan antarkata kunci blok kode seperti `if` ke `fi` (biasa ditemukan di skrip Bash/Shell).

### Penjelasan Berdasarkan Source Code Micro

* **Hanya mendukung tanda kurung (*Brace*)** Di dalam kode sumber Micro (tepatnya pada fungsi `FindMatchingBrace` dan aksi `JumpToMatchingBrace`), fitur pencocokan pasangan hanya diprogram secara statis untuk karakter tanda kurung tunggal seperti `()`, `{}`, dan `[]`.
* **Tidak ada *parser* pasangan kata kunci** Micro tidak memiliki logika *built-in* untuk mengenali pasangan sintaks berbasis kata (seperti `if` – `fi`, `do` – `done`, atau `case` – `esac`). Fitur penyorotan sintaks (*syntax highlighting*) yang ada di dalamnya pun hanya berfungsi untuk pewarnaan teks, bukan untuk navigasi kursor.
* **Tidak terikat *shortcut default*** Bahkan aksi `JumpToMatchingBrace` untuk tanda kurung pun tidak memiliki kombinasi tombol *default* di konfigurasi bawaan Micro dan harus diatur manual di file `~/.config/micro/bindings.json`.

### Solusi Alternatif yang Bisa Dilakukan

Jika Anda sering mengedit skrip *shell* di Micro dan membutuhkan fitur lompat `if` ke `fi`, Anda bisa menggunakan salah satu cara berikut:

1. **Menggunakan Plugin Pihak Ketiga (`bounce`)**
   Anda bisa memasang plugin seperti **micro-bounce** (terinspirasi dari fitur `%` di Vim) yang memperluas kemampuan lompat pasangan blok.
2. **Membuat Skrip Lua Kustom (`init.lua`)**
   Karena Micro mendukung ekstensi melalui bahasa Lua, Anda dapat menulis fungsi kustom sendiri di `~/.config/micro/init.lua` yang membaca kata di bawah kursor (`if` atau `fi`), menghitung tingkat kedalaman blok bersarang (*nested block*), lalu memindahkan kursor menggunakan `bp.Cursor:GotoLoc()`.
3. **Navigasi Manual Cepat**
   Untuk penggunaan darurat tanpa konfigurasi tambahan, gunakan pencarian cepat dengan menekan `Ctrl + F`, ketik `fi`, lalu tekan `Enter` untuk melompat ke kemunculan berikutnya.

Apakah Anda ingin saya buatkan **skrip Lua kustom (`init.lua`)** beserta cara mengatur *shortcut*-nya agar Micro bisa melompat dari `if` ke `fi` (dan sebaliknya)?

---

qs: 
bagaimana cara menggunakan fitur JumpToMatchingBrace

---

aa: 
Untuk menggunakan fitur `JumpToMatchingBrace` di Micro text editor, Anda harus mendaftarkannya ke sebuah tombol pintas (*shortcut*) terlebih dahulu karena fitur ini tidak memiliki tombol bawaan.

Pilih salah satu dari dua cara di bawah ini untuk mengaturnya:

### Cara 1: Menggunakan Perintah `bind` (Paling Praktis)

Anda bisa langsung mengatur *shortcut* dari dalam editor Micro tanpa mengedit file konfigurasi secara manual.

1. Buka file apa saja menggunakan `micro`.
2. Tekan `Ctrl + E` untuk membuka bilah perintah (*command bar*) di bagian bawah.
3. Ketik perintah berikut (misalnya kita gunakan kombinasi `Alt + b`) lalu tekan Enter:

   ```text
   bind Alt-b JumpToMatchingBrace
   ```

   *(Anda bisa mengganti `Alt-b` dengan kombinasi lain yang tidak bentrok, seperti `Ctrl-j` atau `F4`).*

Perintah ini akan otomatis menyimpan pengaturan Anda ke dalam file `~/.config/micro/bindings.json`.

---

### Cara 2: Mengedit File `bindings.json` Secara Manual

Jika Anda lebih suka mengatur konfigurasi lewat file, ikuti langkah ini:

1. Buka file konfigurasi *keybinding* Micro lewat terminal:

   ```bash
   micro ~/.config/micro/bindings.json
   ```

   *(Jika file belum ada, Micro akan membuatkannya sebagai file baru).*

2. Tambahkan baris pengaturan berikut ke dalam format JSON:

   ```json
   {
       "Alt-b": "JumpToMatchingBrace"
   }
   ```

   *(Catatan: Jika sudah ada pengaturan lain di dalam file tersebut, pastikan Anda menambahkan tanda koma `,` di akhir baris sebelumnya agar format JSON tetap valid).*

3. Simpan file dengan `Ctrl + S` dan keluar dengan `Ctrl + Q`.

---

### Cara Menggunakan di Dalam Kode

1. Arahkan kursor Anda tepat berada di atas atau tepat di sebelah karakter pembuka/penutup pasangan tanda kurung, yaitu `(`, `)`, `{`, `}`, `[`, atau `]`.
2. Tekan tombol *shortcut* yang sudah Anda atur tadi (misalnya `Alt + b`).
3. Kursor akan langsung melompat ke tanda kurung pasangannya secara otomatis.

---

qa: 
Apakah Anda butuh bantuan untuk **mengecek daftar tombol bawaan Micro** agar *shortcut* baru Anda tidak bentrok dengan fungsi yang sudah ada?

---

qs: 
fitur ini sudah cukup bagus (FindMatchingBrace, JumpToMatchingBrace), tinggal menambahkan fitur tambahan yang support if else fi di bagian source code

---

aa: 
Untuk menambahkan dukungan lompat antar-blok kata kunci seperti `if` -> `else` -> `fi` langsung ke dalam *source code* Micro (yang ditulis dalam bahasa Go), Anda perlu memodifikasi beberapa bagian inti di repositori Micro sebelum mengompilasinya ulang.

Karena fungsi `FindMatchingBrace` bawaan hanya dirancang untuk mencocokkan satu karakter (*rune* tunggal seperti `{` dan `}`), cara terbersih adalah **membuat fungsi pencocokan kata kunci terpisah lalu menggabungkannya di dalam aksi `JumpToMatchingBrace`**.

Berikut adalah panduan bagian *source code* Micro yang perlu Anda ubah:

### 1. Lokasi File di Source Code Micro

Masuk ke direktori *source code* Micro Anda dan fokus pada dua file utama ini:

1. `internal/buffer/buffer.go`: Tempat fungsi `FindMatchingBrace` berada. Di sini kita akan menambahkan logika pencarian pasangan kata (`if`, `else`, `fi`).
2. `internal/action/actions.go`: Tempat fungsi aksi `JumpToMatchingBrace(h *BufPane)` berada. Di sini kita akan memanggil logika pencarian baru jika kursor tidak berada di tanda kurung.

---

### 2. Modifikasi `internal/buffer/buffer.go`

Tambahkan fungsi baru (misalnya `FindMatchingKeyword`) di bawah fungsi `FindMatchingBrace` yang sudah ada. Fungsi ini membaca kata di posisi kursor, lalu memindai baris ke depan atau ke belakang sambil menghitung kedalaman blok bersarang (*nested depth*).

```go
// Tambahkan di internal/buffer/buffer.go
func (b *Buffer) FindMatchingKeyword(pos Loc) (Loc, bool) {
	line := string(b.LineBytes(pos.Y))
	
	// Ekstrak kata di sekitar kursor (pos.X)
	start, end := pos.X, pos.X
	for start > 0 && isWordChar(rune(line[start-1])) {
		start--
	}
	for end < len(line) && isWordChar(rune(line[end])) {
		end++
	}
	if start == end {
		return Loc{}, false
	}
	word := line[start:end]

	// Tentukan arah pencarian berdasarkan kata kunci
	if word == "if" || word == "else" {
		depth := 0
		for y := pos.Y; y < b.LinesNum(); y++ {
			tokens := tokenizeWords(string(b.LineBytes(y)))
			for _, tok := range tokens {
				if y == pos.Y && tok.col <= start {
					continue
				}
				if tok.word == "if" {
					depth++
				} else if tok.word == "else" && depth == 0 {
					return Loc{X: tok.col, Y: y}, true
				} else if tok.word == "fi" {
					if depth == 0 {
						return Loc{X: tok.col, Y: y}, true
					}
					depth--
				}
			}
		}
	} else if word == "fi" {
		depth := 0
		for y := pos.Y; y >= 0; y-- {
			tokens := tokenizeWords(string(b.LineBytes(y)))
			for i := len(tokens) - 1; i >= 0; i-- {
				tok := tokens[i]
				if y == pos.Y && tok.col >= start {
					continue
				}
				if tok.word == "fi" {
					depth++
				} else if tok.word == "if" {
					if depth == 0 {
						return Loc{X: tok.col, Y: y}, true
					}
					depth--
				}
			}
		}
	}

	return Loc{}, false
}

```

*(Catatan: Anda perlu menambahkan fungsi pembantu sederhana `isWordChar` dan `tokenizeWords` yang memecah baris teks menjadi daftar kata beserta indeks kolomnya `col`, serta mengabaikan kata yang berada di dalam string/komentar jika diperlukan).*

---

### 3. Modifikasi `internal/action/actions.go`

Buka file `internal/action/actions.go` dan cari fungsi `JumpToMatchingBrace`. Ubah alurnya agar jika `FindMatchingBrace` tidak menemukan tanda kurung di kursor, Micro langsung mencoba mencari pasangan kata kunci (`if` / `else` / `fi`):

```go
// Di dalam internal/action/actions.go
func (h *BufPane) JumpToMatchingBrace() bool {
	// 1. Cek tanda kurung bawaan terlebih dahulu ((), {}, [])
	mb, left, found := h.Buf.FindMatchingBrace(h.Cursor.Loc)
	if found {
		if !left {
			h.Cursor.GotoLoc(mb)
		} else {
			h.Cursor.GotoLoc(mb.Move(1, h.Buf))
		}
		h.Relocate()
		return true
	}

	// 2. Fallback: Cek kata kunci blok (if -> else -> fi -> if)
	kwLoc, kwFound := h.Buf.FindMatchingKeyword(h.Cursor.Loc)
	if kwFound {
		h.Cursor.GotoLoc(kwLoc)
		h.Relocate()
		return true
	}

	return false
}

```

### 4. Kompilasi Ulang (Build)

Setelah menyimpan perubahan pada kedua file tersebut, kompilasi ulang biner Micro dari folder utama *source code*:

```bash
make build
# Atau jika menggunakan go build langsung:
go build -o micro ./cmd/micro
```

Pindahkan biner `micro` hasil kompilasi baru ke direktori PATH Anda (misalnya `/usr/local/bin/micro`). Kini, tombol *shortcut* `JumpToMatchingBrace` yang sudah Anda atur sebelumnya akan otomatis berfungsi untuk melompat di antara tanda kurung maupun blok `if` -> `else` -> `fi` -> `if`.

Apakah Anda ingin saya tuliskan juga **kode lengkap fungsi pembantu (`tokenizeWords` & `isWordChar`) beserta penanganan `elif`** agar siap langsung di-*compile* tanpa *error*?

---

Terima kasih telah melampirkan kedua file *source code* asli (`buffer.go` dan `actions.go`). Dari kode tersebut, terlihat Micro sudah memiliki fungsi utilitas bawaan `util.IsWordChar(r)` dan menangani indeks kolom berbasis `rune` (bukan *byte* mentah) untuk mendukung karakter UTF-8 secara akurat.

Berikut adalah modifikasi lengkap dan siap *compile* untuk kedua file tersebut agar mendukung lompatan siklus `if` -> `elif` -> `else` -> `fi` -> `if` (termasuk blok bersarang/*nested*):

### 1. Modifikasi File `internal/buffer/buffer.go`

Tambahkan kode berikut tepat di bawah fungsi `FindMatchingBrace` (sekitar baris 814 pada file Anda):

```go
type wordToken struct {
	word string
	col  int
}

func tokenizeLineWords(line []rune) []wordToken {
	var tokens []wordToken
	n := len(line)
	i := 0
	for i < n {
		if util.IsWordChar(line[i]) {
			start := i
			for i < n && util.IsWordChar(line[i]) {
				i++
			}
			tokens = append(tokens, wordToken{
				word: string(line[start:i]),
				col:  start,
			})
		} else {
			i++
		}
	}
	return tokens
}

// FindMatchingKeyword mencari pasangan kata kunci blok shell (if, elif, else, fi)
// dan mengembalikan lokasi kolom awal kata tersebut beserta status ditemukan.
func (b *Buffer) FindMatchingKeyword(start Loc) (Loc, bool) {
	curLine := []rune(string(b.LineBytes(start.Y)))
	if len(curLine) == 0 {
		return start, false
	}

	// Cek posisi kursor pada kata (atau 1 karakter di kiri kursor jika matchbraceleft aktif)
	posX := start.X
	if posX >= len(curLine) || !util.IsWordChar(curLine[posX]) {
		if b.Settings["matchbraceleft"].(bool) && posX-1 >= 0 && posX-1 < len(curLine) && util.IsWordChar(curLine[posX-1]) {
			posX--
		} else {
			return start, false
		}
	}

	// Cari batas awal dan akhir kata di bawah kursor
	wStart := posX
	for wStart > 0 && util.IsWordChar(curLine[wStart-1]) {
		wStart--
	}
	wEnd := posX
	for wEnd < len(curLine) && util.IsWordChar(curLine[wEnd]) {
		wEnd++
	}

	word := string(curLine[wStart:wEnd])

	switch word {
	case "if", "elif", "else":
		// Lompat maju ke elif / else berikutnya (jika dari if/elif) atau ke fi penutup
		depth := 0
		for y := start.Y; y < b.LinesNum(); y++ {
			tokens := tokenizeLineWords([]rune(string(b.LineBytes(y))))
			for _, tok := range tokens {
				if y == start.Y && tok.col <= wStart {
					continue
				}
				if tok.word == "if" {
					depth++
				} else if depth == 0 && (tok.word == "elif" || tok.word == "else") && word != "else" {
					return Loc{tok.col, y}, true
				} else if tok.word == "fi" {
					if depth == 0 {
						return Loc{tok.col, y}, true
					}
					depth--
				}
			}
		}

	case "fi":
		// Lompat mundur kembali ke kata kunci 'if' pembuka
		depth := 0
		for y := start.Y; y >= 0; y-- {
			tokens := tokenizeLineWords([]rune(string(b.LineBytes(y))))
			for i := len(tokens) - 1; i >= 0; i-- {
				tok := tokens[i]
				if y == start.Y && tok.col >= wStart {
					continue
				}
				if tok.word == "fi" {
					depth++
				} else if tok.word == "if" {
					if depth == 0 {
						return Loc{tok.col, y}, true
					}
					depth--
				}
			}
		}
	}

	return start, false
}

```

---

### 2. Modifikasi File `internal/action/actions.go`

Ganti fungsi `JumpToMatchingBrace` Anda (di sekitar baris 1152) dengan versi berikut agar memanggil `FindMatchingKeyword` ketika kursor tidak berada di atas tanda kurung:

```go
// JumpToMatchingBrace moves the cursor to the matching brace if it is
// currently on a brace, or matching keyword block (if/elif/else/fi)
func (h *BufPane) JumpToMatchingBrace() bool {
	matchingBrace, left, found := h.Buf.FindMatchingBrace(h.Cursor.Loc)
	if found {
		if h.Buf.Settings["matchbraceleft"].(bool) {
			if left {
				h.Cursor.GotoLoc(matchingBrace)
			} else {
				h.Cursor.GotoLoc(matchingBrace.Move(1, h.Buf))
			}
		} else {
			h.Cursor.GotoLoc(matchingBrace)
		}
		h.Relocate()
		return true
	}

	matchingKeyword, kwFound := h.Buf.FindMatchingKeyword(h.Cursor.Loc)
	if kwFound {
		h.Cursor.GotoLoc(matchingKeyword)
		h.Relocate()
		return true
	}

	return false
}

```

---

### Keunggulan Penyesuaian dengan Kode Asli Anda

* **Aman untuk Karakter Unicode/UTF-8:** Menggunakan `[]rune(string(b.LineBytes(...)))` dan `util.IsWordChar`, persis seperti standar yang digunakan `FindMatchingBrace` dan `WordAt` di `buffer.go`.
* **Mendukung `matchbraceleft`:** Jika kursor berada tepat di karakter spasi setelah huruf terakhir `if` atau `fi` (dan pengaturan `matchbraceleft` aktif), lompatan tetap akan berfungsi secara alami mengikuti perilaku tanda kurung bawaan Micro.
* **Alur Siklus Lengkap:** Menekan *shortcut* secara berulang saat kursor di `if` akan melompat berurutan: `if` -> `elif` -> `else` -> `fi` -> kembali ke `if`.

Apakah Anda juga ingin menambahkan dukungan pasangan blok lain (seperti `do` – `done`, `case` – `esac`, atau `for` / `while`) ke dalam fungsi `FindMatchingKeyword` tersebut?

---

qs: 
Tambahkan tampilan underscore seperti yang ada di FindMatchingBrace

---

aa: 
Untuk menampilkan garis bawah (*underscore* / *underline*) secara otomatis pada pasangan `if` / `elif` / `else` / `fi` saat kursor melewatinya, Anda juga perlu memodifikasi modul tampilan di file `internal/display/bufwindow.go`.

Di dalam arsitektur Micro, fitur *highlight* garis bawah tanda kurung tidak dirender oleh `buffer.go` maupun `actions.go`, melainkan oleh fungsi `display()` di dalam `internal/display/bufwindow.go` (saat pengaturan `matchbrace` bernilai `true`).

Berikut adalah cara menyambungkan fungsi `FindMatchingKeyword` yang sudah Anda buat ke sistem rendering garis bawah Micro:

### 1. Perbarui `FindMatchingKeyword` di `internal/buffer/buffer.go`

Ubah nilai kembalian (*return value*) `FindMatchingKeyword` agar juga mengembalikan panjang kata (`int`) yang cocok (misalnya `2` untuk `if` / `fi`, `4` untuk `elif` / `else`), sehingga modul tampilan tahu berapa banyak huruf yang harus digarisbawahi.

```go
// Ubah signature fungsi di internal/buffer/buffer.go menjadi:
func (b *Buffer) FindMatchingKeyword(start Loc) (Loc, int, bool) {
	curLine := []rune(string(b.LineBytes(start.Y)))
	if len(curLine) == 0 {
		return start, 0, false
	}

	posX := start.X
	if posX >= len(curLine) || !util.IsWordChar(curLine[posX]) {
		if b.Settings["matchbraceleft"].(bool) && posX-1 >= 0 && posX-1 < len(curLine) && util.IsWordChar(curLine[posX-1]) {
			posX--
		} else {
			return start, 0, false
		}
	}

	wStart := posX
	for wStart > 0 && util.IsWordChar(curLine[wStart-1]) {
		wStart--
	}
	wEnd := posX
	for wEnd < len(curLine) && util.IsWordChar(curLine[wEnd]) {
		wEnd++
	}

	word := string(curLine[wStart:wEnd])

	switch word {
	case "if", "elif", "else":
		depth := 0
		for y := start.Y; y < b.LinesNum(); y++ {
			tokens := tokenizeLineWords([]rune(string(b.LineBytes(y))))
			for _, tok := range tokens {
				if y == start.Y && tok.col <= wStart {
					continue
				}
				if tok.word == "if" {
					depth++
				} else if depth == 0 && (tok.word == "elif" || tok.word == "else") && word != "else" {
					return Loc{tok.col, y}, len(tok.word), true
				} else if tok.word == "fi" {
					if depth == 0 {
						return Loc{tok.col, y}, len(tok.word), true
					}
					depth--
				}
			}
		}

	case "fi":
		depth := 0
		for y := start.Y; y >= 0; y-- {
			tokens := tokenizeLineWords([]rune(string(b.LineBytes(y))))
			for i := len(tokens) - 1; i >= 0; i-- {
				tok := tokens[i]
				if y == start.Y && tok.col >= wStart {
					continue
				}
				if tok.word == "fi" {
					depth++
				} else if tok.word == "if" {
					if depth == 0 {
						return Loc{tok.col, y}, len(tok.word), true
					}
					depth--
				}
			}
		}
	}

	return start, 0, false
}


```

*(Jangan lupa sesuaikan pemanggilan di `internal/action/actions.go` menjadi `matchingKeyword, _, kwFound := h.Buf.FindMatchingKeyword(h.Cursor.Loc)`).*

---

### 2. Modifikasi `internal/display/bufwindow.go`

Buka file `internal/display/bufwindow.go` dan cari bagian yang memanggil `FindMatchingBrace` (biasanya di dalam method `drawLine` atau `Display` di mana gaya `tcell.Style` mendapat atribut `.Underline(true)`).

Tambahkan pengecekan `FindMatchingKeyword` tepat di bawah blok `FindMatchingBrace` seperti pola berikut:

```go
// Di dalam internal/display/bufwindow.go
// Cari blok yang mirip dengan kode bawaan Micro ini:
var matchingBrace buffer.Loc
var hasMatchingBrace bool
var matchingKeyword buffer.Loc
var matchingKeywordLen int
var hasMatchingKeyword bool

if w.Buf.Settings["matchbrace"].(bool) {
	matchingBrace, _, hasMatchingBrace = w.Buf.FindMatchingBrace(w.Buf.GetActiveCursor().Loc)
	if !hasMatchingBrace {
		matchingKeyword, matchingKeywordLen, hasMatchingKeyword = w.Buf.FindMatchingKeyword(w.Buf.GetActiveCursor().Loc)
	}
}


```

Selanjutnya, pada *loop* per karakter (`x`, `y`) saat Micro menggambar teks ke layar terminal dan menerapkan garis bawah pada `matchingBrace`, tambahkan kondisi rentang karakter untuk `matchingKeyword`:

```go
// Cari bagian yang menerapkan Underline pada matchingBrace:
if hasMatchingBrace && matchingBrace.X == x && matchingBrace.Y == y {
	style = style.Underline(true)
}

// Tambahkan tepat di bawahnya untuk menggarisbawahi seluruh huruf kata pasangan (misal "fi" atau "else"):
if hasMatchingKeyword && matchingKeyword.Y == y && x >= matchingKeyword.X && x < matchingKeyword.X+matchingKeywordLen {
	style = style.Underline(true)
}


```

### Cara Kerja Hasil Akhir

1. Saat kursor Anda digerakkan ke atas kata `if`, Micro otomatis memberi **garis bawah (`_`)** di bawah seluruh huruf kata pasangannya (`elif`, `else`, atau `fi`) secara *real-time*.
2. Saat kursor berada di atas `fi`, Micro otomatis menggarisbawahi kata `if` pembukanya di atas.
3. Fitur ini otomatis mengikuti pengaturan bawaan `matchbrace` (aktif secara *default*, dan bisa dimatikan dengan perintah `> set matchbrace false`).

Jika struktur kode di dalam file `internal/display/bufwindow.go` milik Anda sedikit berbeda dari versi di atas, Anda bisa menempelkan isi file tersebut ke sini agar saya tunjukkan baris penempatan yang persis?

---

aa: 
Dari file `internal/display/bufwindow.go` asli yang Anda kirimkan, terlihat bahwa Micro menggunakan slice `matchingBraces []buffer.Loc` untuk menyimpan setiap koordinat `(X, Y)` yang harus digarisbawahi (*underline*) atau di-*highlight*.

Dengan arsitektur ini, Anda **tidak perlu mengubah logika penggambaran di `getRuneStyle` sama sekali**. Cukup tambahkan semua koordinat huruf dari kata kunci pasangan (dan kata kunci di bawah kursor) ke dalam slice `matchingBraces` tersebut.

Berikut adalah perubahan lengkap dan rapi untuk ketiga file Anda:

### 1. File `internal/buffer/buffer.go`

Ubah `FindMatchingKeyword` agar mengembalikan **koordinat awal kata di kursor (`Loc`)**, **panjang kata di kursor (`int`)**, **koordinat kata pasangan (`Loc`)**, **panjang kata pasangan (`int`)**, dan **status ditemukan (`bool`)**:

- from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/internal/buffer/buffer.go`
```go
type wordToken struct {
	word string
	col  int
}

func tokenizeLineWords(line []rune) []wordToken {
	var tokens []wordToken
	n := len(line)
	i := 0
	for i < n {
		if util.IsWordChar(line[i]) {
			start := i
			for i < n && util.IsWordChar(line[i]) {
				i++
			}
			tokens = append(tokens, wordToken{
				word: string(line[start:i]),
				col:  start,
			})
		} else {
			i++
		}
	}
	return tokens
}

// FindMatchingKeyword mengembalikan:
// (lokasi kata di kursor, panjang kata di kursor, lokasi kata pasangan, panjang kata pasangan, ditemukan)
func (b *Buffer) FindMatchingKeyword(start Loc) (Loc, int, Loc, int, bool) {
	curLine := []rune(string(b.LineBytes(start.Y)))
	if len(curLine) == 0 {
		return start, 0, start, 0, false
	}

	posX := start.X
	if posX >= len(curLine) || !util.IsWordChar(curLine[posX]) {
		if b.Settings["matchbraceleft"].(bool) && posX-1 >= 0 && posX-1 < len(curLine) && util.IsWordChar(curLine[posX-1]) {
			posX--
		} else {
			return start, 0, start, 0, false
		}
	}

	wStart := posX
	for wStart > 0 && util.IsWordChar(curLine[wStart-1]) {
		wStart--
	}
	wEnd := posX
	for wEnd < len(curLine) && util.IsWordChar(curLine[wEnd]) {
		wEnd++
	}

	word := string(curLine[wStart:wEnd])
	curLoc := Loc{wStart, start.Y}
	curLen := len(word)

	switch word {
	case "if", "elif", "else":
		depth := 0
		for y := start.Y; y < b.LinesNum(); y++ {
			tokens := tokenizeLineWords([]rune(string(b.LineBytes(y))))
			for _, tok := range tokens {
				if y == start.Y && tok.col <= wStart {
					continue
				}
				if tok.word == "if" {
					depth++
				} else if depth == 0 && (tok.word == "elif" || tok.word == "else") && word != "else" {
					return curLoc, curLen, Loc{tok.col, y}, len(tok.word), true
				} else if tok.word == "fi" {
					if depth == 0 {
						return curLoc, curLen, Loc{tok.col, y}, len(tok.word), true
					}
					depth--
				}
			}
		}

	case "fi":
		depth := 0
		for y := start.Y; y >= 0; y-- {
			tokens := tokenizeLineWords([]rune(string(b.LineBytes(y))))
			for i := len(tokens) - 1; i >= 0; i-- {
				tok := tokens[i]
				if y == start.Y && tok.col >= wStart {
					continue
				}
				if tok.word == "fi" {
					depth++
				} else if tok.word == "if" {
					if depth == 0 {
						return curLoc, curLen, Loc{tok.col, y}, len(tok.word), true
					}
					depth--
				}
			}
		}
	}

	return start, 0, start, 0, false
}



```

---

### 2. File `internal/action/actions.go`

Sesuaikan pemanggilan `FindMatchingKeyword` di dalam `JumpToMatchingBrace` (baris 1152):

- from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/internal/action/actions.go`
```go
func (h *BufPane) JumpToMatchingBrace() bool {
	matchingBrace, left, found := h.Buf.FindMatchingBrace(h.Cursor.Loc)
	if found {
		if h.Buf.Settings["matchbraceleft"].(bool) {
			if left {
				h.Cursor.GotoLoc(matchingBrace)
			} else {
				h.Cursor.GotoLoc(matchingBrace.Move(1, h.Buf))
			}
		} else {
			h.Cursor.GotoLoc(matchingBrace)
		}
		h.Relocate()
		return true
	}

	_, _, matchingKeyword, _, kwFound := h.Buf.FindMatchingKeyword(h.Cursor.Loc)
	if kwFound {
		h.Cursor.GotoLoc(matchingKeyword)
		h.Relocate()
		return true
	}

	return false
}



```

---

### 3. File `internal/display/bufwindow.go`

Pada fungsi `displayBuffer()` (tepat di baris **360–380** pada file yang Anda kirim), tambahkan blok `else` untuk memasukkan seluruh huruf dari kata kunci pasangan (dan kata di kursor) ke `matchingBraces`:

- from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/internal/display/bufwindow.go`
```go
	var matchingBraces []buffer.Loc
	// bracePairs is defined in buffer.go
	if b.Settings["matchbrace"].(bool) {
		for _, c := range b.GetCursors() {
			if c.HasSelection() {
				continue
			}

			mb, left, found := b.FindMatchingBrace(c.Loc)
			if found {
				matchingBraces = append(matchingBraces, mb)
				if !left {
					if b.Settings["matchbracestyle"].(string) != "highlight" {
						matchingBraces = append(matchingBraces, c.Loc)
					}
				} else {
					matchingBraces = append(matchingBraces, c.Loc.Move(-1, b))
				}
			} else {
				curKw, curKwLen, matchKw, matchKwLen, kwFound := b.FindMatchingKeyword(c.Loc)
				if kwFound {
					for i := 0; i < matchKwLen; i++ {
						matchingBraces = append(matchingBraces, buffer.Loc{X: matchKw.X + i, Y: matchKw.Y})
					}
					if b.Settings["matchbracestyle"].(string) != "highlight" {
						for i := 0; i < curKwLen; i++ {
							matchingBraces = append(matchingBraces, buffer.Loc{X: curKw.X + i, Y: curKw.Y})
						}
					}
				}
			}
		}
	}



```

### Hasil Akhir yang Didapatkan

* **Mendukung Multi-Cursor:** Karena berada di dalam *loop* `for _, c := range b.GetCursors()`, fitur garis bawah bekerja bahkan jika Anda memiliki banyak kursor aktif sekaligus.
* **Otomatis Mengikuti Tema & Gaya:** Selain mode garis bawah (`matchbracestyle = "underline"`), fitur ini juga otomatis mendukung mode sorot terbalik (`matchbracestyle = "highlight"`) dan warna kustom tema `match-brace`.

Apakah Anda siap mengompilasi ulang dengan `go build`, atau ingin menambahkan **filter pengecualian komentar (`#`) dan teks dalam tanda kutip (`"..."`)** agar kata `if` / `fi` di dalam komentar tidak ikut terdeteksi?

---

qs: 
Menyertakan di help keybindings, agar seragam

---

aa: 
Untuk menyertakan dokumentasi `JumpToMatchingBrace` (beserta dukungan `if` / `elif` / `else` / `fi`) ke dalam halaman *help* internal Micro, Anda perlu memodifikasi file dokumentasi runtime `runtime/help/keybindings.md`.

File Markdown di dalam folder `runtime/` langsung disematkan (*embedded*) ke dalam biner Micro saat proses kompilasi (`go build`). Jadi, setiap perubahan pada `runtime/help/keybindings.md` akan otomatis muncul saat Anda menjalankan perintah `> help keybindings` di dalam editor.

### 1. Edit File `runtime/help/keybindings.md`

Buka file `runtime/help/keybindings.md` di repositori *source code* Micro Anda, lalu cari bagian daftar aksi navigasi (biasanya di sekitar `JumpLine` atau daftar aksi tanpa *default binding*).

Tambahkan baris deskripsi berikut dengan format tabel/daftar yang seragam dengan baris lainnya:

```markdown

| Action | Default Keybinding | Description |
| :--- | :--- | :--- |
...

| `JumpToMatchingBrace` | *None* | Jumps to the matching brace (`()`, `{}`, `[]`) or shell keyword (`if`, `elif`, `else`, `fi`) |
```

*(Catatan: Sesuaikan indentasi atau format daftar bullet/tabel dengan versi `keybindings.md` di repositori Anda).*

---

### 2. Opsional: Tambahkan Default Keybinding (Jika Diinginkan)

Jika Anda ingin aksi ini langsung aktif tanpa harus diatur manual di `bindings.json` setiap kali menginstal biner baru, Anda juga bisa mendaftarkannya secara bawaan di `internal/action/defaults.go`:

1. Buka file `internal/action/defaults.go` dan cari fungsi `DefaultBindings()`.
2. Tambahkan kombinasi tombol default (misalnya `Alt-b`):

```go
   "Alt-b": "JumpToMatchingBrace",
```

3. Jika Anda menambahkan tombol bawaan di sini, ubah kolom `*None*` pada `runtime/help/keybindings.md` di langkah 1 menjadi `Alt-b`.

---

### 3. Kompilasi Ulang Biner Micro

Karena file di dalam folder `runtime/` dikemas ke dalam biner Go menggunakan paket `go:embed`, pastikan Anda menjalankan *build* dari direktori akar (*root*) repositori Micro:

```bash
go build -o micro ./cmd/micro
```

Setelah biner baru dijalankan, tekan `Ctrl + E`, ketik `help keybindings`, lalu tekan Enter untuk memverifikasi bahwa keterangan `JumpToMatchingBrace` sudah tampil seragam di layar bantuan.

Apakah Anda ingin menempelkan potongan isi `runtime/help/keybindings.md` atau `internal/action/defaults.go` agar saya bantu sesuaikan format penulisan dan posisi barisnya secara persis?

---

aa: 
Berdasarkan isi file asli yang Anda kirimkan, berikut adalah fakta pentingnya:

1. `JumpToMatchingBrace` sudah terdaftar di dalam `Full list of possible actions` pada file `keybindings.md` (sekitar baris 295).
2. `Alt-b` ternyata sudah dipakai secara *default* oleh `WordLeft` (pada bagian Emacs-style keybindings di `keybindings.md`). Jadi kita sebaiknya memakai tombol bebas seperti `Alt-j` atau `Alt-m` (tapi `Alt-m` dipakai `SpawnMultiCursorSelect`, jadi `Alt-j` aman dan kosong!).
3. Map `bufdefaults` berada di file terpisah (`internal/action/bufdefaults.go` atau `defaults_posix.go` / `defaults_windows.go`), yang dipanggil oleh `DefaultBindings("buffer")` di `defaults.go`.

Agar seragam antara kode program dan dokumentasi *help* internal, lakukan penyesuaian berikut:

---

### 1. Dokumentasikan Perilaku Baru di `runtime/help/keybindings.md`

Di bawah daftar `Full list of possible actions` (tepat di bawah penjelasan `StartOfTextToggle` dan `CutLine`, sekitar baris 305), tambahkan paragraf penjelasan singkat yang seragam dengan gaya bahasa dokumentasi Micro:

```markdown
The `JumpToMatchingBrace` action jumps between matching brace characters (`()`, `{}`, `[]`) as well as shell conditional block keywords (`if`, `elif`, `else`, `fi`).
```

Dan jika Anda menetapkan tombol bawaan (misalnya `Alt-j`), tambahkan juga barisnya di dalam blok JSON `# Default keybinding configuration.` di `runtime/help/keybindings.md` (sekitar baris 475):

```jsonc
    "Alt-j":        "JumpToMatchingBrace",
```

---

### 2. Daftarkan Shortcut Bawaan di `bufdefaults` (Opsional)

Karena pada file `defaults.go` Anda variabel `bufdefaults` direferensikan dari file lain di paket `action`, cari deklarasi `var bufdefaults = map[string]string{` (biasanya di `internal/action/defaults.go` bagian bawah atau `internal/action/bufdefaults.go`), lalu tambahkan:

```go
"Alt-j": "JumpToMatchingBrace",

```

*(Pastikan Anda menggunakan `"Alt-j"` atau `"Ctrl-b"` tidak dipakai karena `"Ctrl-b"` adalah `ShellMode`. `"Alt-j"` sepenuhnya kosong di daftar default Micro).*

---

### 3. Jangan Lupa `runtime/help/options.md` (Jika Ingin Lengkap)

Karena Anda juga menambahkan fitur garis bawah (*underline*) yang mengikuti opsi `matchbrace` dan `matchbraceleft`, Anda bisa menambahkan keterangan kecil pada deskripsi opsi `matchbrace` di file `runtime/help/options.md` agar pengguna tahu opsi tersebut juga berlaku untuk `if` / `elif` / `else` / `fi`.

---

### 4. Kompilasi Ulang

Jalankan perintah *build* dari direktori utama repositori:

```bash
go build -o micro ./cmd/micro
```

Setelah dijalankan, coba tekan `Alt-j` saat kursor berada di `if` atau `fi`, dan cek `> help keybindings` untuk memastikan tampilan dokumentasinya sudah menyatu dengan rapi.

Apakah Anda ingin melihat daftar file definisi `bufdefaults` (seperti `defaults_posix.go` / `defaults_windows.go`) atau ingin mengecek bagian `options.md` juga agar dokumentasinya 100% tuntas?

---

Ternyata di dalam `bufdefaults` milik Anda, tombol `"Alt-j": "JumpToMatchingBrace"` sudah terpasang secara bawaan di bawah `"Alt-."`!

Agar semua dokumentasi bawaan di Micro benar-benar seragam dengan implementasi kode Anda (termasuk perintah `> help defaultkeys` dan `> help keybindings`), berikut adalah 2 file bantuan lain yang perlu Anda perbarui:

---

### 1. Perbarui `runtime/help/defaultkeys.md`

Karena `"Alt-j"` sudah aktif di `bufdefaults`, pengguna akan mengharapkan pintasan ini muncul saat mereka mengetik `> help defaultkeys`.

1. Buka file `runtime/help/defaultkeys.md`.
2. Tambahkan baris penjelasan berikut di bagian navigasi atau bagian bawah daftar tombol bawaan:

````markdown
   * `Alt-j`: Jump to matching brace (`()`, `{}`, `[]`) or shell block keyword (`if`, `elif`, `else`, `fi`).

````

---

### 2. Perbarui `runtime/help/keybindings.md`

Pastikan kedua bagian di `runtime/help/keybindings.md` mencerminkan tombol dan perilaku barunya:

1. Pada blok JSON `# Default keybinding configuration.`, tambahkan `"Alt-j"` tepat di bawah `"Alt-."` agar persis sama dengan `bufdefaults`:

```jsonc
    "Alt-,":          "PreviousTab|LastTab",
    "Alt-.":          "NextTab|FirstTab",
    "Alt-j":          "JumpToMatchingBrace",

```

2. Di bawah `Full list of possible actions`, tambahkan penjelasan perilaku barunya:

````markdown
The `JumpToMatchingBrace` action jumps between matching brace characters (`()`,
`{}`, `[]`) as well as shell conditional block keywords (`if`, `elif`, `else`,
`fi`).

````

---

### 3. Perbarui `runtime/help/options.md`

Buka file `runtime/help/options.md`, cari bagian opsi `matchbrace` dan `matchbraceleft`, lalu perbarui deskripsinya agar mencantumkan dukungan kata kunci `if` / `elif` / `else` / `fi`:

````markdown
* `matchbrace`: highlight matching braces (`()`, `{}`, `[]`) and shell block
  keywords (`if`, `elif`, `else`, `fi`) when the cursor is on one.

````

---

### 4. Kompilasi dan Verifikasi

Jalankan *build* dari direktori akar repositori Anda:

```bash
go build -o micro ./cmd/micro
```

*(Catatan: Jika Anda juga mengompilasi untuk macOS, jangan lupa menyalin baris `"Alt-j": "JumpToMatchingBrace",` ke file `defaults_darwin.go` agar lintas platform).*

Apakah Anda ingin saya bantu mengecek *unit test* (`buffer_test.go`) di Micro agar `go test ./...` tetap lolos dan mencakup pengujian fitur `if` / `else` / `fi` ini?







---

<br>

---

<br>

---

Membuatnya menjadi **fungsi mandiri yang sepenuhnya terpisah** (beserta opsi konfigurasinya sendiri) sangat bagus agar tidak mencampuri logika bawaan `FindMatchingBrace` maupun `JumpToMatchingBrace`.

Berikut adalah implementasi mandiri yang bersih dengan penamaan baru yang seragam dengan konvensi Micro:

* **Buffer:** `FindMatchingBlock`
* **Action:** `JumpToMatchingBlock`
* **Option:** `matchblock` (`default: true`)
* **Default Keybinding:** `Alt-j`

### 1. `internal/config/settings.go` (Daftarkan Opsi Baru)

Agar Micro mengenali opsi `matchblock` di `settings.json` dan perintah `> set matchblock true/false` tanpa *panic*, daftarkan nilai *default*-nya di fungsi `DefaultCommonSettings()` pada file `internal/config/settings.go`:

```go
"matchblock": true,

```

### 2. `internal/buffer/buffer.go` (Fungsi Pencari Blok Mandiri)

Tambahkan kode ini di bawah `FindMatchingBrace` (tanpa mengubah `FindMatchingBrace` sama sekali):

```go
type blockToken struct {
	word string
	col  int
}

func tokenizeBlockLine(line []rune) []blockToken {
	var tokens []blockToken
	n := len(line)
	i := 0
	for i < n {
		if util.IsWordChar(line[i]) {
			start := i
			for i < n && util.IsWordChar(line[i]) {
				i++
			}
			tokens = append(tokens, blockToken{
				word: string(line[start:i]),
				col:  start,
			})
		} else {
			i++
		}
	}
	return tokens
}

// FindMatchingBlock mencari pasangan kata kunci blok shell (if, elif, else, fi)
// secara mandiri dan mengembalikan:
// (lokasi kata di kursor, panjang kata di kursor, lokasi kata pasangan, panjang kata pasangan, ditemukan)
func (b *Buffer) FindMatchingBlock(start Loc) (Loc, int, Loc, int, bool) {
	curLine := []rune(string(b.LineBytes(start.Y)))
	if len(curLine) == 0 {
		return start, 0, start, 0, false
	}

	posX := start.X
	if posX >= len(curLine) || !util.IsWordChar(curLine[posX]) {
		if b.Settings["matchbraceleft"].(bool) && posX-1 >= 0 && posX-1 < len(curLine) && util.IsWordChar(curLine[posX-1]) {
			posX--
		} else {
			return start, 0, start, 0, false
		}
	}

	wStart := posX
	for wStart > 0 && util.IsWordChar(curLine[wStart-1]) {
		wStart--
	}
	wEnd := posX
	for wEnd < len(curLine) && util.IsWordChar(curLine[wEnd]) {
		wEnd++
	}

	word := string(curLine[wStart:wEnd])
	curLoc := Loc{wStart, start.Y}
	curLen := len(word)

	switch word {
	case "if", "elif", "else":
		depth := 0
		for y := start.Y; y < b.LinesNum(); y++ {
			tokens := tokenizeBlockLine([]rune(string(b.LineBytes(y))))
			for _, tok := range tokens {
				if y == start.Y && tok.col <= wStart {
					continue
				}
				if tok.word == "if" {
					depth++
				} else if depth == 0 && (tok.word == "elif" || tok.word == "else") && word != "else" {
					return curLoc, curLen, Loc{tok.col, y}, len(tok.word), true
				} else if tok.word == "fi" {
					if depth == 0 {
						return curLoc, curLen, Loc{tok.col, y}, len(tok.word), true
					}
					depth--
				}
			}
		}

	case "fi":
		depth := 0
		for y := start.Y; y >= 0; y-- {
			tokens := tokenizeBlockLine([]rune(string(b.LineBytes(y))))
			for i := len(tokens) - 1; i >= 0; i-- {
				tok := tokens[i]
				if y == start.Y && tok.col >= wStart {
					continue
				}
				if tok.word == "fi" {
					depth++
				} else if tok.word == "if" {
					if depth == 0 {
						return curLoc, curLen, Loc{tok.col, y}, len(tok.word), true
					}
					depth--
				}
			}
		}
	}

	return start, 0, start, 0, false
}

```

- before from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/internal/buffer/buffer.go` upto 
```bash
type wordToken struct {
	word string
	col  int
}

func tokenizeLineWords(line []rune) []wordToken {
	var tokens []wordToken
	n := len(line)
	i := 0
	for i < n {
		if util.IsWordChar(line[i]) {
			start := i
			for i < n && util.IsWordChar(line[i]) {
				i++
			}
			tokens = append(tokens, wordToken{
				word: string(line[start:i]),
				col:  start,
			})
		} else {
			i++
		}
	}
	return tokens
}

// FindMatchingKeyword mencari pasangan kata kunci blok shell (if, elif, else, fi)
// dan mengembalikan lokasi kolom awal kata tersebut beserta status ditemukan.
// (lokasi kata di kursor, panjang kata di kursor, lokasi kata pasangan, panjang kata pasangan, ditemukan)
func (b *Buffer) FindMatchingKeyword(start Loc) (Loc, int, Loc, int, bool) {
	curLine := []rune(string(b.LineBytes(start.Y)))
	if len(curLine) == 0 {
		return start, 0, start, 0, false
	}

	// Cek posisi kursor pada kata (atau 1 karakter di kiri kursor jika matchbraceleft aktif)
	posX := start.X
	if posX >= len(curLine) || !util.IsWordChar(curLine[posX]) {
		if b.Settings["matchbraceleft"].(bool) && posX-1 >= 0 && posX-1 < len(curLine) && util.IsWordChar(curLine[posX-1]) {
			posX--
		} else {
			return start, 0, start, 0, false
		}
	}

	// Cari batas awal dan akhir kata di bawah kursor
	wStart := posX
	for wStart > 0 && util.IsWordChar(curLine[wStart-1]) {
		wStart--
	}
	wEnd := posX
	for wEnd < len(curLine) && util.IsWordChar(curLine[wEnd]) {
		wEnd++
	}

	word := string(curLine[wStart:wEnd])
	curLoc := Loc{wStart, start.Y}
	curLen := len(word)

	switch word {
	case "if", "elif", "else":
		// Lompat maju ke elif / else berikutnya (jika dari if/elif) atau ke fi penutup
		depth := 0
		for y := start.Y; y < b.LinesNum(); y++ {
			tokens := tokenizeLineWords([]rune(string(b.LineBytes(y))))
			for _, tok := range tokens {
				if y == start.Y && tok.col <= wStart {
					continue
				}
				if tok.word == "if" {
					depth++
				} else if depth == 0 && (tok.word == "elif" || tok.word == "else") && word != "else" {
					return curLoc, curLen, Loc{tok.col, y}, len(tok.word), true
				} else if tok.word == "fi" {
					if depth == 0 {
						return curLoc, curLen, Loc{tok.col, y}, len(tok.word), true
					}
					depth--
				}
			}
		}

	case "fi":
		// Lompat mundur kembali ke kata kunci 'if' pembuka
		depth := 0
		for y := start.Y; y >= 0; y-- {
			tokens := tokenizeLineWords([]rune(string(b.LineBytes(y))))
			for i := len(tokens) - 1; i >= 0; i-- {
				tok := tokens[i]
				if y == start.Y && tok.col >= wStart {
					continue
				}
				if tok.word == "fi" {
					depth++
				} else if tok.word == "if" {
					if depth == 0 {
						return curLoc, curLen, Loc{tok.col, y}, len(tok.word), true
					}
					depth--
				}
			}
		}
	}

	return start, 0, start, 0, false
}


```

- after from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/internal/buffer/buffer.go` upto 
```bash
type blockToken struct {
	word string
	col  int
}

func tokenizeBlockLine(line []rune) []blockToken {
	var tokens []blockToken
	n := len(line)
	i := 0
	for i < n {
		if util.IsWordChar(line[i]) {
			start := i
			for i < n && util.IsWordChar(line[i]) {
				i++
			}
			tokens = append(tokens, blockToken{
				word: string(line[start:i]),
				col:  start,
			})
		} else {
			i++
		}
	}
	return tokens
}

// FindMatchingKeyword mencari pasangan kata kunci blok shell (if, elif, else, fi)
// dan mengembalikan lokasi kolom awal kata tersebut beserta status ditemukan.
// (lokasi kata di kursor, panjang kata di kursor, lokasi kata pasangan, panjang kata pasangan, ditemukan)
func (b *Buffer) FindMatchingBlock(start Loc) (Loc, int, Loc, int, bool) {
	curLine := []rune(string(b.LineBytes(start.Y)))
	if len(curLine) == 0 {
		return start, 0, start, 0, false
	}

	// Cek posisi kursor pada kata (atau 1 karakter di kiri kursor jika matchbraceleft aktif)
	posX := start.X
	if posX >= len(curLine) || !util.IsWordChar(curLine[posX]) {
		if b.Settings["matchbraceleft"].(bool) && posX-1 >= 0 && posX-1 < len(curLine) && util.IsWordChar(curLine[posX-1]) {
			posX--
		} else {
			return start, 0, start, 0, false
		}
	}

	// Cari batas awal dan akhir kata di bawah kursor
	wStart := posX
	for wStart > 0 && util.IsWordChar(curLine[wStart-1]) {
		wStart--
	}
	wEnd := posX
	for wEnd < len(curLine) && util.IsWordChar(curLine[wEnd]) {
		wEnd++
	}

	word := string(curLine[wStart:wEnd])
	curLoc := Loc{wStart, start.Y}
	curLen := len(word)

	switch word {
	case "if", "elif", "else":
		// Lompat maju ke elif / else berikutnya (jika dari if/elif) atau ke fi penutup
		depth := 0
		for y := start.Y; y < b.LinesNum(); y++ {
			tokens := tokenizeBlockLine([]rune(string(b.LineBytes(y))))
			for _, tok := range tokens {
				if y == start.Y && tok.col <= wStart {
					continue
				}
				if tok.word == "if" {
					depth++
				} else if depth == 0 && (tok.word == "elif" || tok.word == "else") && word != "else" {
					return curLoc, curLen, Loc{tok.col, y}, len(tok.word), true
				} else if tok.word == "fi" {
					if depth == 0 {
						return curLoc, curLen, Loc{tok.col, y}, len(tok.word), true
					}
					depth--
				}
			}
		}

	case "fi":
		// Lompat mundur kembali ke kata kunci 'if' pembuka
		depth := 0
		for y := start.Y; y >= 0; y-- {
			tokens := tokenizeBlockLine([]rune(string(b.LineBytes(y))))
			for i := len(tokens) - 1; i >= 0; i-- {
				tok := tokens[i]
				if y == start.Y && tok.col >= wStart {
					continue
				}
				if tok.word == "fi" {
					depth++
				} else if tok.word == "if" {
					if depth == 0 {
						return curLoc, curLen, Loc{tok.col, y}, len(tok.word), true
					}
					depth--
				}
			}
		}
	}

	return start, 0, start, 0, false
}


```

---

### 3. `internal/action/actions.go` & `defaults_posix.go`

Tambahkan aksi mandiri `JumpToMatchingBlock` di `internal/action/actions.go` (tepat di bawah `JumpToMatchingBrace`):

```go
// JumpToMatchingBlock moves the cursor to the matching block keyword
// (if, elif, else, fi) if the cursor is currently on one
func (h *BufPane) JumpToMatchingBlock() bool {
	_, _, matchingBlock, _, kwFound := h.Buf.FindMatchingBlock(h.Cursor.Loc)
	if kwFound {
		h.Cursor.GotoLoc(matchingBlock)
		h.Relocate()
		return true
	}
	return false
}

```

- before from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/internal/action/actions.go` upto 
```bash
// currently on a brace, or matching keyword block (if/elif/else/fi)
func (h *BufPane) JumpToMatchingBrace() bool {
	matchingBrace, left, found := h.Buf.FindMatchingBrace(h.Cursor.Loc)
	if found {
		if h.Buf.Settings["matchbraceleft"].(bool) {
			if left {
				h.Cursor.GotoLoc(matchingBrace)
			} else {
				h.Cursor.GotoLoc(matchingBrace.Move(1, h.Buf))
			}
		} else {
			h.Cursor.GotoLoc(matchingBrace)
		}
		h.Relocate()
		return true
	}

	_, _, matchingKeyword, _, kwFound := h.Buf.FindMatchingKeyword(h.Cursor.Loc)
	if kwFound {
		h.Cursor.GotoLoc(matchingKeyword)
		h.Relocate()
		return true
	}

	return false
}


```

- after from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/internal/action/actions.go` upto 
```bash
// currently on a brace, or matching keyword block (if/elif/else/fi)
func (h *BufPane) JumpToMatchingBlock() bool {
	matchingBrace, left, found := h.Buf.FindMatchingBrace(h.Cursor.Loc)
	if found {
		if h.Buf.Settings["matchbraceleft"].(bool) {
			if left {
				h.Cursor.GotoLoc(matchingBrace)
			} else {
				h.Cursor.GotoLoc(matchingBrace.Move(1, h.Buf))
			}
		} else {
			h.Cursor.GotoLoc(matchingBrace)
		}
		h.Relocate()
		return true
	}

	_, _, matchingBlock, _, kwFound := h.Buf.FindMatchingBlock(h.Cursor.Loc)
	if kwFound {
		h.Cursor.GotoLoc(matchingBlock)
		h.Relocate()
		return true
	}

	return false
}


```

Lalu pada `internal/action/defaults_posix.go` (dan `defaults_darwin.go`), ubah `"Alt-j"` agar memanggil aksi baru Anda:

```go
    "Alt-j":        "JumpToMatchingBlock",
```

*(Atau jika ingin 1 tombol `Alt-j` bisa keduanya sekaligus, Anda bisa menggabungkannya dengan operator rantai bawaan Micro: `"Alt-j": "JumpToMatchingBrace|JumpToMatchingBlock"`).*

---

### 4. `internal/display/bufwindow.go` (Garis Bawah Mandiri)

Di dalam `displayBuffer()` (tepat di bawah blok `if b.Settings["matchbrace"].(bool) { ... }` sekitar baris 380), tambahkan blok mandiri untuk `matchblock` yang menyuntikkan koordinat huruf ke slice `matchingBraces`:

```go
	if b.Settings["matchblock"].(bool) {
		for _, c := range b.GetCursors() {
			if c.HasSelection() {
				continue
			}

			curKw, curKwLen, matchKw, matchKwLen, kwFound := b.FindMatchingBlock(c.Loc)
			if kwFound {
				for i := 0; i < matchKwLen; i++ {
					matchingBraces = append(matchingBraces, buffer.Loc{X: matchKw.X + i, Y: matchKw.Y})
				}
				if b.Settings["matchbracestyle"].(string) != "highlight" {
					for i := 0; i < curKwLen; i++ {
						matchingBraces = append(matchingBraces, buffer.Loc{X: curKw.X + i, Y: curKw.Y})
					}
				}
			}
		}
	}

```

- after from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/internal/display/bufwindow.go` upto 
```bash
	if b.Settings["matchblock"].(bool) {
		for _, c := range b.GetCursors() {
			if c.HasSelection() {
				continue
			}

			mb, left, found := b.FindMatchingBrace(c.Loc)
			if found {
				matchingBraces = append(matchingBraces, mb)
				if !left {
					if b.Settings["matchbracestyle"].(string) != "highlight" {
						matchingBraces = append(matchingBraces, c.Loc)
					}
				} else {
					matchingBraces = append(matchingBraces, c.Loc.Move(-1, b))
				}
			} else {
				curKw, curKwLen, matchKw, matchKwLen, kwFound := b.FindMatchingBlock(c.Loc)
				if kwFound {
					for i := 0; i < matchKwLen; i++ {
						matchingBraces = append(matchingBraces, buffer.Loc{X: matchKw.X + i, Y: matchKw.Y})
					}
					if b.Settings["matchbracestyle"].(string) != "highlight" {
						for i := 0; i < curKwLen; i++ {
							matchingBraces = append(matchingBraces, buffer.Loc{X: curKw.X + i, Y: curKw.Y})
						}
					}
				}
			}
		}
	}


```

---

### 5. Dokumentasi Help (`runtime/help/`)

1. `runtime/help/options.md` (tambahkan tepat di bawah opsi `matchbracestyle` sekitar baris 240, dan masukkan juga `"matchblock": true,` pada contoh blok JSON `Settings.json file`):

````markdown
* `matchblock`: show matching block keywords (`if`, `elif`, `else`, `fi`)
   when the cursor is on a block keyword or (if `matchbraceleft` is enabled)
   next to it.

    default value: `true`

````

2. `runtime/help/keybindings.md`:

* Tambahkan `JumpToMatchingBlock` di daftar `Full list of possible actions` tepat di bawah `JumpToMatchingBrace`.

- after from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/runtime/help/keybindings.md` upto 
```bash
JumpToMatchingBrace
JumpToMatchingBlock
JumpLine

```

* Tambahkan `"Alt-j": "JumpToMatchingBlock",` pada bagian `# Default keybinding configuration.`.

- before from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/runtime/help/keybindings.md` upto 
```bash
    "Alt-.":          "NextTab|FirstTab",
    "Home":           "StartOfText",

```
- after from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/runtime/help/keybindings.md` upto 
```bash
    "Alt-.":          "NextTab|FirstTab",
    "Alt-j":          "JumpToMatchingBlock",
    "Home":           "StartOfText",

```

Apakah Anda ingin mengecek isi file `internal/config/settings.go` untuk memastikan baris pendaftaran opsi `matchblock` ditempatkan di map yang tepat?

---

Penempatan `"matchblock": true` di dalam map `defaultCommonSettings` pada file `internal/config/settings.go` yang Anda kirimkan sudah 100% tepat dan valid.
- before from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/internal/config/settings.go` upto 
```golang
	"keepautoindent":  false,
	"matchbrace":      true,

```

- after from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/internal/config/settings.go` upto 
```bash
	"keepautoindent":  false,
	"matchblock":      true,
	"matchbrace":      true,

```

- after from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/internal/action/defaults_other.go` upto 
```bash
	"Alt-g":          "ToggleKeyMenu",
	"Alt-l":          "JumpToMatchingBrace|JumpToMatchingBlock",
	"Ctrl-r":         "ToggleRuler",

```

Dengan meletakkannya di `defaultCommonSettings`, Micro otomatis mendukung:

* Pengaturan global maupun per-buffer (`> set matchblock false` atau `> setlocal matchblock false`).
* Validasi tipe boolean bawaan melalui fungsi `GetNativeValue` dan `verifySetting`.
* Penyimpanan otomatis ke `~/.config/micro/settings.json` jika nilainya diubah dari `true`.

### Daftar Periksa Akhir Sebelum Kompilasi

Pastikan seluruh komponen berikut sudah tersimpan di repositori lokal Anda sebelum menjalankan *build*:

| File | Perubahan yang Diterapkan |
| :--- | :--- |
| `internal/config/settings.go` | `"matchblock": true`, terdaftar di `defaultCommonSettings` |
| `internal/buffer/buffer.go` | Fungsi mandiri `FindMatchingBlock` + `tokenizeBlockLine` ditambahkan |
| `internal/action/actions.go` | Aksi mandiri `JumpToMatchingBlock` ditambahkan |
| `internal/action/defaults_*.go` | Shortcut `"Alt-j"` diarahkan ke `"JumpToMatchingBlock"` |
| `internal/display/bufwindow.go` | Blok pengecekan `b.Settings["matchblock"].(bool)` ditambahkan di `displayBuffer()` |
| `runtime/help/options.md` | Dokumentasi opsi `matchblock` ditambahkan |
| `runtime/help/keybindings.md` | Aksi `JumpToMatchingBlock` dan shortcut `"Alt-j"` didokumentasikan |

### Langkah Kompilasi

Jalankan perintah berikut dari direktori utama repositori Micro:

```bash
go build -o micro ./cmd/micro
```

Apakah proses `go build` sudah berjalan lancar tanpa *error*, atau ada kendala saat menguji fitur lompat `if` - `elif` - `else` - `fi` di editor?

---

qs:
Error in bindings: action JumpToMatchingBlock does not exist

---

aa: 
Pesan error `"Error in bindings: action JumpToMatchingBlock does not exist"` muncul karena aksi baru tersebut belum didaftarkan ke dalam tabel pemetaan nama aksi (`BufMap`) di `internal/action/bufpane.go`.

Di dalam arsitektur Micro, sistem *keybinding* tidak otomatis mencari metode Go menggunakan refleksi—setiap nama aksi string di `bindings.json` atau `defaults.go` harus dipetakan secara eksplisit di dalam `BufMap`.

---

### Cara Memperbaikinya

1. Buka file `internal/action/bufpane.go`.
2. Cari deklarasi `var BufMap = map[string]BufKeyAction{` (biasanya berada di bagian atas file, tepat di bawah `import`).
3. Tambahkan entri `"JumpToMatchingBlock"` tepat di bawah `"JumpToMatchingBrace"`:

```go
var BufMap = map[string]BufKeyAction{
	// ... daftar aksi lainnya ...
	"JumpToMatchingBrace":   (*BufPane).JumpToMatchingBrace,
	"JumpToMatchingBlock":   (*BufPane).JumpToMatchingBlock,
	"JumpLine":              (*BufPane).JumpLine,
	// ...
}

```

---

### Kompilasi Ulang

Setelah menyimpan `internal/action/bufpane.go`, jalankan kembali perintah *build*:

```bash
go build -o micro ./cmd/micro
```

Sekarang biner `micro` akan mengenali `JumpToMatchingBlock` tanpa pesan error saat startup.

Apakah setelah mendaftarkan di `BufMap` dan melakukan *build* ulang, error sudah hilang dan tombol `Alt-j` berfungsi normal?

---

aa: 
Dari file `internal/action/bufpane.go` asli yang Anda kirimkan, nama map-nya di versi Micro ini adalah `BufKeyActions` (dan `MultiActions` untuk mendukung *multi-cursor*), bukan `BufMap`.

Tambahkan `"JumpToMatchingBlock"` pada dua map di bagian bawah file `internal/action/bufpane.go` tersebut:

### 1. Pada `BufKeyActions` (sekitar baris 589)

```go
    "JumpToMatchingBrace": (*BufPane).JumpToMatchingBrace,
    "JumpToMatchingBlock": (*BufPane).JumpToMatchingBlock,
    "JumpLine":            (*BufPane).JumpLine,
```

- before from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/internal/action/bufpane.go` upto 
```bash
	"JumpToMatchingBrace":       (*BufPane).JumpToMatchingBrace,
	"JumpLine":                  (*BufPane).JumpLine,

```

- after from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/internal/action/bufpane.go` upto 
```bash
	"JumpToMatchingBrace":       (*BufPane).JumpToMatchingBrace,
	"JumpToMatchingBlock":       (*BufPane).JumpToMatchingBlock,
	"JumpLine":                  (*BufPane).JumpLine,

```


### 2. Pada `MultiActions` (sekitar baris 656)

Agar lompatan `if` – `elif` – `else` – `fi` juga bekerja serempak saat Anda menggunakan lebih dari satu kursor (*multi-cursor*):

```go
    "JumpToMatchingBrace": true,
    "JumpToMatchingBlock": true,
}
```

- before from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/internal/action/bufpane.go` upto 
```bash
	"JumpToMatchingBrace":       true,
}

```

- after from `https://github.com/micro-editor/micro/raw/8ceb2874bc76c906977a4ad418cad8a061c018dd/internal/action/bufpane.go` upto 
```bash
	"JumpToMatchingBrace":       true,
	"JumpToMatchingBlock":       true,
}

```

### Kompilasi Ulang

Simpan perubahan pada `internal/action/bufpane.go` dan jalankan kembali perintah *build*:

```bash
go build -o micro ./cmd/micro
```

Apakah setelah ditambahkan ke `BufKeyActions` dan `MultiActions`, proses kompilasi berhasil dan tombol `Alt-j` sudah berjalan sesuai harapan?
















<br>
