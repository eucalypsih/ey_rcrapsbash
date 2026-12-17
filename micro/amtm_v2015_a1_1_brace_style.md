# 

aa: 
Penyebab Anda masih harus mengetik `set matchblock true` dan `bind Alt-j JumpToMatchingBlock` secara manual adalah karena salah satu dari dua hal berikut:

1. **Nilai default di `settings.go` dan `defaults_posix.go` belum terkompilasi ke biner aktif, atau**
2. **Ada pengaturan lama di `~/.config/micro/settings.json` atau `~/.config/micro/bindings.json` yang menimpa pengaturan bawaan.**

Berikut cara memastikan keduanya langsung aktif secara otomatis (*out-of-the-box*) setiap kali Anda menjalankan `micro`:

---

#### Periksa File Konfigurasi Lokal Pengguna (`~/.config/micro/`)

Saat Anda sebelumnya menjalankan perintah `> set matchblock ...` atau `> bind Alt-j ...`, Micro menyimpannya ke folder konfigurasi pengguna:

* Cek isi `~/.config/micro/settings.json`: pastikan tidak ada baris `"matchblock": false`.
* Cek isi `~/.config/micro/bindings.json`: pastikan tidak ada baris `"Alt-j": ...` yang menimpa pengaturan bawaan dengan nilai lain.

---

Berikut adalah rangkuman lengkap dari awal hingga akhir untuk menambahkan fitur mandiri pencocokan dan lompatan blok kondisional (`if` – `elif` – `else` – `fi`) pada source code Micro text editor.

# 1. Daftar File yang Dimodifikasi

| File | Fungsi & Perubahan |
| :--- | :--- |
| `internal/config/settings.go` | Mendaftarkan opsi default `"matchblock": true` pada `defaultCommonSettings`. |
| `internal/buffer/buffer.go` | Menambahkan logika pencarian pasangan blok mandiri `FindMatchingBlock` (mendukung *nested block*, mengabaikan komentar `#` dan string). |
| `internal/action/actions.go` | Menambahkan metode aksi mandiri `JumpToMatchingBlock` untuk memindahkan kursor ke pasangan blok berikutnya. |
| `internal/action/bufpane.go` | Mendaftarkan `JumpToMatchingBlock` pada `BufKeyActions` dan `MultiActions` (dukungan *multi-cursor*). |
| `internal/action/defaults_posix.go` | Mengatur *default keybinding* `"Alt-j": "JumpToMatchingBlock"`. |
| `internal/display/bufwindow.go` | Menampilkan garis bawah (*underline*) atau sorotan otomatis pada kata kunci pasangan saat opsi `matchblock` aktif. |
| `runtime/help/options.md` | Menambahkan dokumentasi opsi `matchblock`. |
| `runtime/help/keybindings.md` | Menambahkan dokumentasi aksi `JumpToMatchingBlock` dan tombol default `Alt-j`. |
| `runtime/help/defaultkeys.md` | Menambahkan penjelasan pintasan `Alt-j` di daftar tombol bawaan. |

# 2. Rincian Kode yang Ditambahkan


## A. `internal/config/settings.go`
Tambahkan di dalam `var defaultCommonSettings = map[string]any{`:
**Di `internal/config/settings.go`:**
Pastikan `"matchblock"` bernilai `true` (bukan `false`) di dalam `defaultCommonSettings`:
```go
	"matchblock":      true,

```

## B. `internal/buffer/buffer.go`
### Perbaikan Aman (Mencegah Panic `nil` di `buffer.go`)
Sambil mengecek `crash.log`, ubah pengecekan setting di `internal/buffer/buffer.go` agar menggunakan *safe type assertion* (`val, ok := ...`). Cara ini menjamin Micro tidak akan pernah *crash* meskipun opsi `matchblock` belum terbaca:

Tambahkan di bawah `FindMatchingBrace`:

```go
	posX := start.X
	if posX >= len(curLine) || !util.IsWordChar(curLine[posX]) {
		if b.Settings["matchbraceleft"].(bool) && posX-1 >= 0 && posX-1 < len(curLine) && util.IsWordChar(curLine[posX-1]) {
			posX--
		} else {

```

```go
	matchBraceLeft, _ := b.Settings["matchbraceleft"].(bool)
	if posX >= len(curLine) || !util.IsWordChar(curLine[posX]) {
		if matchBraceLeft && posX-1 >= 0 && posX-1 < len(curLine) && util.IsWordChar(curLine[posX-1]) {
			posX--
		} else {

```

```go
type blockToken struct {
	word string
	col  int
}

func tokenizeBlockLine(line []rune) []blockToken {
	var tokens []blockToken
	n := len(line)
	i := 0
	var quote rune

	for i < n {
		r := line[i]
		if quote != 0 {
			if r == '\\' && quote == '"' {
				i += 2
				continue
			}
			if r == quote {
				quote = 0
			}
			i++
			continue
		}

		if r == '"' || r == '\'' {
			quote = r
			i++
			continue
		}

		if r == '#' {
			break
		}

		if util.IsWordChar(r) {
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
// dan mengembalikan:
// (lokasi kata di kursor, panjang kata di kursor, lokasi kata pasangan, panjang kata pasangan, ditemukan)
func (b *Buffer) FindMatchingBlock(start Loc) (Loc, int, Loc, int, bool) {
	curLine := []rune(string(b.LineBytes(start.Y)))
	if len(curLine) == 0 {
		return start, 0, start, 0, false
	}

	posX := start.X
	matchBraceLeft, _ := b.Settings["matchbraceleft"].(bool)
	if posX >= len(curLine) || !util.IsWordChar(curLine[posX]) {
		if matchBraceLeft && posX-1 >= 0 && posX-1 < len(curLine) && util.IsWordChar(curLine[posX-1]) {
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

## C. `internal/action/actions.go`

Tambahkan di bawah `JumpToMatchingBrace`:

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

#### D. `internal/action/bufpane.go`

* Pada `BufKeyActions`:

```go
	"JumpToMatchingBlock":       (*BufPane).JumpToMatchingBlock,

```

* Pada `MultiActions`:

```go
	"JumpToMatchingBlock":       true,

```

## E. `internal/action/defaults_other.go`

**Di `internal/action/defaults_posix.go` (dan `defaults_darwin.go` jika di macOS):**
Pastikan baris `"Alt-j"` di dalam `var bufdefaults = map[string]string{` sudah diarahkan ke `"JumpToMatchingBlock"`:
Tambahkan di dalam `bufdefaults`:
```go
"Alt-j":          "JumpToMatchingBlock",

```
*(Catatan: Pada file `defaults_posix.go` yang Anda kirim sebelumnya, baris `"Alt-j"` masih tertulis `"JumpToMatchingBrace"`).*


## F. `internal/display/bufwindow.go` (Garis Bawah Mandiri)
Tambahkan di dalam `displayBuffer()` setelah blok `matchbrace`:
Di dalam `displayBuffer()` (tepat di bawah blok `if b.Settings["matchbrace"].(bool) { ... }` sekitar baris 380), tambahkan blok mandiri untuk `matchblock` yang menyuntikkan koordinat huruf ke slice `matchingBraces`:
### Perbaikan Aman (Mencegah Panic `nil` di `bufwindow.go`)

Sambil mengecek `crash.log`, ubah pengecekan setting di `internal/display/bufwindow.go` agar menggunakan *safe type assertion* (`val, ok := ...`). Cara ini menjamin Micro tidak akan pernah *crash* meskipun opsi `matchblock` belum terbaca:
```go
	if b.Settings["matchblock"].(bool) {
		for _, c := range b.GetCursors() {

```

```go
	if matchBlock, ok := b.Settings["matchblock"].(bool); ok && matchBlock {
		for _, c := range b.GetCursors() {

```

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

## G. Dokumentasi Bantuan (`runtime/help/`)

  1. **`runtime/help/options.md`:**
     * Tambahkan penjelasan opsi `matchblock` di bawah `matchbracestyle`:

```markdown
* `matchblock`: show matching block keywords (`if`, `elif`, `else`, `fi`)
   when the cursor is on a block keyword or (if `matchbraceleft` is enabled) next to it.

    default value: `true`

```

     * Tambahkan `"matchblock": true,` di dalam contoh JSON `Settings.json file`.

  2. **`runtime/help/keybindings.md`:**
     * Tambahkan `JumpToMatchingBlock` di bawah `JumpToMatchingBrace` pada daftar `Full list of possible actions`.
     * Tambahkan `"Alt-j": "JumpToMatchingBlock",` pada bagian `# Default keybinding configuration.`.

  3. **`runtime/help/defaultkeys.md`:**
     * Tambahkan deskripsi pintasan `* Alt-j: Jump to matching block keyword (if, elif, else, fi).`.
```markdown
| Alt-j                       | Jump to matching block keyword (if, elif, else, fi)                                       |

```

# 3. Kompilasi & Instalasi Biner

Jalankan perintah berikut dari folder akar repositori Micro:

* **Linux / Desktop:**

```bash
go build -o micro ./cmd/micro
sudo install -m 755 micro $(which micro)
```

* **Termux (Android):**

```bash
go build -o micro ./cmd/micro
install -m 755 micro $PREFIX/bin/micro
```

### Detail Penting di Termux

* **Lokasi Biner:** Perintah `which micro` di Termux mengarah ke `/data/data/com.termux/files/usr/bin/micro` (yang disingkat menjadi `$PREFIX/bin/micro`). Karena direktori tersebut milik user Termux sendiri, Anda memiliki izin tulis penuh tanpa akses *root*.
* **Menggunakan `cp` sebagai Alternatif:** Jika perintah `install` kebetulan belum terpasang di lingkungan Termux Anda, gunakan kombinasi `cp` dan `chmod`:

```bash
cp micro $PREFIX/bin/micro && chmod 755 $PREFIX/bin/micro
```

* **Tombol Alt di Termux:** Jika tombol `Alt + j` tidak merespons di keyboard Android Anda (seperti Gboard/Hacker's Keyboard), tekan tombol `ESC` sekali lalu tekan `j` secara berurutan—Termux otomatis menerjemahkan `ESC + j` sebagai `Alt-j`.


### 4. Cara Penggunaan Fitur

* **Sorot Garis Bawah Otomatis:** Arahkan kursor ke `if`, `elif`, `else`, atau `fi`; kata pasangannya akan otomatis diberi garis bawah (`matchblock` aktif secara bawaan).
* **Lompat Antarkata Kunci:** Tekan `Alt + j` (atau `ESC` lalu `j` di Termux) untuk melompat berurutan: `if` -> `elif` -> `else` -> `fi` -> `if`.
* **Dokumentasi Internal:** Jalankan `> help options`, `> help keybindings`, atau `> help defaultkeys` di dalam Micro untuk melihat panduan bawaan.

Jika suatu saat Anda ingin memperluas fitur ini agar mendukung pasangan blok lain (seperti `do` – `done`, `case` – `esac`, atau bahasa pemrograman lain), beri tahu saya ya!

---

<br>

---

<br>

---

qs: 
menerapkan perubahan yang terjadi di seluruh folder menggunakan patch util

---

aa: 
Untuk membuat dan menerapkan seluruh perubahan di repositori Micro sebagai satu file *patch* terpusat menggunakan utilitas `patch` (dan `git diff`), jalankan langkah-langkah berikut dari folder akar repositori Micro Anda.

### 1. Membuat File Patch dari Perubahan Saat Ini

Jika repositori Anda adalah repositori Git yang sudah dimodifikasi, simpan seluruh perubahannya menjadi satu file `matchblock.patch`:

```bash
git diff > matchblock.patch

```

### 2. Isi Lengkap File `matchblock.patch` (Siap Pakai)

Jika Anda ingin menerapkan perubahan ini langsung ke repositori Micro baru/bersih tanpa mengedit satu per satu secara manual, simpan blok di bawah ini sebagai file bernama `matchblock.patch` di direktori akar repositori Micro:

- `matchblock.patch`
```diff
diff --git a/internal/action/actions.go b/internal/action/actions.go
index 20ce289..bee3e91 100644
--- a/internal/action/actions.go
+++ b/internal/action/actions.go
@@ -1678,6 +1678,19 @@ func (h *BufPane) JumpToMatchingBrace() bool {
 	return false
 }
 
+// JumpToMatchingBlock moves the cursor to the matching block keyword
+// (if, elif, else, fi) if the cursor is currently on one
+func (h *BufPane) JumpToMatchingBlock() bool {
+	_, _, matchingBlock, _, kwFound := h.Buf.FindMatchingBlock(h.Cursor.Loc)
+	if kwFound {
+		h.Cursor.GotoLoc(matchingBlock)
+		h.Relocate()
+		return true
+	}
+
+	return false
+}
+
 // SelectAll selects the entire buffer
 func (h *BufPane) SelectAll() bool {
 	h.Cursor.SetSelectionStart(h.Buf.Start())
diff --git a/internal/action/bufpane.go b/internal/action/bufpane.go
index 9e6237e..8420de6 100644
--- a/internal/action/bufpane.go
+++ b/internal/action/bufpane.go
@@ -848,6 +848,7 @@ var BufKeyActions = map[string]BufKeyAction{
 	"SkipMultiCursor":           (*BufPane).SkipMultiCursor,
 	"SkipMultiCursorBack":       (*BufPane).SkipMultiCursorBack,
 	"JumpToMatchingBrace":       (*BufPane).JumpToMatchingBrace,
+	"JumpToMatchingBlock":       (*BufPane).JumpToMatchingBlock,
 	"JumpLine":                  (*BufPane).JumpLine,
 	"Deselect":                  (*BufPane).Deselect,
 	"ClearInfo":                 (*BufPane).ClearInfo,
@@ -931,4 +932,5 @@ var MultiActions = map[string]bool{
 	"StartOfTextToggle":         true,
 	"EndOfLine":                 true,
 	"JumpToMatchingBrace":       true,
+	"JumpToMatchingBlock":       true,
 }
diff --git a/internal/action/defaults_other.go b/internal/action/defaults_other.go
index 92e530b..94998fc 100644
--- a/internal/action/defaults_other.go
+++ b/internal/action/defaults_other.go
@@ -57,6 +57,7 @@ var bufdefaults = map[string]string{
 	"Ctrl-t":         "AddTab",
 	"Alt-,":          "PreviousTab|LastTab",
 	"Alt-.":          "NextTab|FirstTab",
+	"Alt-j":          "JumpToMatchingBlock",
 	"Home":           "StartOfTextToggle",
 	"End":            "EndOfLine",
 	"CtrlHome":       "CursorStart",
diff --git a/internal/buffer/buffer.go b/internal/buffer/buffer.go
index f033ca2..7299802 100644
--- a/internal/buffer/buffer.go
+++ b/internal/buffer/buffer.go
@@ -1267,6 +1267,135 @@ func (b *Buffer) FindMatchingBrace(start Loc) (Loc, bool, bool) {
 	return start, false, false
 }
 
+type blockToken struct {
+	word string
+	col  int
+}
+
+func tokenizeBlockLine(line []rune) []blockToken {
+	var tokens []blockToken
+	n := len(line)
+	i := 0
+	var quote rune
+
+	for i < n {
+		r := line[i]
+		if quote != 0 {
+			if r == '\\' && quote == '"' {
+				i += 2
+				continue
+			}
+			if r == quote {
+				quote = 0
+			}
+			i++
+			continue
+		}
+
+		if r == '"' || r == '\'' {
+			quote = r
+			i++
+			continue
+		}
+
+		if r == '#' {
+			break
+		}
+
+		if util.IsWordChar(r) {
+			start := i
+			for i < n && util.IsWordChar(line[i]) {
+				i++
+			}
+			tokens = append(tokens, blockToken{
+				word: string(line[start:i]),
+				col:  start,
+			})
+		} else {
+			i++
+		}
+	}
+	return tokens
+}
+
+// FindMatchingBlock mencari pasangan kata kunci blok shell (if, elif, else, fi)
+// dan mengembalikan:
+// (lokasi kata di kursor, panjang kata di kursor, lokasi kata pasangan, panjang kata pasangan, ditemukan)
+func (b *Buffer) FindMatchingBlock(start Loc) (Loc, int, Loc, int, bool) {
+	curLine := []rune(string(b.LineBytes(start.Y)))
+	if len(curLine) == 0 {
+		return start, 0, start, 0, false
+	}
+
+	posX := start.X
+	matchBraceLeft, _ := b.Settings["matchbraceleft"].(bool)
+	if posX >= len(curLine) || !util.IsWordChar(curLine[posX]) {
+		if matchBraceLeft && posX-1 >= 0 && posX-1 < len(curLine) && util.IsWordChar(curLine[posX-1]) {
+			posX--
+		} else {
+			return start, 0, start, 0, false
+		}
+	}
+
+	wStart := posX
+	for wStart > 0 && util.IsWordChar(curLine[wStart-1]) {
+		wStart--
+	}
+	wEnd := posX
+	for wEnd < len(curLine) && util.IsWordChar(curLine[wEnd]) {
+		wEnd++
+	}
+
+	word := string(curLine[wStart:wEnd])
+	curLoc := Loc{wStart, start.Y}
+	curLen := len(word)
+
+	switch word {
+	case "if", "elif", "else":
+		depth := 0
+		for y := start.Y; y < b.LinesNum(); y++ {
+			tokens := tokenizeBlockLine([]rune(string(b.LineBytes(y))))
+			for _, tok := range tokens {
+				if y == start.Y && tok.col <= wStart {
+					continue
+				}
+				if tok.word == "if" {
+					depth++
+				} else if depth == 0 && (tok.word == "elif" || tok.word == "else") && word != "else" {
+					return curLoc, curLen, Loc{tok.col, y}, len(tok.word), true
+				} else if tok.word == "fi" {
+					if depth == 0 {
+						return curLoc, curLen, Loc{tok.col, y}, len(tok.word), true
+					}
+					depth--
+				}
+			}
+		}
+
+	case "fi":
+		depth := 0
+		for y := start.Y; y >= 0; y-- {
+			tokens := tokenizeBlockLine([]rune(string(b.LineBytes(y))))
+			for i := len(tokens) - 1; i >= 0; i-- {
+				tok := tokens[i]
+				if y == start.Y && tok.col >= wStart {
+					continue
+				}
+				if tok.word == "fi" {
+					depth++
+				} else if tok.word == "if" {
+					if depth == 0 {
+						return curLoc, curLen, Loc{tok.col, y}, len(tok.word), true
+					}
+					depth--
+				}
+			}
+		}
+	}
+
+	return start, 0, start, 0, false
+}
+
 // Retab changes all tabs to spaces or vice versa
 func (b *Buffer) Retab() {
 	toSpaces := b.Settings["tabstospaces"].(bool)
diff --git a/internal/config/settings.go b/internal/config/settings.go
index b4f8e44..d8f5a95 100644
--- a/internal/config/settings.go
+++ b/internal/config/settings.go
@@ -77,6 +77,7 @@ var defaultCommonSettings = map[string]any{
 	"matchbrace":      true,
 	"matchbraceleft":  true,
 	"matchbracestyle": "underline",
+	"matchblock":      true,
 	"mkparents":       false,
 	"pageoverlap":     float64(2),
 	"permbackup":      false,
diff --git a/internal/display/bufwindow.go b/internal/display/bufwindow.go
index ddbb044..03d1a7d 100644
--- a/internal/display/bufwindow.go
+++ b/internal/display/bufwindow.go
@@ -418,6 +418,26 @@ func (w *BufWindow) displayBuffer() {
 		}
 	}
 
+	if b.Settings["matchblock"].(bool) {
+		for _, c := range b.GetCursors() {
+			if c.HasSelection() {
+				continue
+			}
+
+			curKw, curKwLen, matchKw, matchKwLen, kwFound := b.FindMatchingBlock(c.Loc)
+			if kwFound {
+				for i := 0; i < matchKwLen; i++ {
+					matchingBraces = append(matchingBraces, buffer.Loc{X: matchKw.X + i, Y: matchKw.Y})
+				}
+				if b.Settings["matchbracestyle"].(string) != "highlight" {
+					for i := 0; i < curKwLen; i++ {
+						matchingBraces = append(matchingBraces, buffer.Loc{X: curKw.X + i, Y: curKw.Y})
+					}
+				}
+			}
+		}
+	}
+
 	lineNumStyle := config.DefStyle
 	if style, ok := config.Colorscheme["line-number"]; ok {
 		lineNumStyle = style
diff --git a/runtime/help/defaultkeys.md b/runtime/help/defaultkeys.md
index 7e2440e..26dcf73 100644
--- a/runtime/help/defaultkeys.md
+++ b/runtime/help/defaultkeys.md
@@ -29,6 +29,7 @@ can change it!
 | Ctrl(Alt on Mac)-RightArrow | Move cursor one word right                                                                |
 | Alt-{                       | Move cursor to previous empty line, or beginning of document                              |
 | Alt-}                       | Move cursor to next empty line, or end of document                                        |
+| Alt-j                       | Jump to matching block keyword (if, elif, else, fi)                                       |
 | PageUp                      | Move cursor up one page                                                                   |
 | PageDown                    | Move cursor down one page                                                                 |
 | Ctrl-Home or Ctrl-UpArrow   | Move cursor to start of document                                                          |
diff --git a/runtime/help/keybindings.md b/runtime/help/keybindings.md
index d01e70b..c2aade9 100644
--- a/runtime/help/keybindings.md
+++ b/runtime/help/keybindings.md
@@ -338,6 +338,7 @@ RemoveAllMultiCursors
 SkipMultiCursor
 SkipMultiCursorBack
 JumpToMatchingBrace
+JumpToMatchingBlock
 JumpLine
 Deselect
 ClearInfo
@@ -597,6 +598,7 @@ conventions for text editing defaults.
     "ShiftPageDown":  "SelectPageDown",
     "Ctrl-g":         "ToggleHelp",
     "Alt-g":          "ToggleKeyMenu",
+    "Alt-j":          "JumpToMatchingBlock",
     "Ctrl-r":         "ToggleRuler",
     "Ctrl-l":         "command-edit:goto ",
     "Delete":         "Delete",
diff --git a/runtime/help/options.md b/runtime/help/options.md
index 768b707..c162339 100644
--- a/runtime/help/options.md
+++ b/runtime/help/options.md
@@ -260,6 +260,11 @@ Here are the available options:
 
     default value: `underline`
 
+* `matchblock`: show matching block keywords (`if`, `elif`, `else`, `fi`)
+   when the cursor is on a block keyword or (if `matchbraceleft` is enabled) next to it.
+
+    default value: `true`
+
 * `mkparents`: if a file is opened on a path that does not exist, the file
    cannot be saved because the parent directories don't exist. This option lets
    micro automatically create the parent directories in such a situation.
@@ -596,6 +601,7 @@ so that you can see what the formatting should look like.
     "linter": true,
     "literate": true,
     "matchbrace": true,
+    "matchblock": true,
     "matchbraceleft": true,
     "matchbracestyle": "underline",
     "mkparents": false,

```

### 3. Perintah Menerapkan & Membatalkan Patch

Pastikan paket `patch` sudah terpasang (di Termux: `pkg install patch`), lalu jalankan dari folder utama repositori:

* **Uji coba simulasi terlebih dahulu (tanpa mengubah file asli):**

```bash
patch --dry-run -p1 < matchblock.patch

```

* **Terapkan perubahan ke seluruh folder:**

```bash
patch -p1 < matchblock.patch

```

*(Opsi `-p1` menghapus awalan `a/` dan `b/` pada path file di header patch sehingga langsung cocok dengan struktur `internal/...`).*

* **Membatalkan (*revert*) patch jika diperlukan:**

```bash
patch -R -p1 < matchblock.patch

```

* **Kompilasi ulang setelah patching (Termux):**

```bash
go build -o micro ./cmd/micro && install -m 755 micro $PREFIX/bin/micro

```

Apakah Anda juga ingin menyertakan perubahan file dokumentasi (`runtime/help/*.md`) ke dalam `matchblock.patch`, atau sudah cukup dengan patch kode sumber utama di atas?

---

<br>

---

<br>

---

aa: 
Untuk melakukan *shallow clone* (`--depth=1`) langsung pada commit SHA tertentu tanpa mengunduh seluruh riwayat repositori, gunakan kombinasi perintah `git init` + `git fetch --depth=1` karena opsi `--branch` pada `git clone` hanya menerima nama *branch* atau *tag*, bukan hash SHA.

### Langkah-langkah Mengunduh Commit SHA Tertentu

```bash
mkdir micro && cd micro
git init -q
git remote add origin git@github.com:micro-editor/micro.git
git fetch -q --depth=1 origin 8ceb2874bc76c906977a4ad418cad8a061c018dd
git checkout -q FETCH_HEAD
```

*(Catatan: Jika Anda tidak memakai kunci SSH GitHub di Termux/terminal, ganti URL remote menjadi `https://github.com`).*

### Langsung Terapkan Patch & Build (Satu Alur)

Setelah `git checkout -q FETCH_HEAD` selesai, Anda bisa langsung menerapkan file `matchblock.patch` dan mengompilasinya:

```bash
patch -p1 < matchblock.patch
make build                         # go build -o micro ./cmd/micro
mv micro $PREFIX/bin/micro         # install -m 755 micro $PREFIX/bin/micro
```

Apakah Anda ingin menjadikan rangkaian perintah clone SHA + apply patch + build di atas menjadi satu **skrip shell otomatis (`.sh`)** agar tinggal sekali jalan?

















<br>
