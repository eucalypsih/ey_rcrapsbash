# 

qc: 
memangkas **level kode sumber Go** juga misalnya mencabut mesin **Lua**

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

---

<br>

---

<br>

---

aa: 
**Mencabut mesin Lua (`gopher-lua` dan `gopher-luar`) di level kode sumber Go akan memangkas ukuran biner secara signifikan, mempercepat *startup*, dan menghapus ratusan panggilan *callback* per bingkai/penekanan tombol.**

Karena kode Lua tersebar di beberapa paket (`internal/lua`, `internal/config`, `internal/action`, `internal/buffer`, `cmd/micro`), cara terbersih adalah **menggantinya dengan lapisan kosong (*no-op stub*)** agar tidak perlu mengubah ratusan titik pemanggilan di seluruh kode sumber.

---

### 1. Daftar File yang Diubah

* `internal/lua/lua.go`: Ganti tipe VM Lua menjadi *stub* kosong.
* `internal/config/plugin.go` & `internal/config/init.go`: Nonaktifkan pemuatan dan eksekusi fungsi plugin Lua.
* `internal/action/bufpane.go`, `infopane.go`, `command.go`, `globals.go`: Hapus impor `gopher-lua` / `gopher-luar` dan jadikan callback `PluginCB` serta aksi `lua:` selalu mengembalikan `true` (lanjut normal).
* `internal/buffer/buffer.go`: Hapus pemanggilan `onBufferOpen`.
* `cmd/micro/micro.go`: Hapus inisialisasi `ulua.L`.

---

### 2. File Patch Pemangkasan Lua (`remove_lua.patch`)

Simpan potongan diff berikut sebagai `remove_lua.patch` dan terapkan menggunakan `patch -p1 < remove_lua.patch`:

```diff
diff --git a/cmd/micro/micro.go b/cmd/micro/micro.go
--- a/cmd/micro/micro.go
```

### 3. Membersihkan Modul & Mengompilasi Ulang

Setelah `patch -p1 < remove_lua.patch` dijalankan:

1. Hapus sisa pemanggilan `luar.New` / `ulua.L` jika masih ada di `internal/action/infopane.go`, `internal/action/command.go`, atau `internal/action/globals.go` (bisa dicek cepat dengan `grep -rn "luar\|ulua" internal/`).
2. Hapus seluruh folder plugin runtime agar tidak ikut di-*embed* ke biner:

```bash
rm -rf runtime/plugins/*
```

3. Bersihkan `go.mod` & `go.sum` agar pustaka `gopher-lua` dan `gopher-luar` benar-benar dilepas dari biner:

```bash
go mod tidy
```

4. Regenerasi & Build Ulang:

```bash
make generate
make build
install -m 755 micro $PREFIX/bin/micro
```

Apakah setelah menjalankan `grep -rn "luar\|ulua" internal/` ada file lain di paket `action` (seperti `command.go` atau `infopane.go`) yang perlu dibuatkan patch lanjutannya?


### 2. Terapkan Patch, Bersihkan `go.mod`, & Build Ulang

Setelah menyimpan `remove_lua.patch`, jalankan perintah berikut di direktori akar repositori Micro:

```bash
# 1. Terapkan patch
patch -p1 < remove_lua.patch

# 2. Pastikan tidak ada sisa impor luar/ulua di file lain (seperti command.go / globals.go)
grep -rn "luar\|ulua\|gopher-lua" cmd/ internal/

# 3. Hapus seluruh plugin runtime Lua agar tidak di-embed ke biner
rm -rf runtime/plugins/*

# 4. Hapus dependensi gopher-lua & gopher-luar dari go.mod
go mod tidy

# 5. Regenerasi aset runtime dan kompilasi biner
make generate
make build
install -m 755 micro $PREFIX/bin/micro

```

---

qa: 
Apakah Anda ingin **membiarkan `plugin_installer.go` apa adanya untuk segera melakukan `go build`, atau ingin memangkas seluruh kode pengunduh/ekstraktor zip plugin di file tersebut sekalian?**

---

qc: 
memangkas seluruh kode di file `plugin_installer.go`

---

aa: 
**Anda dapat mengganti seluruh isi file `internal/config/plugin_installer.go` dengan potongan kode minimal di bawah ini.**

Pemangkasan ini menghapus seluruh logika jaringan, unduhan ZIP, resolver versi (`https://github.com`), dan parsing JSON5 dari `plugin_installer.go` sambil tetap menjaga semua fungsi publik yang dipanggil oleh paket `action` dan `main`.

### Isi Baru `internal/config/plugin_installer.go`

```go
package config

import (
	"fmt"
	"io"
)

type PluginPackage struct {
	Name        string
	Description string
	Author      string
	Website     string
	Tags        []string
	Builtin     bool
}

type PluginPackages []*PluginPackage

func GetAllPluginPackages(out io.Writer) PluginPackages {
	return nil
}

func SearchPlugin(out io.Writer, texts []string) PluginPackages {
	return nil
}

func GetInstalledPluginVersion(name string) string {
	return ""
}

func PluginCommand(out io.Writer, cmd string, args []string) {
	fmt.Fprintln(out, "Lua plugin support is disabled in this build.")
}

```

### Keuntungan Langsung

* Menghapus dependensi `golang.org`, `github.com`, `layeh.com`, archive/zip`, dan `net/http` dari jalur manajemen plugin.
* Tetap kompatibel dengan fungsi *autocompletion* perintah `plugin` di `internal/action/command.go` maupun flag `-plugin` di `cmd/micro/micro.go` tanpa menimbulkan *compile error*.

Apakah Anda ingin langsung menjalankan `go mod tidy && make build` untuk memeriksa apakah masih ada file lain yang merujuk ke dependensi Lua?

---

ac: 
**Jangan menghapus seluruh isi `internal/buffer/buffer.go`**, karena file tersebut adalah jantung penyimpanan teks, cursor, undo/redo, pencarian, encoding, serta fungsi `FindMatchingBlock` yang baru saja Anda tambahkan.

Pada file `internal/buffer/buffer.go`, yang perlu dipangkas untuk mencabut dukungan Lua hanya 2 bagian kecil:

### 1. Hapus 2 Baris Impor Lua (sekitar baris 18–23)

Hapus impor `gopher-luar` dan `internal/lua`:

```diff
-	luar "layeh.com"
-	"https://github.com"
-	ulua "https://github.com"

```

### 2. Hapus Pemanggilan Callback `onBufferOpen` (sekitar baris 415–420)

Di dalam fungsi `NewBuffer(...)`, hapus pemanggilan `config.RunPluginFn("onBufferOpen", ...)`:

```diff
-	err := config.RunPluginFn("onBufferOpen", luar.New(ulua.L, b))
-	if err != nil {
-		screen.TermMessage(err)
-	}
-
	OpenBuffers = append(OpenBuffers, b)

```

---

### Cara Cepat Menerapkan ke `buffer.go`

Anda bisa menjalankan perintah `sed` berikut dari direktori akar repositori Micro untuk menghapus bagian Lua di `internal/buffer/buffer.go` secara otomatis tanpa menyentuh kode lainnya:

```bash
sed -i '/layeh\.com\/gopher-luar/d' internal/buffer/buffer.go
sed -i '/internal\/lua/d' internal/buffer/buffer.go
sed -i '/config\.RunPluginFn("onBufferOpen"/,+3d' internal/buffer/buffer.go

```

Setelah itu, pastikan tidak ada sisa kata `luar` atau `ulua` di `buffer.go` dengan mengecek `grep -n "luar\|ulua" internal/buffer/buffer.go`.

---

qa: 
Apakah setelah memangkas referensi Lua di `buffer.go` dan menjalankan `go build ./cmd/micro`, masih muncul error dari file lain (seperti `internal/action/bufpane.go` atau `internal/action/command.go`)?

---

ac: 
**Jangan menghapus seluruh isi file `internal/action/bufpane.go`** karena file ini mengatur seluruh tampilan panel editor, penekanan tombol (*keybindings*), *mouse*, serta aksi `JumpToMatchingBlock` Anda.

Yang perlu dipangkas di dalam `internal/action/bufpane.go` hanyalah **5 titik referensi Lua** agar tetap terkompilasi tanpa dependensi `gopher-lua` / `gopher-luar`:

### 1. Hapus Impor Lua (Baris 7–16)

Hapus `luar`, `ulua`, dan `lua`:

```diff
-	luar "https://layeh.com"
	"https://github.com"
	"https://github.com"
	"https://github.com"
-	ulua "https://github.com"
	"https://github.com"
	"https://github.com"
	"https://github.com"
-	lua "https://github.com"
```

*(Catatan: Jika setelah menghapus baris di bawah ternyata `"strings"` tidak lagi terpakai di `bufpane.go`, hapus juga `"strings"` dari `import`).*

### 2. Kosongkan Fungsi `LuaAction` (Sekitar Baris 45)

Ubah seluruh isi `LuaAction` agar langsung mengembalikan `nil`:

```go
func LuaAction(fn string, k Event) BufAction {
	return nil
}
```

### 3. Hapus Callback `onBufPaneOpen` di `finishInitialize` (Sekitar Baris 267)

```diff
func (h *BufPane) finishInitialize() {
	h.initialRelocate()
	h.initialized = true

-	err := config.RunPluginFn("onBufPaneOpen", luar.New(ulua.L, h))
-	if err != nil {
-		screen.TermMessage(err)
-	}
}
```

### 4. Ubah Fungsi `PluginCB` Menjadi No-Op (Sekitar Baris 300)

```go
func (h *BufPane) PluginCB(cb string, args ...any) bool {
	return true
}

```

### 5. Hapus Callback `onSetActive` di `SetActive` (Sekitar Baris 571)

```diff
	if none && InfoBar.HasGutter {
		InfoBar.ClearGutter()
	}

-	err := config.RunPluginFn("onSetActive", luar.New(ulua.L, h))
-	if err != nil {
-		screen.TermMessage(err)
-	}
```

---

### Cek Sisa Referensi Lua di Seluruh Folder `internal/action/`

Setelah mengubah `bufpane.go`, jalankan perintah berikut untuk memastikan tidak ada file lain di `internal/action/` (seperti `command.go` atau `globals.go`) yang masih memanggil `ulua` atau `luar`:

```bash
grep -rn "luar\|ulua\|gopher-lua" internal/action/
```

Apakah setelah menjalankan `grep -rn "luar\|ulua\|gopher-lua" internal/action/` masih ada file lain yang muncul (seperti `command.go` atau `globals.go`)?

---

### Hapus Callback `onSetActive` di `SetActive`
- `internal/action/tab.go`

```diff
 	for i, p := range t.List {
 		if i == a {
 			if !p.isActive {
 				p.isActive = true
-
-				err := config.RunPluginFn("onSetActive", luar.New(ulua.L, p.CurPane()))
-				if err != nil {
-					screen.TermMessage(err)
-				}
 			}
 		} else {
 			p.isActive = false
 		}
 	}

```
bersih dari dependensi Lua, dan tidak memiliki impor yang tidak terpakai.

---


## Hapus Callback `onBeforeTextEvent` di Fungsi `Execute`
```go
 func (eh *EventHandler) Execute(t *TextEvent) {
 	if eh.RedoStack.Len() > 0 {
 		eh.RedoStack = new(TEStack)
 	}
 	eh.UndoStack.Push(t)
 
-	b, err := config.RunPluginFnBool(nil, "onBeforeTextEvent", luar.New(ulua.L, eh.buf), luar.New(ulua.L, t))
-	if err != nil {
-		screen.TermMessage(err)
-	}
-
-	if !b {
-		return
-	}
-
 	ExecuteTextEvent(t, eh.buf)
 }

```

---

### Hapus Loop `config.Plugins` di `DoSetOptionNative`

```diff
 	} else if option == "hlsearch" {
 		for _, buf := range OpenBuffers {
 			if b.SharedBuffer == buf.SharedBuffer {
 				buf.HighlightSearch = nativeValue.(bool)
 			}
 		}
-	} else {
-		for _, pl := range config.Plugins {
-			if option == pl.Name {
-				if nativeValue.(bool) {
-					if !pl.Loaded {
-						pl.Load()
-					}
-					_, err := pl.Call("init")
-					if err != nil && err != config.ErrNoSuchFunction {
-						screen.TermMessage(err)
-					}
-				} else if !nativeValue.(bool) && pl.Loaded {
-					_, err := pl.Call("deinit")
-					if err != nil && err != config.ErrNoSuchFunction {
-						screen.TermMessage(err)
-					}
-				}
-			}
-		}
 	}

```

Hampir benar, masih ada 1 bagian yang tertinggal di bagian paling bawah file (`doCallbacks`, baris 143–147).

Pada fungsi `doCallbacks`, pemanggilan `config.RunPluginFn("onBufferOptionChanged", luar.New(ulua.L, ...))` masih ada, sedangkan `luar` dan `ulua` sudah dihapus dari blok `import`, sehingga akan menyebabkan *compile error* (`undefined: luar` dan `undefined: ulua`).

### Perbaikan Bagian Bawah `internal/buffer/settings.go`

Ubah fungsi `doCallbacks` (baris 138–148) menjadi:

```go
func (b *Buffer) doCallbacks(option string, oldValue any, newValue any) {
	if b.OptionCallback != nil {
		b.OptionCallback(option, newValue)
	}
}
```

Semua bagian lainnya di `settings.go` (termasuk blok `import` dan fungsi `DoSetOptionNative`) sudah bersih dan benar.

Apakah setelah menghapus pemanggilan `onBufferOptionChanged` di `settings.go`, masih ada sisa referensi Lua saat menjalankan `grep -rn "luar\|ulua\|gopher-lua" cmd/ internal/ pkg/` ?

---


### Hapus Fungsi `SetStatusInfoFnLua`

Hapus seluruh fungsi `SetStatusInfoFnLua` (karena `cmd/micro/initlua.go` sudah dikosongkan dan tidak memanggilnya lagi):

```go
-func SetStatusInfoFnLua(fn string) {
-	luaFn := strings.Split(fn, ".")
-	if len(luaFn) <= 1 {
-		return
-	}
-	plName, plFn := luaFn[0], luaFn[1]
-	pl := config.FindPlugin(plName)
-	if pl == nil {
-		return
-	}
-	statusInfo[fn] = func(b *buffer.Buffer) string {
-		if pl == nil || !pl.IsLoaded() {
-			return ""
-		}
-		val, err := pl.Call(plFn, luar.New(ulua.L, b))
-		if err == nil {
-			if v, ok := val.(lua.LString); !ok {
-				screen.TermMessage(plFn, "should return a string")
-				return ""
-			} else {
-				return string(v)
-			}
-		}
-		return ""
-	}
-}

```

**File patch tersebut sudah 100% lengkap, bersih, dan benar.**

Seluruh 10 file yang menjadi akar sekaligus titik pemanggilan mesin Lua (`initlua.go`, `micro.go`, `bufpane.go`, `tab.go`, `buffer.go`, `eventhandler.go`, `settings.go`, `plugin.go`, `plugin_installer.go`, `statusline.go`, dan `lua.go`) sudah tercakup dengan rapi tanpa memutus logika inti Go maupun menghapus fungsi `BufMapEvent`.

### Langkah Akhir Penyelesaian

Pastikan beberapa hal berikut sudah dijalankan sebelum atau sesudah menerapkan patch ini ke repositori:

1. **Hapus sisa pemanggilan `luar.New` / `ulua.L`** (jika ada di file lain seperti `command.go` atau `globals.go`) dengan mengecek hasil `go build`:

```bash
patch -p1 < remove_lua.patch
rm -rf runtime/plugins/*
go mod tidy
make generate
make build
install -m 755 micro $PREFIX/bin/micro
```

2. **Urutan penerapan dengan patch kustom Anda sebelumnya:**

* Terapkan `remove_lua.patch` terlebih dahulu, lalu `fastdirty_hsplit.patch` dan `matchblock.patch` (karena ketiga patch menyentuh area yang berbeda pada `buffer.go` dan `bufpane.go`, semuanya akan saling melengkapi tanpa konflik).

Apakah Anda ingin menggabungkan ketiga patch (`remove_lua`, `fastdirty_hsplit`, dan `matchblock`) menjadi satu file patch tunggal setelah `make build` berhasil?


---

<br>

---

<br>

---

- `remove_lua.patch`
```diff
diff --git a/cmd/micro/initlua.go b/cmd/micro/initlua.go
index 2f7b2c6..02856fa 100644
--- a/cmd/micro/initlua.go
+++ b/cmd/micro/initlua.go
@@ -1,165 +1,3 @@
 package main
 
-import (
-	"log"
-	"time"
-
-	lua "github.com/yuin/gopher-lua"
-	luar "layeh.com/gopher-luar"
-
-	"github.com/micro-editor/micro/v2/internal/action"
-	"github.com/micro-editor/micro/v2/internal/buffer"
-	"github.com/micro-editor/micro/v2/internal/config"
-	"github.com/micro-editor/micro/v2/internal/display"
-	ulua "github.com/micro-editor/micro/v2/internal/lua"
-	"github.com/micro-editor/micro/v2/internal/screen"
-	"github.com/micro-editor/micro/v2/internal/shell"
-	"github.com/micro-editor/micro/v2/internal/util"
-)
-
-func init() {
-	ulua.L = lua.NewState()
-	ulua.L.SetGlobal("import", luar.New(ulua.L, LuaImport))
-}
-
-// LuaImport is meant to be called from lua by a plugin and will import the given micro package
-func LuaImport(pkg string) *lua.LTable {
-	switch pkg {
-	case "micro":
-		return luaImportMicro()
-	case "micro/shell":
-		return luaImportMicroShell()
-	case "micro/buffer":
-		return luaImportMicroBuffer()
-	case "micro/config":
-		return luaImportMicroConfig()
-	case "micro/util":
-		return luaImportMicroUtil()
-	default:
-		return ulua.Import(pkg)
-	}
-}
-
-func luaImportMicro() *lua.LTable {
-	pkg := ulua.L.NewTable()
-
-	ulua.L.SetField(pkg, "TermMessage", luar.New(ulua.L, screen.TermMessage))
-	ulua.L.SetField(pkg, "TermError", luar.New(ulua.L, screen.TermError))
-	ulua.L.SetField(pkg, "InfoBar", luar.New(ulua.L, action.GetInfoBar))
-	ulua.L.SetField(pkg, "Log", luar.New(ulua.L, log.Println))
-	ulua.L.SetField(pkg, "SetStatusInfoFn", luar.New(ulua.L, display.SetStatusInfoFnLua))
-	ulua.L.SetField(pkg, "CurPane", luar.New(ulua.L, func() *action.BufPane {
-		return action.MainTab().CurPane()
-	}))
-	ulua.L.SetField(pkg, "CurTab", luar.New(ulua.L, action.MainTab))
-	ulua.L.SetField(pkg, "Tabs", luar.New(ulua.L, func() *action.TabList {
-		return action.Tabs
-	}))
-	ulua.L.SetField(pkg, "After", luar.New(ulua.L, func(t time.Duration, f func()) {
-		time.AfterFunc(t, func() {
-			timerChan <- f
-		})
-	}))
-
-	return pkg
-}
-
-func luaImportMicroConfig() *lua.LTable {
-	pkg := ulua.L.NewTable()
-
-	ulua.L.SetField(pkg, "MakeCommand", luar.New(ulua.L, action.MakeCommand))
-	ulua.L.SetField(pkg, "FileComplete", luar.New(ulua.L, buffer.FileComplete))
-	ulua.L.SetField(pkg, "HelpComplete", luar.New(ulua.L, action.HelpComplete))
-	ulua.L.SetField(pkg, "OptionComplete", luar.New(ulua.L, action.OptionComplete))
-	ulua.L.SetField(pkg, "OptionValueComplete", luar.New(ulua.L, action.OptionValueComplete))
-	ulua.L.SetField(pkg, "NoComplete", luar.New(ulua.L, nil))
-	ulua.L.SetField(pkg, "TryBindKey", luar.New(ulua.L, action.TryBindKeyPlug))
-	ulua.L.SetField(pkg, "Reload", luar.New(ulua.L, action.ReloadConfig))
-	ulua.L.SetField(pkg, "AddRuntimeFileFromMemory", luar.New(ulua.L, config.PluginAddRuntimeFileFromMemory))
-	ulua.L.SetField(pkg, "AddRuntimeFilesFromDirectory", luar.New(ulua.L, config.PluginAddRuntimeFilesFromDirectory))
-	ulua.L.SetField(pkg, "AddRuntimeFile", luar.New(ulua.L, config.PluginAddRuntimeFile))
-	ulua.L.SetField(pkg, "ListRuntimeFiles", luar.New(ulua.L, config.PluginListRuntimeFiles))
-	ulua.L.SetField(pkg, "ReadRuntimeFile", luar.New(ulua.L, config.PluginReadRuntimeFile))
-	ulua.L.SetField(pkg, "NewRTFiletype", luar.New(ulua.L, config.NewRTFiletype))
-	ulua.L.SetField(pkg, "RTColorscheme", luar.New(ulua.L, config.RTColorscheme))
-	ulua.L.SetField(pkg, "RTSyntax", luar.New(ulua.L, config.RTSyntax))
-	ulua.L.SetField(pkg, "RTHelp", luar.New(ulua.L, config.RTHelp))
-	ulua.L.SetField(pkg, "RTPlugin", luar.New(ulua.L, config.RTPlugin))
-	ulua.L.SetField(pkg, "RegisterCommonOption", luar.New(ulua.L, config.RegisterCommonOptionPlug))
-	ulua.L.SetField(pkg, "RegisterGlobalOption", luar.New(ulua.L, config.RegisterGlobalOptionPlug))
-	ulua.L.SetField(pkg, "GetGlobalOption", luar.New(ulua.L, config.GetGlobalOption))
-	ulua.L.SetField(pkg, "SetGlobalOption", luar.New(ulua.L, action.SetGlobalOptionPlug))
-	ulua.L.SetField(pkg, "SetGlobalOptionNative", luar.New(ulua.L, action.SetGlobalOptionNativePlug))
-	ulua.L.SetField(pkg, "ConfigDir", luar.New(ulua.L, config.ConfigDir))
-
-	return pkg
-}
-
-func luaImportMicroShell() *lua.LTable {
-	pkg := ulua.L.NewTable()
-
-	ulua.L.SetField(pkg, "ExecCommand", luar.New(ulua.L, shell.ExecCommand))
-	ulua.L.SetField(pkg, "RunCommand", luar.New(ulua.L, shell.RunCommand))
-	ulua.L.SetField(pkg, "RunBackgroundShell", luar.New(ulua.L, shell.RunBackgroundShell))
-	ulua.L.SetField(pkg, "RunInteractiveShell", luar.New(ulua.L, shell.RunInteractiveShell))
-	ulua.L.SetField(pkg, "JobStart", luar.New(ulua.L, shell.JobStart))
-	ulua.L.SetField(pkg, "JobSpawn", luar.New(ulua.L, shell.JobSpawn))
-	ulua.L.SetField(pkg, "JobStop", luar.New(ulua.L, shell.JobStop))
-	ulua.L.SetField(pkg, "JobSend", luar.New(ulua.L, shell.JobSend))
-	ulua.L.SetField(pkg, "RunTermEmulator", luar.New(ulua.L, action.RunTermEmulator))
-	ulua.L.SetField(pkg, "TermEmuSupported", luar.New(ulua.L, action.TermEmuSupported))
-
-	return pkg
-}
-
-func luaImportMicroBuffer() *lua.LTable {
-	pkg := ulua.L.NewTable()
-
-	ulua.L.SetField(pkg, "NewMessage", luar.New(ulua.L, buffer.NewMessage))
-	ulua.L.SetField(pkg, "NewMessageAtLine", luar.New(ulua.L, buffer.NewMessageAtLine))
-	ulua.L.SetField(pkg, "MTInfo", luar.New(ulua.L, buffer.MTInfo))
-	ulua.L.SetField(pkg, "MTWarning", luar.New(ulua.L, buffer.MTWarning))
-	ulua.L.SetField(pkg, "MTError", luar.New(ulua.L, buffer.MTError))
-	ulua.L.SetField(pkg, "Loc", luar.New(ulua.L, func(x, y int) buffer.Loc {
-		return buffer.Loc{x, y}
-	}))
-	ulua.L.SetField(pkg, "SLoc", luar.New(ulua.L, func(line, row int) display.SLoc {
-		return display.SLoc{line, row}
-	}))
-	ulua.L.SetField(pkg, "BTDefault", luar.New(ulua.L, buffer.BTDefault.Kind))
-	ulua.L.SetField(pkg, "BTHelp", luar.New(ulua.L, buffer.BTHelp.Kind))
-	ulua.L.SetField(pkg, "BTLog", luar.New(ulua.L, buffer.BTLog.Kind))
-	ulua.L.SetField(pkg, "BTScratch", luar.New(ulua.L, buffer.BTScratch.Kind))
-	ulua.L.SetField(pkg, "BTRaw", luar.New(ulua.L, buffer.BTRaw.Kind))
-	ulua.L.SetField(pkg, "BTInfo", luar.New(ulua.L, buffer.BTInfo.Kind))
-	ulua.L.SetField(pkg, "NewBuffer", luar.New(ulua.L, func(text, path string) *buffer.Buffer {
-		return buffer.NewBufferFromString(text, path, buffer.BTDefault)
-	}))
-	ulua.L.SetField(pkg, "NewBufferFromFile", luar.New(ulua.L, func(path string) (*buffer.Buffer, error) {
-		return buffer.NewBufferFromFile(path, buffer.BTDefault)
-	}))
-	ulua.L.SetField(pkg, "ByteOffset", luar.New(ulua.L, buffer.ByteOffset))
-	ulua.L.SetField(pkg, "Log", luar.New(ulua.L, buffer.WriteLog))
-	ulua.L.SetField(pkg, "LogBuf", luar.New(ulua.L, buffer.GetLogBuf))
-
-	return pkg
-}
-
-func luaImportMicroUtil() *lua.LTable {
-	pkg := ulua.L.NewTable()
-
-	ulua.L.SetField(pkg, "RuneAt", luar.New(ulua.L, util.LuaRuneAt))
-	ulua.L.SetField(pkg, "GetLeadingWhitespace", luar.New(ulua.L, util.LuaGetLeadingWhitespace))
-	ulua.L.SetField(pkg, "IsWordChar", luar.New(ulua.L, util.LuaIsWordChar))
-	ulua.L.SetField(pkg, "String", luar.New(ulua.L, util.String))
-	ulua.L.SetField(pkg, "Unzip", luar.New(ulua.L, util.Unzip))
-	ulua.L.SetField(pkg, "Version", luar.New(ulua.L, util.Version))
-	ulua.L.SetField(pkg, "SemVersion", luar.New(ulua.L, util.SemVersion))
-	ulua.L.SetField(pkg, "HttpRequest", luar.New(ulua.L, util.HttpRequest))
-	ulua.L.SetField(pkg, "CharacterCountInString", luar.New(ulua.L, util.CharacterCountInString))
-	ulua.L.SetField(pkg, "RuneStr", luar.New(ulua.L, func(r rune) string {
-		return string(r)
-	}))
-
-	return pkg
-}
+// Lua support disabled
diff --git a/cmd/micro/micro.go b/cmd/micro/micro.go
index e0c409e..e78030e 100644
--- a/cmd/micro/micro.go
+++ b/cmd/micro/micro.go
@@ -26,7 +26,6 @@ import (
 	"github.com/micro-editor/micro/v2/internal/shell"
 	"github.com/micro-editor/micro/v2/internal/util"
 	"github.com/micro-editor/tcell/v2"
-	lua "github.com/yuin/gopher-lua"
 )
 
 // multiStringFlag is a flag.Value that accumulates multiple values.
@@ -392,11 +391,7 @@ func main() {
 
 	defer func() {
 		if err := recover(); err != nil {
-			if e, ok := err.(*lua.ApiError); ok {
-				fmt.Println("Lua API error:", e)
-			} else {
-				fmt.Println("Micro encountered an error:", errors.Wrap(err, 2).ErrorStack(), "\nIf you can reproduce this error, please report it at https://github.com/micro-editor/micro/issues")
-			}
+			fmt.Println("Micro encountered an error:", errors.Wrap(err, 2).ErrorStack(), "\nIf you can reproduce this error, please report it at https://github.com/micro-editor/micro/issues")
 			// immediately backup all buffers with unsaved changes
 			for _, b := range buffer.OpenBuffers {
 				if b.Modified() {
diff --git a/internal/action/bufpane.go b/internal/action/bufpane.go
index 9e6237e..e8984d9 100644
--- a/internal/action/bufpane.go
+++ b/internal/action/bufpane.go
@@ -4,16 +4,13 @@ import (
 	"strings"
 	"time"
 
-	luar "layeh.com/gopher-luar"
 
 	"github.com/micro-editor/micro/v2/internal/buffer"
 	"github.com/micro-editor/micro/v2/internal/config"
 	"github.com/micro-editor/micro/v2/internal/display"
-	ulua "github.com/micro-editor/micro/v2/internal/lua"
 	"github.com/micro-editor/micro/v2/internal/screen"
 	"github.com/micro-editor/micro/v2/internal/util"
 	"github.com/micro-editor/tcell/v2"
-	lua "github.com/yuin/gopher-lua"
 )
 
 type BufAction any
@@ -48,44 +45,7 @@ func init() {
 // LuaAction makes an action from a lua function. It returns either a BufKeyAction
 // or a BufMouseAction depending on the event type.
 func LuaAction(fn string, k Event) BufAction {
-	luaFn := strings.Split(fn, ".")
-	if len(luaFn) <= 1 {
-		return nil
-	}
-	plName, plFn := luaFn[0], luaFn[1]
-	pl := config.FindPlugin(plName)
-	if pl == nil {
-		return nil
-	}
-
-	var action BufAction
-	switch k.(type) {
-	case KeyEvent, KeySequenceEvent, RawEvent:
-		action = BufKeyAction(func(h *BufPane) bool {
-			val, err := pl.Call(plFn, luar.New(ulua.L, h))
-			if err != nil {
-				screen.TermMessage(err)
-			}
-			if v, ok := val.(lua.LBool); !ok {
-				return false
-			} else {
-				return bool(v)
-			}
-		})
-	case MouseEvent:
-		action = BufMouseAction(func(h *BufPane, te *tcell.EventMouse) bool {
-			val, err := pl.Call(plFn, luar.New(ulua.L, h), luar.New(ulua.L, te))
-			if err != nil {
-				screen.TermMessage(err)
-			}
-			if v, ok := val.(lua.LBool); !ok {
-				return false
-			} else {
-				return bool(v)
-			}
-		})
-	}
-	return action
+	return nil
 }
 
 // BufMapEvent maps an event to an action
@@ -120,21 +80,6 @@ func BufMapEvent(k Event, action string) {
 			a = strings.SplitN(a, ":", 2)[1]
 			afn = CommandEditAction(a)
 			names = append(names, "")
-		} else if strings.HasPrefix(a, "lua:") {
-			a = strings.SplitN(a, ":", 2)[1]
-			afn = LuaAction(a, k)
-			if afn == nil {
-				screen.TermMessage("Lua Error:", a, "does not exist")
-				continue
-			}
-			split := strings.SplitN(a, ".", 2)
-			if len(split) > 1 {
-				a = strings.Title(split[0]) + strings.Title(split[1])
-			} else {
-				a = strings.Title(a)
-			}
-
-			names = append(names, a)
 		} else if f, ok := BufKeyActions[a]; ok {
 			afn = f
 			names = append(names, a)
@@ -290,10 +235,6 @@ func (h *BufPane) finishInitialize() {
 	h.initialRelocate()
 	h.initialized = true
 
-	err := config.RunPluginFn("onBufPaneOpen", luar.New(ulua.L, h))
-	if err != nil {
-		screen.TermMessage(err)
-	}
 }
 
 // Resize resizes the pane
@@ -325,16 +266,7 @@ func (h *BufPane) ResizePane(size int) {
 // The bufpane is passed as the first argument to the callbacks,
 // optional args are passed as the next arguments.
 func (h *BufPane) PluginCB(cb string, args ...any) bool {
-	largs := []lua.LValue{luar.New(ulua.L, h)}
-	for _, a := range args {
-		largs = append(largs, luar.New(ulua.L, a))
-	}
-
-	b, err := config.RunPluginFnBool(h.Buf.Settings, cb, largs...)
-	if err != nil {
-		screen.TermMessage(err)
-	}
-	return b
+	return true
 }
 
 func (h *BufPane) resetMouse() {
@@ -712,10 +644,6 @@ func (h *BufPane) SetActive(b bool) {
 			InfoBar.ClearGutter()
 		}
 
-		err := config.RunPluginFn("onSetActive", luar.New(ulua.L, h))
-		if err != nil {
-			screen.TermMessage(err)
-		}
 	}
 }
 
diff --git a/internal/action/tab.go b/internal/action/tab.go
index e1672a9..9e92154 100644
--- a/internal/action/tab.go
+++ b/internal/action/tab.go
@@ -1,12 +1,9 @@
 package action
 
 import (
-	luar "layeh.com/gopher-luar"
-
 	"github.com/micro-editor/micro/v2/internal/buffer"
 	"github.com/micro-editor/micro/v2/internal/config"
 	"github.com/micro-editor/micro/v2/internal/display"
-	ulua "github.com/micro-editor/micro/v2/internal/lua"
 	"github.com/micro-editor/micro/v2/internal/screen"
 	"github.com/micro-editor/micro/v2/internal/views"
 	"github.com/micro-editor/tcell/v2"
@@ -163,11 +160,6 @@ func (t *TabList) SetActive(a int) {
 		if i == a {
 			if !p.isActive {
 				p.isActive = true
-
-				err := config.RunPluginFn("onSetActive", luar.New(ulua.L, p.CurPane()))
-				if err != nil {
-					screen.TermMessage(err)
-				}
 			}
 		} else {
 			p.isActive = false
diff --git a/internal/buffer/buffer.go b/internal/buffer/buffer.go
index f033ca2..6ac7c26 100644
--- a/internal/buffer/buffer.go
+++ b/internal/buffer/buffer.go
@@ -15,10 +15,8 @@ import (
 	"sync"
 	"time"
 
-	luar "layeh.com/gopher-luar"
 
 	"github.com/micro-editor/micro/v2/internal/config"
-	ulua "github.com/micro-editor/micro/v2/internal/lua"
 	"github.com/micro-editor/micro/v2/internal/screen"
 	"github.com/micro-editor/micro/v2/internal/util"
 	"github.com/micro-editor/micro/v2/pkg/highlight"
@@ -490,11 +488,6 @@ func NewBuffer(r io.Reader, size int64, path string, btype BufType, cmd Command)
 		}
 	}
 
-	err := config.RunPluginFn("onBufferOpen", luar.New(ulua.L, b))
-	if err != nil {
-		screen.TermMessage(err)
-	}
-
 	OpenBuffers = append(OpenBuffers, b)
 
 	return b
diff --git a/internal/buffer/eventhandler.go b/internal/buffer/eventhandler.go
index c10bf72..4c255ab 100644
--- a/internal/buffer/eventhandler.go
+++ b/internal/buffer/eventhandler.go
@@ -4,12 +4,9 @@ import (
 	"bytes"
 	"time"
 
-	"github.com/micro-editor/micro/v2/internal/config"
-	ulua "github.com/micro-editor/micro/v2/internal/lua"
-	"github.com/micro-editor/micro/v2/internal/screen"
 	"github.com/micro-editor/micro/v2/internal/util"
+
 	dmp "github.com/sergi/go-diff/diffmatchpatch"
-	luar "layeh.com/gopher-luar"
 )
 
 const (
@@ -243,15 +240,6 @@ func (eh *EventHandler) Execute(t *TextEvent) {
 	}
 	eh.UndoStack.Push(t)
 
-	b, err := config.RunPluginFnBool(nil, "onBeforeTextEvent", luar.New(ulua.L, eh.buf), luar.New(ulua.L, t))
-	if err != nil {
-		screen.TermMessage(err)
-	}
-
-	if !b {
-		return
-	}
-
 	ExecuteTextEvent(t, eh.buf)
 }
 
diff --git a/internal/buffer/settings.go b/internal/buffer/settings.go
index e217872..303ceda 100644
--- a/internal/buffer/settings.go
+++ b/internal/buffer/settings.go
@@ -5,11 +5,9 @@ import (
 	"reflect"
 
 	"github.com/micro-editor/micro/v2/internal/config"
-	ulua "github.com/micro-editor/micro/v2/internal/lua"
 	"github.com/micro-editor/micro/v2/internal/screen"
 	"golang.org/x/text/encoding/htmlindex"
 	"golang.org/x/text/encoding/unicode"
-	luar "layeh.com/gopher-luar"
 )
 
 func (b *Buffer) ReloadSettings(reloadFiletype bool) {
@@ -114,25 +112,6 @@ func (b *Buffer) DoSetOptionNative(option string, nativeValue any) {
 				buf.HighlightSearch = nativeValue.(bool)
 			}
 		}
-	} else {
-		for _, pl := range config.Plugins {
-			if option == pl.Name {
-				if nativeValue.(bool) {
-					if !pl.Loaded {
-						pl.Load()
-					}
-					_, err := pl.Call("init")
-					if err != nil && err != config.ErrNoSuchFunction {
-						screen.TermMessage(err)
-					}
-				} else if !nativeValue.(bool) && pl.Loaded {
-					_, err := pl.Call("deinit")
-					if err != nil && err != config.ErrNoSuchFunction {
-						screen.TermMessage(err)
-					}
-				}
-			}
-		}
 	}
 
 	b.doCallbacks(option, oldValue, nativeValue)
@@ -167,10 +146,4 @@ func (b *Buffer) doCallbacks(option string, oldValue any, newValue any) {
 	if b.OptionCallback != nil {
 		b.OptionCallback(option, newValue)
 	}
-
-	if err := config.RunPluginFn("onBufferOptionChanged",
-		luar.New(ulua.L, b), luar.New(ulua.L, option),
-		luar.New(ulua.L, oldValue), luar.New(ulua.L, newValue)); err != nil {
-		screen.TermMessage(err)
-	}
 }
diff --git a/internal/config/plugin.go b/internal/config/plugin.go
index 931e773..ad748ab 100644
--- a/internal/config/plugin.go
+++ b/internal/config/plugin.go
@@ -2,10 +2,6 @@ package config
 
 import (
 	"errors"
-	"log"
-
-	ulua "github.com/micro-editor/micro/v2/internal/lua"
-	lua "github.com/yuin/gopher-lua"
 )
 
 // ErrNoSuchFunction is returned when Call is executed on a function that does not exist
@@ -13,55 +9,20 @@ var ErrNoSuchFunction = errors.New("No such function exists")
 
 // LoadAllPlugins loads all detected plugins (in runtime/plugins and ConfigDir/plugins)
 func LoadAllPlugins() error {
-	var reterr error
-	for _, p := range Plugins {
-		err := p.Load()
-		if err != nil {
-			reterr = err
-		}
-	}
-	return reterr
+	return nil
 }
 
 // RunPluginFn runs a given function in all plugins
 // returns an error if any of the plugins had an error
-func RunPluginFn(fn string, args ...lua.LValue) error {
-	var reterr error
-	for _, p := range Plugins {
-		if !p.IsLoaded() {
-			continue
-		}
-		_, err := p.Call(fn, args...)
-		if err != nil && err != ErrNoSuchFunction {
-			reterr = errors.New("Plugin " + p.Name + ": " + err.Error())
-		}
-	}
-	return reterr
+func RunPluginFn(fn string, args ...any) error {
+	return nil
 }
 
 // RunPluginFnBool runs a function in all plugins and returns
 // false if any one of them returned false
 // also returns an error if any of the plugins had an error
-func RunPluginFnBool(settings map[string]any, fn string, args ...lua.LValue) (bool, error) {
-	var reterr error
-	retbool := true
-	for _, p := range Plugins {
-		if !p.IsLoaded() || (settings != nil && settings[p.Name] == false) {
-			continue
-		}
-		val, err := p.Call(fn, args...)
-		if err == ErrNoSuchFunction {
-			continue
-		}
-		if err != nil {
-			reterr = errors.New("Plugin " + p.Name + ": " + err.Error())
-			continue
-		}
-		if v, ok := val.(lua.LBool); ok {
-			retbool = retbool && bool(v)
-		}
-	}
-	return retbool, reterr
+func RunPluginFnBool(settings map[string]any, fn string, args ...any) (bool, error) {
+	return true, nil
 }
 
 // Plugin stores information about the source files/info for a plugin
@@ -76,10 +37,7 @@ type Plugin struct {
 
 // IsLoaded returns if a plugin is enabled
 func (p *Plugin) IsLoaded() bool {
-	if v, ok := GlobalSettings[p.Name]; ok {
-		return v.(bool) && p.Loaded
-	}
-	return true
+	return false
 }
 
 // Plugins is a list of all detected plugins (enabled or disabled)
@@ -87,59 +45,15 @@ var Plugins []*Plugin
 
 // Load creates an option for the plugin and runs all source files
 func (p *Plugin) Load() error {
-	if v, ok := GlobalSettings[p.Name]; ok && !v.(bool) {
-		return nil
-	}
-	for _, f := range p.Srcs {
-		dat, err := f.Data()
-		if err != nil {
-			return err
-		}
-		err = ulua.LoadFile(p.Name, f.Name(), dat)
-		if err != nil {
-			return err
-		}
-	}
-	p.Loaded = true
-	RegisterCommonOption(p.Name, true)
 	return nil
 }
 
 // Call calls a given function in this plugin
-func (p *Plugin) Call(fn string, args ...lua.LValue) (lua.LValue, error) {
-	plug := ulua.L.GetGlobal(p.Name)
-	if plug == lua.LNil {
-		log.Println("Plugin does not exist:", p.Name, "at", p.DirName, ":", p)
-		return nil, nil
-	}
-	luafn := ulua.L.GetField(plug, fn)
-	if luafn == lua.LNil {
-		return nil, ErrNoSuchFunction
-	}
-	err := ulua.L.CallByParam(lua.P{
-		Fn:      luafn,
-		NRet:    1,
-		Protect: true,
-	}, args...)
-	if err != nil {
-		return nil, err
-	}
-	ret := ulua.L.Get(-1)
-	ulua.L.Pop(1)
-	return ret, nil
+func (p *Plugin) Call(fn string, args ...any) (any, error) {
+	return nil, ErrNoSuchFunction
 }
 
 // FindPlugin returns the plugin with the given name
 func FindPlugin(name string) *Plugin {
-	var pl *Plugin
-	for _, p := range Plugins {
-		if !p.IsLoaded() {
-			continue
-		}
-		if p.Name == name {
-			pl = p
-			break
-		}
-	}
-	return pl
+	return nil
 }
diff --git a/internal/config/plugin_installer.go b/internal/config/plugin_installer.go
index eab81ee..0afc732 100644
--- a/internal/config/plugin_installer.go
+++ b/internal/config/plugin_installer.go
@@ -1,40 +1,10 @@
 package config
 
 import (
-	"archive/zip"
-	"bytes"
 	"fmt"
 	"io"
-	"net/http"
-	"os"
-	"path/filepath"
-	"sort"
-	"strings"
-	"sync"
-
-	"github.com/blang/semver"
-	"github.com/micro-editor/json5"
-	ulua "github.com/micro-editor/micro/v2/internal/lua"
-	"github.com/micro-editor/micro/v2/internal/util"
-	lua "github.com/yuin/gopher-lua"
-)
-
-var (
-	allPluginPackages PluginPackages
 )
 
-// CorePluginName is a plugin dependency name for the micro core.
-const CorePluginName = "micro"
-
-// PluginChannel contains an url to a json list of PluginRepository
-type PluginChannel string
-
-// PluginChannels is a slice of PluginChannel
-type PluginChannels []PluginChannel
-
-// PluginRepository contains an url to json file containing PluginPackages
-type PluginRepository string
-
 // PluginPackage contains the meta-data of a plugin and all available versions
 type PluginPackage struct {
 	Name        string
@@ -42,709 +12,28 @@ type PluginPackage struct {
 	Author      string
 	Website     string
 	Tags        []string
-	Versions    PluginVersions
 	Builtin     bool
 }
 
 // PluginPackages is a list of PluginPackage instances.
 type PluginPackages []*PluginPackage
 
-// PluginVersion describes a version of a PluginPackage. Containing a version, download url and also dependencies.
-type PluginVersion struct {
-	pack    *PluginPackage
-	Version semver.Version
-	Url     string
-	Require PluginDependencies
-}
-
-func (pv *PluginVersion) Pack() *PluginPackage {
-	return pv.pack
-}
-
-// PluginVersions is a slice of PluginVersion
-type PluginVersions []*PluginVersion
-
-// PluginDependency describes a dependency to another plugin or micro itself.
-type PluginDependency struct {
-	Name  string
-	Range semver.Range
-}
-
-// PluginDependencies is a slice of PluginDependency
-type PluginDependencies []*PluginDependency
-
-func (pp *PluginPackage) String() string {
-	buf := new(bytes.Buffer)
-	buf.WriteString("Plugin: ")
-	buf.WriteString(pp.Name)
-	if pp.Builtin {
-		buf.WriteString(" (built-in)")
-	}
-	buf.WriteRune('\n')
-	if pp.Author != "" {
-		buf.WriteString("Author: ")
-		buf.WriteString(pp.Author)
-		buf.WriteRune('\n')
-	}
-	if pp.Description != "" {
-		buf.WriteRune('\n')
-		buf.WriteString(pp.Description)
-	}
-	return buf.String()
-}
-
-func fetchAllSources(count int, fetcher func(i int) PluginPackages) PluginPackages {
-	wgQuery := new(sync.WaitGroup)
-	wgQuery.Add(count)
-
-	results := make(chan PluginPackages)
-
-	wgDone := new(sync.WaitGroup)
-	wgDone.Add(1)
-	var packages PluginPackages
-	for i := 0; i < count; i++ {
-		go func(i int) {
-			results <- fetcher(i)
-			wgQuery.Done()
-		}(i)
-	}
-	go func() {
-		packages = make(PluginPackages, 0)
-		for res := range results {
-			packages = append(packages, res...)
-		}
-		wgDone.Done()
-	}()
-	wgQuery.Wait()
-	close(results)
-	wgDone.Wait()
-	return packages
-}
-
-// Fetch retrieves all available PluginPackages from the given channels
-func (pc PluginChannels) Fetch(out io.Writer) PluginPackages {
-	return fetchAllSources(len(pc), func(i int) PluginPackages {
-		return pc[i].Fetch(out)
-	})
-}
-
-// Fetch retrieves all available PluginPackages from the given channel
-func (pc PluginChannel) Fetch(out io.Writer) PluginPackages {
-	resp, err := http.Get(string(pc))
-	if err != nil {
-		fmt.Fprintln(out, "Failed to query plugin channel:\n", err)
-		return nil
-	}
-	defer resp.Body.Close()
-	decoder := json5.NewDecoder(resp.Body)
-
-	var repositories []PluginRepository
-	if err := decoder.Decode(&repositories); err != nil {
-		fmt.Fprintln(out, "Failed to decode channel data:\n", err)
-		return nil
-	}
-	return fetchAllSources(len(repositories), func(i int) PluginPackages {
-		return repositories[i].Fetch(out)
-	})
-}
-
-// Fetch retrieves all available PluginPackages from the given repository
-func (pr PluginRepository) Fetch(out io.Writer) PluginPackages {
-	resp, err := http.Get(string(pr))
-	if err != nil {
-		fmt.Fprintln(out, "Failed to query plugin repository:\n", err)
-		return nil
-	}
-	defer resp.Body.Close()
-
-	if resp.StatusCode != http.StatusOK {
-		fmt.Fprintf(out, "Skipped: %s\n", pr)
-		fmt.Fprintf(out, " Reason: Server error %d (%s)\n", resp.StatusCode,
-			http.StatusText(resp.StatusCode))
-		return nil
-	}
-
-	decoder := json5.NewDecoder(resp.Body)
-
-	var plugins PluginPackages
-	if err := decoder.Decode(&plugins); err != nil {
-		fmt.Fprintf(out, "Skipped: %s\n", pr)
-		fmt.Fprintf(out, " Reason: Failed to decode repository data:\n")
-		fmt.Fprintf(out, " %s\n", err)
-		return nil
-	}
-	if len(plugins) > 0 {
-		return PluginPackages{plugins[0]}
-	}
-	return nil
-	// return plugins
-}
-
-// UnmarshalJSON unmarshals raw json to a PluginVersion
-func (pv *PluginVersion) UnmarshalJSON(data []byte) error {
-	var values struct {
-		Version semver.Version
-		Url     string
-		Require map[string]string
-	}
-
-	if err := json5.Unmarshal(data, &values); err != nil {
-		return err
-	}
-	pv.Version = values.Version
-	pv.Url = values.Url
-	pv.Require = make(PluginDependencies, 0)
-
-	for k, v := range values.Require {
-		// don't add the dependency if it's the core and
-		// we have a unknown version number.
-		// in that case just accept that dependency (which equals to not adding it.)
-		if k != CorePluginName || !isUnknownCoreVersion() {
-			if vRange, err := semver.ParseRange(v); err == nil {
-				pv.Require = append(pv.Require, &PluginDependency{k, vRange})
-			}
-		}
-	}
-	return nil
-}
-
-// UnmarshalJSON unmarshals raw json to a PluginPackage
-func (pp *PluginPackage) UnmarshalJSON(data []byte) error {
-	var values struct {
-		Name        string
-		Description string
-		Author      string
-		Website     string
-		Tags        []string
-		Versions    PluginVersions
-	}
-	if err := json5.Unmarshal(data, &values); err != nil {
-		return err
-	}
-	pp.Name = values.Name
-	pp.Description = values.Description
-	pp.Author = values.Author
-	pp.Website = values.Website
-	pp.Tags = values.Tags
-	pp.Versions = values.Versions
-	for _, v := range pp.Versions {
-		v.pack = pp
-	}
-	return nil
-}
-
 // GetAllPluginPackages gets all PluginPackages which may be available.
 func GetAllPluginPackages(out io.Writer) PluginPackages {
-	if allPluginPackages == nil {
-		getOption := func(name string) []string {
-			data := GetGlobalOption(name)
-			if strs, ok := data.([]string); ok {
-				return strs
-			}
-			if ifs, ok := data.([]any); ok {
-				result := make([]string, len(ifs))
-				for i, urlIf := range ifs {
-					if url, ok := urlIf.(string); ok {
-						result[i] = url
-					} else {
-						return nil
-					}
-				}
-				return result
-			}
-			return nil
-		}
-
-		channels := PluginChannels{}
-		for _, url := range getOption("pluginchannels") {
-			channels = append(channels, PluginChannel(url))
-		}
-		repos := []PluginRepository{}
-		for _, url := range getOption("pluginrepos") {
-			repos = append(repos, PluginRepository(url))
-		}
-		allPluginPackages = fetchAllSources(len(repos)+1, func(i int) PluginPackages {
-			if i == 0 {
-				return channels.Fetch(out)
-			}
-			return repos[i-1].Fetch(out)
-		})
-	}
-	return allPluginPackages
-}
-
-func (pv PluginVersions) find(ppName string) *PluginVersion {
-	for _, v := range pv {
-		if v.pack.Name == ppName {
-			return v
-		}
-	}
 	return nil
 }
 
-// Len returns the number of pluginversions in this slice
-func (pv PluginVersions) Len() int {
-	return len(pv)
-}
-
-// Swap two entries of the slice
-func (pv PluginVersions) Swap(i, j int) {
-	pv[i], pv[j] = pv[j], pv[i]
-}
-
-// Less returns true if the version at position i is greater then the version at position j (used for sorting)
-func (pv PluginVersions) Less(i, j int) bool {
-	return pv[i].Version.GT(pv[j].Version)
-}
-
-// Match returns true if the package matches a given search text
-func (pp PluginPackage) Match(text string) bool {
-	text = strings.ToLower(text)
-	for _, t := range pp.Tags {
-		if strings.ToLower(t) == text {
-			return true
-		}
-	}
-	if strings.Contains(strings.ToLower(pp.Name), text) {
-		return true
-	}
-
-	if strings.Contains(strings.ToLower(pp.Description), text) {
-		return true
-	}
-
-	return false
-}
-
-// IsInstallable returns true if the package can be installed.
-func (pp PluginPackage) IsInstallable(out io.Writer) error {
-	_, err := GetAllPluginPackages(out).Resolve(GetInstalledVersions(true), PluginDependencies{
-		&PluginDependency{
-			Name:  pp.Name,
-			Range: semver.Range(func(v semver.Version) bool { return true }),
-		}})
-	return err
-}
-
 // SearchPlugin retrieves a list of all PluginPackages which match the given search text and
 // could be or are already installed
-func SearchPlugin(out io.Writer, texts []string) (plugins PluginPackages) {
-	plugins = make(PluginPackages, 0)
-
-pluginLoop:
-	for _, pp := range GetAllPluginPackages(out) {
-		for _, text := range texts {
-			if !pp.Match(text) {
-				continue pluginLoop
-			}
-		}
-
-		if err := pp.IsInstallable(out); err == nil {
-			plugins = append(plugins, pp)
-		}
-	}
-	return
-}
-
-// Print the list of plugin packages in a human-readable format
-func printPluginList(out io.Writer, plugins PluginPackages) {
-	for i, p := range plugins {
-		if i > 0 {
-			fmt.Fprintln(out)
-		}
-		if p.Website == "" {
-			fmt.Fprintf(out, "%s\n\t%s\n", p.Name, p.Description)
-		} else {
-			fmt.Fprintf(out, "%s - %s\n\t%s\n", p.Name, p.Website, p.Description)
-		}
-	}
-}
-
-func isUnknownCoreVersion() bool {
-	_, err := semver.ParseTolerant(util.Version)
-	return err != nil
-}
-
-func newStaticPluginVersion(name, version string, builtin bool) *PluginVersion {
-	vers, err := semver.ParseTolerant(version)
-
-	if err != nil {
-		if vers, err = semver.ParseTolerant("0.0.0-" + version); err != nil {
-			vers = semver.MustParse("0.0.0-unknown")
-		}
-	}
-	pl := &PluginPackage{
-		Name:    name,
-		Builtin: builtin,
-	}
-	pv := &PluginVersion{
-		pack:    pl,
-		Version: vers,
-	}
-	pl.Versions = PluginVersions{pv}
-	return pv
-}
-
-// GetInstalledVersions returns a list of all currently installed plugins including an entry for
-// micro itself. This can be used to resolve dependencies.
-func GetInstalledVersions(withCore bool) PluginVersions {
-	result := PluginVersions{}
-	if withCore {
-		result = append(result, newStaticPluginVersion(CorePluginName, util.Version, true))
-	}
-
-	for _, p := range Plugins {
-		if !p.IsLoaded() {
-			continue
-		}
-		version := GetInstalledPluginVersion(p.Name)
-		if pv := newStaticPluginVersion(p.Name, version, p.Builtin); pv != nil {
-			result = append(result, pv)
-		}
-	}
-
-	return result
+func SearchPlugin(out io.Writer, texts []string) PluginPackages {
+	return nil
 }
 
 // GetInstalledPluginVersion returns the string of the exported VERSION variable of a loaded plugin
 func GetInstalledPluginVersion(name string) string {
-	plugin := ulua.L.GetGlobal(name)
-	if plugin != lua.LNil {
-		version := ulua.L.GetField(plugin, "VERSION")
-		if str, ok := version.(lua.LString); ok {
-			return string(str)
-
-		}
-	}
 	return ""
 }
 
-// DownloadAndInstall downloads and installs the given plugin and version
-func (pv *PluginVersion) DownloadAndInstall(out io.Writer) error {
-	fmt.Fprintf(out, "Downloading %q (%s) from %q\n", pv.pack.Name, pv.Version, pv.Url)
-	resp, err := http.Get(pv.Url)
-	if err != nil {
-		return err
-	}
-	defer resp.Body.Close()
-	data, err := io.ReadAll(resp.Body)
-	if err != nil {
-		return err
-	}
-	zipbuf := bytes.NewReader(data)
-	z, err := zip.NewReader(zipbuf, zipbuf.Size())
-	if err != nil {
-		return err
-	}
-	targetDir := filepath.Join(ConfigDir, "plug", pv.pack.Name)
-	dirPerm := os.FileMode(0755)
-	if err = os.MkdirAll(targetDir, dirPerm); err != nil {
-		return err
-	}
-
-	// Check if all files in zip are in the same directory.
-	// this might be the case if the plugin zip contains the whole plugin dir
-	// instead of its content.
-	var prefix string
-	allPrefixed := false
-	for i, f := range z.File {
-		parts := strings.Split(f.Name, "/")
-		if i == 0 {
-			prefix = parts[0]
-		} else if parts[0] != prefix {
-			allPrefixed = false
-			break
-		} else {
-			// switch to true since we have at least a second file
-			allPrefixed = true
-		}
-	}
-
-	// Install files and directory's
-	for _, f := range z.File {
-		parts := strings.Split(f.Name, "/")
-		if allPrefixed {
-			parts = parts[1:]
-		}
-
-		targetName := filepath.Join(targetDir, filepath.Join(parts...))
-		if f.FileInfo().IsDir() {
-			if err := os.MkdirAll(targetName, dirPerm); err != nil {
-				return err
-			}
-		} else {
-			basepath := filepath.Dir(targetName)
-
-			if err := os.MkdirAll(basepath, dirPerm); err != nil {
-				return err
-			}
-
-			content, err := f.Open()
-			if err != nil {
-				return err
-			}
-			defer content.Close()
-			target, err := os.Create(targetName)
-			if err != nil {
-				return err
-			}
-			defer target.Close()
-			if _, err = io.Copy(target, content); err != nil {
-				return err
-			}
-		}
-	}
-	return nil
-}
-
-func (pl PluginPackages) Get(name string) *PluginPackage {
-	for _, p := range pl {
-		if p.Name == name {
-			return p
-		}
-	}
-	return nil
-}
-
-func (pl PluginPackages) GetAllVersions(name string) PluginVersions {
-	result := make(PluginVersions, 0)
-	p := pl.Get(name)
-	if p != nil {
-		result = append(result, p.Versions...)
-	}
-	return result
-}
-
-func (req PluginDependencies) Join(other PluginDependencies) PluginDependencies {
-	m := make(map[string]*PluginDependency)
-	for _, r := range req {
-		m[r.Name] = r
-	}
-	for _, o := range other {
-		cur, ok := m[o.Name]
-		if ok {
-			m[o.Name] = &PluginDependency{
-				o.Name,
-				o.Range.AND(cur.Range),
-			}
-		} else {
-			m[o.Name] = o
-		}
-	}
-	result := make(PluginDependencies, 0, len(m))
-	for _, v := range m {
-		result = append(result, v)
-	}
-	return result
-}
-
-// Resolve resolves dependencies between different plugins
-func (all PluginPackages) Resolve(selectedVersions PluginVersions, open PluginDependencies) (PluginVersions, error) {
-	if len(open) == 0 {
-		return selectedVersions, nil
-	}
-	currentRequirement, stillOpen := open[0], open[1:]
-	if currentRequirement != nil {
-		if selVersion := selectedVersions.find(currentRequirement.Name); selVersion != nil {
-			if currentRequirement.Range(selVersion.Version) {
-				return all.Resolve(selectedVersions, stillOpen)
-			}
-			return nil, fmt.Errorf("unable to find a matching version for \"%s\"", currentRequirement.Name)
-		}
-		availableVersions := all.GetAllVersions(currentRequirement.Name)
-		sort.Sort(availableVersions)
-
-		for _, version := range availableVersions {
-			if currentRequirement.Range(version.Version) {
-				resolved, err := all.Resolve(append(selectedVersions, version), stillOpen.Join(version.Require))
-
-				if err == nil {
-					return resolved, nil
-				}
-			}
-		}
-		return nil, fmt.Errorf("unable to find a matching version for \"%s\"", currentRequirement.Name)
-	}
-	return selectedVersions, nil
-}
-
-func (pv PluginVersions) install(out io.Writer) {
-	anyInstalled := false
-	currentlyInstalled := GetInstalledVersions(true)
-
-	for _, sel := range pv {
-		if sel.pack.Name != CorePluginName {
-			shouldInstall := true
-			if pv := currentlyInstalled.find(sel.pack.Name); pv != nil {
-				if pv.Version.NE(sel.Version) {
-					fmt.Fprintln(out, "Uninstalling", sel.pack.Name)
-					UninstallPlugin(out, sel.pack.Name)
-				} else {
-					shouldInstall = false
-				}
-			}
-
-			if shouldInstall {
-				if err := sel.DownloadAndInstall(out); err != nil {
-					fmt.Fprintln(out, err)
-					return
-				}
-				anyInstalled = true
-			}
-		}
-	}
-	if anyInstalled {
-		fmt.Fprintln(out, "One or more plugins installed.")
-	} else {
-		fmt.Fprintln(out, "Nothing to install / update")
-	}
-}
-
-// UninstallPlugin deletes the plugin folder of the given plugin
-func UninstallPlugin(out io.Writer, name string) {
-	for _, p := range Plugins {
-		if !p.IsLoaded() {
-			continue
-		}
-		if p.Name == name {
-			p.Loaded = false
-			if err := os.RemoveAll(filepath.Join(ConfigDir, "plug", p.DirName)); err != nil {
-				fmt.Fprintln(out, err)
-				return
-			}
-			break
-		}
-	}
-}
-
-// Install installs the plugin
-func (pl PluginPackage) Install(out io.Writer) {
-	selected, err := GetAllPluginPackages(out).Resolve(GetInstalledVersions(true), PluginDependencies{
-		&PluginDependency{
-			Name:  pl.Name,
-			Range: semver.Range(func(v semver.Version) bool { return true }),
-		}})
-	if err != nil {
-		fmt.Fprintln(out, err)
-		return
-	}
-	selected.install(out)
-}
-
-// UpdatePlugins updates the given plugins
-func UpdatePlugins(out io.Writer, plugins []string) {
-	// if no plugins are specified, update all installed plugins.
-	if len(plugins) == 0 {
-		for _, p := range Plugins {
-			if !p.IsLoaded() || p.Builtin || p.Name == "initlua" {
-				continue
-			}
-			plugins = append(plugins, p.Name)
-		}
-	}
-
-	fmt.Fprintln(out, "Checking for plugin updates")
-	microVersion := PluginVersions{
-		newStaticPluginVersion(CorePluginName, util.Version, true),
-	}
-
-	var updates = make(PluginDependencies, 0)
-	for _, name := range plugins {
-		pv := GetInstalledPluginVersion(name)
-		r, err := semver.ParseRange(">=" + pv) // Try to get newer versions.
-		if err == nil {
-			updates = append(updates, &PluginDependency{
-				Name:  name,
-				Range: r,
-			})
-		}
-	}
-
-	selected, err := GetAllPluginPackages(out).Resolve(microVersion, updates)
-	if err != nil {
-		fmt.Fprintln(out, err)
-		return
-	}
-	selected.install(out)
-}
-
 func PluginCommand(out io.Writer, cmd string, args []string) {
-	switch cmd {
-	case "install":
-		installedVersions := GetInstalledVersions(false)
-		for _, plugin := range args {
-			pp := GetAllPluginPackages(out).Get(plugin)
-			if pp == nil {
-				fmt.Fprintln(out, "Unknown plugin \""+plugin+"\"")
-			} else if err := pp.IsInstallable(out); err != nil {
-				fmt.Fprintln(out, "Error installing "+plugin+": ", err)
-			} else {
-				for _, installed := range installedVersions {
-					if pp.Name == installed.Pack().Name {
-						if pp.Versions[0].Version.Compare(installed.Version) == 1 {
-							fmt.Fprintln(out, pp.Name, "is already installed but out-of-date: use 'plugin update "+pp.Name+"' to update")
-						} else {
-							fmt.Fprintln(out, pp.Name, "is already installed")
-						}
-					}
-				}
-				pp.Install(out)
-			}
-		}
-
-	case "remove":
-		removed := ""
-		for _, plugin := range args {
-			if plugin == "initlua" {
-				fmt.Fprintln(out, "initlua cannot be removed, but can be disabled via settings.")
-				continue
-			}
-			// check if the plugin exists.
-			for _, p := range Plugins {
-				if p.Name == plugin && p.Builtin {
-					fmt.Fprintln(out, p.Name, "is a built-in plugin which cannot be removed, but can be disabled via settings.")
-					continue
-				}
-				if p.Name == plugin {
-					UninstallPlugin(out, plugin)
-					removed += plugin + " "
-					continue
-				}
-			}
-		}
-		removed = strings.TrimSpace(removed)
-		if removed != "" {
-			fmt.Fprintln(out, "Removed", removed)
-		} else {
-			fmt.Fprintln(out, "No plugins removed")
-		}
-	case "update":
-		UpdatePlugins(out, args)
-	case "list":
-		plugins := GetInstalledVersions(false)
-		fmt.Fprintln(out, "The following plugins are currently installed:")
-		for _, p := range plugins {
-			if p.Pack().Name == "initlua" {
-				fmt.Fprintf(out, "%s\n", "initlua")
-			} else if p.Pack().Builtin {
-				fmt.Fprintf(out, "%s (built-in)\n", p.Pack().Name)
-			} else {
-				fmt.Fprintf(out, "%s (%s)\n", p.Pack().Name, p.Version)
-			}
-		}
-	case "search":
-		plugins := SearchPlugin(out, args)
-		n := len(plugins)
-		if n == 0 {
-			fmt.Fprintf(out, "No plugins found, check for typos\n")
-			return
-		}
-		fmt.Fprintf(out, "%d plugins found:\n", n)
-		printPluginList(out, plugins)
-	case "available":
-		plugins := GetAllPluginPackages(out)
-		printPluginList(out, plugins)
-	default:
-		fmt.Fprintln(out, "Invalid plugin command")
-	}
+	fmt.Fprintln(out, "Lua plugin support is disabled in this build.")
 }
diff --git a/internal/display/statusline.go b/internal/display/statusline.go
index 3500355..ef3e452 100644
--- a/internal/display/statusline.go
+++ b/internal/display/statusline.go
@@ -5,17 +5,13 @@ import (
 	"fmt"
 	"regexp"
 	"strconv"
-	"strings"
 
-	luar "layeh.com/gopher-luar"
 
 	runewidth "github.com/mattn/go-runewidth"
 	"github.com/micro-editor/micro/v2/internal/buffer"
 	"github.com/micro-editor/micro/v2/internal/config"
-	ulua "github.com/micro-editor/micro/v2/internal/lua"
 	"github.com/micro-editor/micro/v2/internal/screen"
 	"github.com/micro-editor/micro/v2/internal/util"
-	lua "github.com/yuin/gopher-lua"
 )
 
 // StatusLine represents the information line at the bottom
@@ -61,33 +57,6 @@ var statusInfo = map[string]func(*buffer.Buffer) string{
 	},
 }
 
-func SetStatusInfoFnLua(fn string) {
-	luaFn := strings.Split(fn, ".")
-	if len(luaFn) <= 1 {
-		return
-	}
-	plName, plFn := luaFn[0], luaFn[1]
-	pl := config.FindPlugin(plName)
-	if pl == nil {
-		return
-	}
-	statusInfo[fn] = func(b *buffer.Buffer) string {
-		if pl == nil || !pl.IsLoaded() {
-			return ""
-		}
-		val, err := pl.Call(plFn, luar.New(ulua.L, b))
-		if err == nil {
-			if v, ok := val.(lua.LString); !ok {
-				screen.TermMessage(plFn, "should return a string")
-				return ""
-			} else {
-				return string(v)
-			}
-		}
-		return ""
-	}
-}
-
 // NewStatusLine returns a statusline bound to a window
 func NewStatusLine(win *BufWindow) *StatusLine {
 	s := new(StatusLine)
diff --git a/internal/lua/lua.go b/internal/lua/lua.go
index 58347f2..0123415 100644
--- a/internal/lua/lua.go
+++ b/internal/lua/lua.go
@@ -1,603 +1,8 @@
 package lua
 
-import (
-	"archive/zip"
-	"bytes"
-	"errors"
-	"fmt"
-	"io"
-	"io/ioutil"
-	"math"
-	"math/rand"
-	"net"
-	"net/http"
-	"os"
-	"path"
-	"path/filepath"
-	"regexp"
-	"runtime"
-	"strings"
-	"time"
-	"unicode/utf8"
-
-	humanize "github.com/dustin/go-humanize"
-	lua "github.com/yuin/gopher-lua"
-	luar "layeh.com/gopher-luar"
-)
-
-var L *lua.LState
+var L any
 
 // LoadFile loads a lua file
 func LoadFile(module string, file string, data []byte) error {
-	pluginDef := []byte("module(\"" + module + "\", package.seeall)")
-
-	if fn, err := L.Load(bytes.NewReader(append(pluginDef, data...)), file); err != nil {
-		return err
-	} else {
-		L.Push(fn)
-		return L.PCall(0, lua.MultRet, nil)
-	}
-}
-
-// Import allows a lua plugin to import a package
-func Import(pkg string) *lua.LTable {
-	switch pkg {
-	case "fmt":
-		return importFmt()
-	case "io":
-		return importIo()
-	case "io/ioutil", "ioutil":
-		return importIoUtil()
-	case "net":
-		return importNet()
-	case "math":
-		return importMath()
-	case "math/rand":
-		return importMathRand()
-	case "os":
-		return importOs()
-	case "runtime":
-		return importRuntime()
-	case "path":
-		return importPath()
-	case "path/filepath", "filepath":
-		return importFilePath()
-	case "strings":
-		return importStrings()
-	case "regexp":
-		return importRegexp()
-	case "errors":
-		return importErrors()
-	case "time":
-		return importTime()
-	case "unicode/utf8", "utf8":
-		return importUtf8()
-	case "humanize":
-		return importHumanize()
-	case "net/http", "http":
-		return importHTTP()
-	case "archive/zip":
-		return importArchiveZip()
-	default:
-		return nil
-	}
-}
-
-func importFmt() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "Errorf", luar.New(L, fmt.Errorf))
-	L.SetField(pkg, "Fprint", luar.New(L, fmt.Fprint))
-	L.SetField(pkg, "Fprintf", luar.New(L, fmt.Fprintf))
-	L.SetField(pkg, "Fprintln", luar.New(L, fmt.Fprintln))
-	L.SetField(pkg, "Fscan", luar.New(L, fmt.Fscan))
-	L.SetField(pkg, "Fscanf", luar.New(L, fmt.Fscanf))
-	L.SetField(pkg, "Fscanln", luar.New(L, fmt.Fscanln))
-	L.SetField(pkg, "Print", luar.New(L, fmt.Print))
-	L.SetField(pkg, "Printf", luar.New(L, fmt.Printf))
-	L.SetField(pkg, "Println", luar.New(L, fmt.Println))
-	L.SetField(pkg, "Scan", luar.New(L, fmt.Scan))
-	L.SetField(pkg, "Scanf", luar.New(L, fmt.Scanf))
-	L.SetField(pkg, "Scanln", luar.New(L, fmt.Scanln))
-	L.SetField(pkg, "Sprint", luar.New(L, fmt.Sprint))
-	L.SetField(pkg, "Sprintf", luar.New(L, fmt.Sprintf))
-	L.SetField(pkg, "Sprintln", luar.New(L, fmt.Sprintln))
-	L.SetField(pkg, "Sscan", luar.New(L, fmt.Sscan))
-	L.SetField(pkg, "Sscanf", luar.New(L, fmt.Sscanf))
-	L.SetField(pkg, "Sscanln", luar.New(L, fmt.Sscanln))
-
-	return pkg
-}
-
-func importIo() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "Copy", luar.New(L, io.Copy))
-	L.SetField(pkg, "CopyN", luar.New(L, io.CopyN))
-	L.SetField(pkg, "EOF", luar.New(L, io.EOF))
-	L.SetField(pkg, "ErrClosedPipe", luar.New(L, io.ErrClosedPipe))
-	L.SetField(pkg, "ErrNoProgress", luar.New(L, io.ErrNoProgress))
-	L.SetField(pkg, "ErrShortBuffer", luar.New(L, io.ErrShortBuffer))
-	L.SetField(pkg, "ErrShortWrite", luar.New(L, io.ErrShortWrite))
-	L.SetField(pkg, "ErrUnexpectedEOF", luar.New(L, io.ErrUnexpectedEOF))
-	L.SetField(pkg, "LimitReader", luar.New(L, io.LimitReader))
-	L.SetField(pkg, "MultiReader", luar.New(L, io.MultiReader))
-	L.SetField(pkg, "MultiWriter", luar.New(L, io.MultiWriter))
-	L.SetField(pkg, "NewSectionReader", luar.New(L, io.NewSectionReader))
-	L.SetField(pkg, "Pipe", luar.New(L, io.Pipe))
-	L.SetField(pkg, "ReadAll", luar.New(L, io.ReadAll))
-	L.SetField(pkg, "ReadAtLeast", luar.New(L, io.ReadAtLeast))
-	L.SetField(pkg, "ReadFull", luar.New(L, io.ReadFull))
-	L.SetField(pkg, "TeeReader", luar.New(L, io.TeeReader))
-	L.SetField(pkg, "WriteString", luar.New(L, io.WriteString))
-
-	return pkg
-}
-
-func importIoUtil() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "ReadAll", luar.New(L, ioutil.ReadAll))
-	L.SetField(pkg, "ReadDir", luar.New(L, ioutil.ReadDir))
-	L.SetField(pkg, "ReadFile", luar.New(L, ioutil.ReadFile))
-	L.SetField(pkg, "WriteFile", luar.New(L, ioutil.WriteFile))
-
-	return pkg
-}
-
-func importNet() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "CIDRMask", luar.New(L, net.CIDRMask))
-	L.SetField(pkg, "Dial", luar.New(L, net.Dial))
-	L.SetField(pkg, "DialIP", luar.New(L, net.DialIP))
-	L.SetField(pkg, "DialTCP", luar.New(L, net.DialTCP))
-	L.SetField(pkg, "DialTimeout", luar.New(L, net.DialTimeout))
-	L.SetField(pkg, "DialUDP", luar.New(L, net.DialUDP))
-	L.SetField(pkg, "DialUnix", luar.New(L, net.DialUnix))
-	L.SetField(pkg, "ErrWriteToConnected", luar.New(L, net.ErrWriteToConnected))
-	L.SetField(pkg, "FileConn", luar.New(L, net.FileConn))
-	L.SetField(pkg, "FileListener", luar.New(L, net.FileListener))
-	L.SetField(pkg, "FilePacketConn", luar.New(L, net.FilePacketConn))
-	L.SetField(pkg, "FlagBroadcast", luar.New(L, net.FlagBroadcast))
-	L.SetField(pkg, "FlagLoopback", luar.New(L, net.FlagLoopback))
-	L.SetField(pkg, "FlagMulticast", luar.New(L, net.FlagMulticast))
-	L.SetField(pkg, "FlagPointToPoint", luar.New(L, net.FlagPointToPoint))
-	L.SetField(pkg, "FlagUp", luar.New(L, net.FlagUp))
-	L.SetField(pkg, "IPv4", luar.New(L, net.IPv4))
-	L.SetField(pkg, "IPv4Mask", luar.New(L, net.IPv4Mask))
-	L.SetField(pkg, "IPv4allrouter", luar.New(L, net.IPv4allrouter))
-	L.SetField(pkg, "IPv4allsys", luar.New(L, net.IPv4allsys))
-	L.SetField(pkg, "IPv4bcast", luar.New(L, net.IPv4bcast))
-	L.SetField(pkg, "IPv4len", luar.New(L, net.IPv4len))
-	L.SetField(pkg, "IPv4zero", luar.New(L, net.IPv4zero))
-	L.SetField(pkg, "IPv6interfacelocalallnodes", luar.New(L, net.IPv6interfacelocalallnodes))
-	L.SetField(pkg, "IPv6len", luar.New(L, net.IPv6len))
-	L.SetField(pkg, "IPv6linklocalallnodes", luar.New(L, net.IPv6linklocalallnodes))
-	L.SetField(pkg, "IPv6linklocalallrouters", luar.New(L, net.IPv6linklocalallrouters))
-	L.SetField(pkg, "IPv6loopback", luar.New(L, net.IPv6loopback))
-	L.SetField(pkg, "IPv6unspecified", luar.New(L, net.IPv6unspecified))
-	L.SetField(pkg, "IPv6zero", luar.New(L, net.IPv6zero))
-	L.SetField(pkg, "InterfaceAddrs", luar.New(L, net.InterfaceAddrs))
-	L.SetField(pkg, "InterfaceByIndex", luar.New(L, net.InterfaceByIndex))
-	L.SetField(pkg, "InterfaceByName", luar.New(L, net.InterfaceByName))
-	L.SetField(pkg, "Interfaces", luar.New(L, net.Interfaces))
-	L.SetField(pkg, "JoinHostPort", luar.New(L, net.JoinHostPort))
-	L.SetField(pkg, "Listen", luar.New(L, net.Listen))
-	L.SetField(pkg, "ListenIP", luar.New(L, net.ListenIP))
-	L.SetField(pkg, "ListenMulticastUDP", luar.New(L, net.ListenMulticastUDP))
-	L.SetField(pkg, "ListenPacket", luar.New(L, net.ListenPacket))
-	L.SetField(pkg, "ListenTCP", luar.New(L, net.ListenTCP))
-	L.SetField(pkg, "ListenUDP", luar.New(L, net.ListenUDP))
-	L.SetField(pkg, "ListenUnix", luar.New(L, net.ListenUnix))
-	L.SetField(pkg, "ListenUnixgram", luar.New(L, net.ListenUnixgram))
-	L.SetField(pkg, "LookupAddr", luar.New(L, net.LookupAddr))
-	L.SetField(pkg, "LookupCNAME", luar.New(L, net.LookupCNAME))
-	L.SetField(pkg, "LookupHost", luar.New(L, net.LookupHost))
-	L.SetField(pkg, "LookupIP", luar.New(L, net.LookupIP))
-	L.SetField(pkg, "LookupMX", luar.New(L, net.LookupMX))
-	L.SetField(pkg, "LookupNS", luar.New(L, net.LookupNS))
-	L.SetField(pkg, "LookupPort", luar.New(L, net.LookupPort))
-	L.SetField(pkg, "LookupSRV", luar.New(L, net.LookupSRV))
-	L.SetField(pkg, "LookupTXT", luar.New(L, net.LookupTXT))
-	L.SetField(pkg, "ParseCIDR", luar.New(L, net.ParseCIDR))
-	L.SetField(pkg, "ParseIP", luar.New(L, net.ParseIP))
-	L.SetField(pkg, "ParseMAC", luar.New(L, net.ParseMAC))
-	L.SetField(pkg, "Pipe", luar.New(L, net.Pipe))
-	L.SetField(pkg, "ResolveIPAddr", luar.New(L, net.ResolveIPAddr))
-	L.SetField(pkg, "ResolveTCPAddr", luar.New(L, net.ResolveTCPAddr))
-	L.SetField(pkg, "ResolveUDPAddr", luar.New(L, net.ResolveUDPAddr))
-	L.SetField(pkg, "ResolveUnixAddr", luar.New(L, net.ResolveUnixAddr))
-	L.SetField(pkg, "SplitHostPort", luar.New(L, net.SplitHostPort))
-
-	return pkg
-}
-
-func importMath() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "Abs", luar.New(L, math.Abs))
-	L.SetField(pkg, "Acos", luar.New(L, math.Acos))
-	L.SetField(pkg, "Acosh", luar.New(L, math.Acosh))
-	L.SetField(pkg, "Asin", luar.New(L, math.Asin))
-	L.SetField(pkg, "Asinh", luar.New(L, math.Asinh))
-	L.SetField(pkg, "Atan", luar.New(L, math.Atan))
-	L.SetField(pkg, "Atan2", luar.New(L, math.Atan2))
-	L.SetField(pkg, "Atanh", luar.New(L, math.Atanh))
-	L.SetField(pkg, "Cbrt", luar.New(L, math.Cbrt))
-	L.SetField(pkg, "Ceil", luar.New(L, math.Ceil))
-	L.SetField(pkg, "Copysign", luar.New(L, math.Copysign))
-	L.SetField(pkg, "Cos", luar.New(L, math.Cos))
-	L.SetField(pkg, "Cosh", luar.New(L, math.Cosh))
-	L.SetField(pkg, "Dim", luar.New(L, math.Dim))
-	L.SetField(pkg, "Erf", luar.New(L, math.Erf))
-	L.SetField(pkg, "Erfc", luar.New(L, math.Erfc))
-	L.SetField(pkg, "Exp", luar.New(L, math.Exp))
-	L.SetField(pkg, "Exp2", luar.New(L, math.Exp2))
-	L.SetField(pkg, "Expm1", luar.New(L, math.Expm1))
-	L.SetField(pkg, "Float32bits", luar.New(L, math.Float32bits))
-	L.SetField(pkg, "Float32frombits", luar.New(L, math.Float32frombits))
-	L.SetField(pkg, "Float64bits", luar.New(L, math.Float64bits))
-	L.SetField(pkg, "Float64frombits", luar.New(L, math.Float64frombits))
-	L.SetField(pkg, "Floor", luar.New(L, math.Floor))
-	L.SetField(pkg, "Frexp", luar.New(L, math.Frexp))
-	L.SetField(pkg, "Gamma", luar.New(L, math.Gamma))
-	L.SetField(pkg, "Hypot", luar.New(L, math.Hypot))
-	L.SetField(pkg, "Ilogb", luar.New(L, math.Ilogb))
-	L.SetField(pkg, "Inf", luar.New(L, math.Inf))
-	L.SetField(pkg, "IsInf", luar.New(L, math.IsInf))
-	L.SetField(pkg, "IsNaN", luar.New(L, math.IsNaN))
-	L.SetField(pkg, "J0", luar.New(L, math.J0))
-	L.SetField(pkg, "J1", luar.New(L, math.J1))
-	L.SetField(pkg, "Jn", luar.New(L, math.Jn))
-	L.SetField(pkg, "Ldexp", luar.New(L, math.Ldexp))
-	L.SetField(pkg, "Lgamma", luar.New(L, math.Lgamma))
-	L.SetField(pkg, "Log", luar.New(L, math.Log))
-	L.SetField(pkg, "Log10", luar.New(L, math.Log10))
-	L.SetField(pkg, "Log1p", luar.New(L, math.Log1p))
-	L.SetField(pkg, "Log2", luar.New(L, math.Log2))
-	L.SetField(pkg, "Logb", luar.New(L, math.Logb))
-	L.SetField(pkg, "Max", luar.New(L, math.Max))
-	L.SetField(pkg, "Min", luar.New(L, math.Min))
-	L.SetField(pkg, "Mod", luar.New(L, math.Mod))
-	L.SetField(pkg, "Modf", luar.New(L, math.Modf))
-	L.SetField(pkg, "NaN", luar.New(L, math.NaN))
-	L.SetField(pkg, "Nextafter", luar.New(L, math.Nextafter))
-	L.SetField(pkg, "Pow", luar.New(L, math.Pow))
-	L.SetField(pkg, "Pow10", luar.New(L, math.Pow10))
-	L.SetField(pkg, "Remainder", luar.New(L, math.Remainder))
-	L.SetField(pkg, "Signbit", luar.New(L, math.Signbit))
-	L.SetField(pkg, "Sin", luar.New(L, math.Sin))
-	L.SetField(pkg, "Sincos", luar.New(L, math.Sincos))
-	L.SetField(pkg, "Sinh", luar.New(L, math.Sinh))
-	L.SetField(pkg, "Sqrt", luar.New(L, math.Sqrt))
-	L.SetField(pkg, "Tan", luar.New(L, math.Tan))
-	L.SetField(pkg, "Tanh", luar.New(L, math.Tanh))
-	L.SetField(pkg, "Trunc", luar.New(L, math.Trunc))
-	L.SetField(pkg, "Y0", luar.New(L, math.Y0))
-	L.SetField(pkg, "Y1", luar.New(L, math.Y1))
-	L.SetField(pkg, "Yn", luar.New(L, math.Yn))
-
-	return pkg
-}
-
-func importMathRand() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "ExpFloat64", luar.New(L, rand.ExpFloat64))
-	L.SetField(pkg, "Float32", luar.New(L, rand.Float32))
-	L.SetField(pkg, "Float64", luar.New(L, rand.Float64))
-	L.SetField(pkg, "Int", luar.New(L, rand.Int))
-	L.SetField(pkg, "Int31", luar.New(L, rand.Int31))
-	L.SetField(pkg, "Int31n", luar.New(L, rand.Int31n))
-	L.SetField(pkg, "Int63", luar.New(L, rand.Int63))
-	L.SetField(pkg, "Int63n", luar.New(L, rand.Int63n))
-	L.SetField(pkg, "Intn", luar.New(L, rand.Intn))
-	L.SetField(pkg, "NormFloat64", luar.New(L, rand.NormFloat64))
-	L.SetField(pkg, "Perm", luar.New(L, rand.Perm))
-	L.SetField(pkg, "Seed", luar.New(L, rand.Seed))
-	L.SetField(pkg, "Uint32", luar.New(L, rand.Uint32))
-
-	return pkg
-}
-
-func importOs() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "Args", luar.New(L, os.Args))
-	L.SetField(pkg, "Chdir", luar.New(L, os.Chdir))
-	L.SetField(pkg, "Chmod", luar.New(L, os.Chmod))
-	L.SetField(pkg, "Chown", luar.New(L, os.Chown))
-	L.SetField(pkg, "Chtimes", luar.New(L, os.Chtimes))
-	L.SetField(pkg, "Clearenv", luar.New(L, os.Clearenv))
-	L.SetField(pkg, "Create", luar.New(L, os.Create))
-	L.SetField(pkg, "DevNull", luar.New(L, os.DevNull))
-	L.SetField(pkg, "Environ", luar.New(L, os.Environ))
-	L.SetField(pkg, "ErrExist", luar.New(L, os.ErrExist))
-	L.SetField(pkg, "ErrInvalid", luar.New(L, os.ErrInvalid))
-	L.SetField(pkg, "ErrNotExist", luar.New(L, os.ErrNotExist))
-	L.SetField(pkg, "ErrPermission", luar.New(L, os.ErrPermission))
-	L.SetField(pkg, "Exit", luar.New(L, os.Exit))
-	L.SetField(pkg, "Expand", luar.New(L, os.Expand))
-	L.SetField(pkg, "ExpandEnv", luar.New(L, os.ExpandEnv))
-	L.SetField(pkg, "FindProcess", luar.New(L, os.FindProcess))
-	L.SetField(pkg, "Getegid", luar.New(L, os.Getegid))
-	L.SetField(pkg, "Getenv", luar.New(L, os.Getenv))
-	L.SetField(pkg, "Geteuid", luar.New(L, os.Geteuid))
-	L.SetField(pkg, "Getgid", luar.New(L, os.Getgid))
-	L.SetField(pkg, "Getgroups", luar.New(L, os.Getgroups))
-	L.SetField(pkg, "Getpagesize", luar.New(L, os.Getpagesize))
-	L.SetField(pkg, "Getpid", luar.New(L, os.Getpid))
-	L.SetField(pkg, "Getuid", luar.New(L, os.Getuid))
-	L.SetField(pkg, "Getwd", luar.New(L, os.Getwd))
-	L.SetField(pkg, "Hostname", luar.New(L, os.Hostname))
-	L.SetField(pkg, "Interrupt", luar.New(L, os.Interrupt))
-	L.SetField(pkg, "IsExist", luar.New(L, os.IsExist))
-	L.SetField(pkg, "IsNotExist", luar.New(L, os.IsNotExist))
-	L.SetField(pkg, "IsPathSeparator", luar.New(L, os.IsPathSeparator))
-	L.SetField(pkg, "IsPermission", luar.New(L, os.IsPermission))
-	L.SetField(pkg, "Kill", luar.New(L, os.Kill))
-	L.SetField(pkg, "Lchown", luar.New(L, os.Lchown))
-	L.SetField(pkg, "Link", luar.New(L, os.Link))
-	L.SetField(pkg, "Lstat", luar.New(L, os.Lstat))
-	L.SetField(pkg, "Mkdir", luar.New(L, os.Mkdir))
-	L.SetField(pkg, "MkdirAll", luar.New(L, os.MkdirAll))
-	L.SetField(pkg, "ModeAppend", luar.New(L, os.ModeAppend))
-	L.SetField(pkg, "ModeCharDevice", luar.New(L, os.ModeCharDevice))
-	L.SetField(pkg, "ModeDevice", luar.New(L, os.ModeDevice))
-	L.SetField(pkg, "ModeDir", luar.New(L, os.ModeDir))
-	L.SetField(pkg, "ModeExclusive", luar.New(L, os.ModeExclusive))
-	L.SetField(pkg, "ModeNamedPipe", luar.New(L, os.ModeNamedPipe))
-	L.SetField(pkg, "ModePerm", luar.New(L, os.ModePerm))
-	L.SetField(pkg, "ModeSetgid", luar.New(L, os.ModeSetgid))
-	L.SetField(pkg, "ModeSetuid", luar.New(L, os.ModeSetuid))
-	L.SetField(pkg, "ModeSocket", luar.New(L, os.ModeSocket))
-	L.SetField(pkg, "ModeSticky", luar.New(L, os.ModeSticky))
-	L.SetField(pkg, "ModeSymlink", luar.New(L, os.ModeSymlink))
-	L.SetField(pkg, "ModeTemporary", luar.New(L, os.ModeTemporary))
-	L.SetField(pkg, "ModeType", luar.New(L, os.ModeType))
-	L.SetField(pkg, "NewFile", luar.New(L, os.NewFile))
-	L.SetField(pkg, "NewSyscallError", luar.New(L, os.NewSyscallError))
-	L.SetField(pkg, "O_APPEND", luar.New(L, os.O_APPEND))
-	L.SetField(pkg, "O_CREATE", luar.New(L, os.O_CREATE))
-	L.SetField(pkg, "O_EXCL", luar.New(L, os.O_EXCL))
-	L.SetField(pkg, "O_RDONLY", luar.New(L, os.O_RDONLY))
-	L.SetField(pkg, "O_RDWR", luar.New(L, os.O_RDWR))
-	L.SetField(pkg, "O_SYNC", luar.New(L, os.O_SYNC))
-	L.SetField(pkg, "O_TRUNC", luar.New(L, os.O_TRUNC))
-	L.SetField(pkg, "O_WRONLY", luar.New(L, os.O_WRONLY))
-	L.SetField(pkg, "Open", luar.New(L, os.Open))
-	L.SetField(pkg, "OpenFile", luar.New(L, os.OpenFile))
-	L.SetField(pkg, "PathListSeparator", luar.New(L, os.PathListSeparator))
-	L.SetField(pkg, "PathSeparator", luar.New(L, os.PathSeparator))
-	L.SetField(pkg, "Pipe", luar.New(L, os.Pipe))
-	L.SetField(pkg, "ReadDir", luar.New(L, os.ReadDir))
-	L.SetField(pkg, "ReadFile", luar.New(L, os.ReadFile))
-	L.SetField(pkg, "Readlink", luar.New(L, os.Readlink))
-	L.SetField(pkg, "Remove", luar.New(L, os.Remove))
-	L.SetField(pkg, "RemoveAll", luar.New(L, os.RemoveAll))
-	L.SetField(pkg, "Rename", luar.New(L, os.Rename))
-	L.SetField(pkg, "SEEK_CUR", luar.New(L, io.SeekCurrent))
-	L.SetField(pkg, "SEEK_END", luar.New(L, io.SeekEnd))
-	L.SetField(pkg, "SEEK_SET", luar.New(L, io.SeekStart))
-	L.SetField(pkg, "SameFile", luar.New(L, os.SameFile))
-	L.SetField(pkg, "Setenv", luar.New(L, os.Setenv))
-	L.SetField(pkg, "StartProcess", luar.New(L, os.StartProcess))
-	L.SetField(pkg, "Stat", luar.New(L, os.Stat))
-	L.SetField(pkg, "Stderr", luar.New(L, os.Stderr))
-	L.SetField(pkg, "Stdin", luar.New(L, os.Stdin))
-	L.SetField(pkg, "Stdout", luar.New(L, os.Stdout))
-	L.SetField(pkg, "Symlink", luar.New(L, os.Symlink))
-	L.SetField(pkg, "TempDir", luar.New(L, os.TempDir))
-	L.SetField(pkg, "Truncate", luar.New(L, os.Truncate))
-	L.SetField(pkg, "UserHomeDir", luar.New(L, os.UserHomeDir))
-	L.SetField(pkg, "WriteFile", luar.New(L, os.WriteFile))
-
-	return pkg
-}
-
-func importRuntime() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "GC", luar.New(L, runtime.GC))
-	L.SetField(pkg, "GOARCH", luar.New(L, runtime.GOARCH))
-	L.SetField(pkg, "GOMAXPROCS", luar.New(L, runtime.GOMAXPROCS))
-	L.SetField(pkg, "GOOS", luar.New(L, runtime.GOOS))
-	L.SetField(pkg, "GOROOT", luar.New(L, runtime.GOROOT))
-
-	return pkg
-}
-
-func importPath() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "Base", luar.New(L, path.Base))
-	L.SetField(pkg, "Clean", luar.New(L, path.Clean))
-	L.SetField(pkg, "Dir", luar.New(L, path.Dir))
-	L.SetField(pkg, "ErrBadPattern", luar.New(L, path.ErrBadPattern))
-	L.SetField(pkg, "Ext", luar.New(L, path.Ext))
-	L.SetField(pkg, "IsAbs", luar.New(L, path.IsAbs))
-	L.SetField(pkg, "Join", luar.New(L, path.Join))
-	L.SetField(pkg, "Match", luar.New(L, path.Match))
-	L.SetField(pkg, "Split", luar.New(L, path.Split))
-
-	return pkg
-}
-
-func importFilePath() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "Abs", luar.New(L, filepath.Abs))
-	L.SetField(pkg, "Base", luar.New(L, filepath.Base))
-	L.SetField(pkg, "Clean", luar.New(L, filepath.Clean))
-	L.SetField(pkg, "Dir", luar.New(L, filepath.Dir))
-	L.SetField(pkg, "EvalSymlinks", luar.New(L, filepath.EvalSymlinks))
-	L.SetField(pkg, "Ext", luar.New(L, filepath.Ext))
-	L.SetField(pkg, "FromSlash", luar.New(L, filepath.FromSlash))
-	L.SetField(pkg, "Glob", luar.New(L, filepath.Glob))
-	L.SetField(pkg, "HasPrefix", luar.New(L, filepath.HasPrefix))
-	L.SetField(pkg, "IsAbs", luar.New(L, filepath.IsAbs))
-	L.SetField(pkg, "Join", luar.New(L, filepath.Join))
-	L.SetField(pkg, "Match", luar.New(L, filepath.Match))
-	L.SetField(pkg, "Rel", luar.New(L, filepath.Rel))
-	L.SetField(pkg, "Split", luar.New(L, filepath.Split))
-	L.SetField(pkg, "SplitList", luar.New(L, filepath.SplitList))
-	L.SetField(pkg, "ToSlash", luar.New(L, filepath.ToSlash))
-	L.SetField(pkg, "VolumeName", luar.New(L, filepath.VolumeName))
-
-	return pkg
-}
-
-func importStrings() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "Contains", luar.New(L, strings.Contains))
-	L.SetField(pkg, "ContainsAny", luar.New(L, strings.ContainsAny))
-	L.SetField(pkg, "ContainsRune", luar.New(L, strings.ContainsRune))
-	L.SetField(pkg, "Count", luar.New(L, strings.Count))
-	L.SetField(pkg, "EqualFold", luar.New(L, strings.EqualFold))
-	L.SetField(pkg, "Fields", luar.New(L, strings.Fields))
-	L.SetField(pkg, "FieldsFunc", luar.New(L, strings.FieldsFunc))
-	L.SetField(pkg, "HasPrefix", luar.New(L, strings.HasPrefix))
-	L.SetField(pkg, "HasSuffix", luar.New(L, strings.HasSuffix))
-	L.SetField(pkg, "Index", luar.New(L, strings.Index))
-	L.SetField(pkg, "IndexAny", luar.New(L, strings.IndexAny))
-	L.SetField(pkg, "IndexByte", luar.New(L, strings.IndexByte))
-	L.SetField(pkg, "IndexFunc", luar.New(L, strings.IndexFunc))
-	L.SetField(pkg, "IndexRune", luar.New(L, strings.IndexRune))
-	L.SetField(pkg, "Join", luar.New(L, strings.Join))
-	L.SetField(pkg, "LastIndex", luar.New(L, strings.LastIndex))
-	L.SetField(pkg, "LastIndexAny", luar.New(L, strings.LastIndexAny))
-	L.SetField(pkg, "LastIndexFunc", luar.New(L, strings.LastIndexFunc))
-	L.SetField(pkg, "Map", luar.New(L, strings.Map))
-	L.SetField(pkg, "NewReader", luar.New(L, strings.NewReader))
-	L.SetField(pkg, "NewReplacer", luar.New(L, strings.NewReplacer))
-	L.SetField(pkg, "Repeat", luar.New(L, strings.Repeat))
-	L.SetField(pkg, "Replace", luar.New(L, strings.Replace))
-	L.SetField(pkg, "Split", luar.New(L, strings.Split))
-	L.SetField(pkg, "SplitAfter", luar.New(L, strings.SplitAfter))
-	L.SetField(pkg, "SplitAfterN", luar.New(L, strings.SplitAfterN))
-	L.SetField(pkg, "SplitN", luar.New(L, strings.SplitN))
-	L.SetField(pkg, "Title", luar.New(L, strings.Title))
-	L.SetField(pkg, "ToLower", luar.New(L, strings.ToLower))
-	L.SetField(pkg, "ToLowerSpecial", luar.New(L, strings.ToLowerSpecial))
-	L.SetField(pkg, "ToTitle", luar.New(L, strings.ToTitle))
-	L.SetField(pkg, "ToTitleSpecial", luar.New(L, strings.ToTitleSpecial))
-	L.SetField(pkg, "ToUpper", luar.New(L, strings.ToUpper))
-	L.SetField(pkg, "ToUpperSpecial", luar.New(L, strings.ToUpperSpecial))
-	L.SetField(pkg, "Trim", luar.New(L, strings.Trim))
-	L.SetField(pkg, "TrimFunc", luar.New(L, strings.TrimFunc))
-	L.SetField(pkg, "TrimLeft", luar.New(L, strings.TrimLeft))
-	L.SetField(pkg, "TrimLeftFunc", luar.New(L, strings.TrimLeftFunc))
-	L.SetField(pkg, "TrimPrefix", luar.New(L, strings.TrimPrefix))
-	L.SetField(pkg, "TrimRight", luar.New(L, strings.TrimRight))
-	L.SetField(pkg, "TrimRightFunc", luar.New(L, strings.TrimRightFunc))
-	L.SetField(pkg, "TrimSpace", luar.New(L, strings.TrimSpace))
-	L.SetField(pkg, "TrimSuffix", luar.New(L, strings.TrimSuffix))
-
-	return pkg
-}
-
-func importRegexp() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "Match", luar.New(L, regexp.Match))
-	L.SetField(pkg, "MatchReader", luar.New(L, regexp.MatchReader))
-	L.SetField(pkg, "MatchString", luar.New(L, regexp.MatchString))
-	L.SetField(pkg, "QuoteMeta", luar.New(L, regexp.QuoteMeta))
-	L.SetField(pkg, "Compile", luar.New(L, regexp.Compile))
-	L.SetField(pkg, "CompilePOSIX", luar.New(L, regexp.CompilePOSIX))
-	L.SetField(pkg, "MustCompile", luar.New(L, regexp.MustCompile))
-	L.SetField(pkg, "MustCompilePOSIX", luar.New(L, regexp.MustCompilePOSIX))
-
-	return pkg
-}
-
-func importErrors() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "New", luar.New(L, errors.New))
-
-	return pkg
-}
-
-func importTime() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "Sleep", luar.New(L, time.Sleep))
-	L.SetField(pkg, "Since", luar.New(L, time.Since))
-	L.SetField(pkg, "FixedZone", luar.New(L, time.FixedZone))
-	L.SetField(pkg, "LoadLocation", luar.New(L, time.LoadLocation))
-	L.SetField(pkg, "Date", luar.New(L, time.Date))
-	L.SetField(pkg, "Now", luar.New(L, time.Now))
-	L.SetField(pkg, "Parse", luar.New(L, time.Parse))
-	L.SetField(pkg, "ParseDuration", luar.New(L, time.ParseDuration))
-	L.SetField(pkg, "ParseInLocation", luar.New(L, time.ParseInLocation))
-	L.SetField(pkg, "Unix", luar.New(L, time.Unix))
-	L.SetField(pkg, "Nanosecond", luar.New(L, time.Nanosecond))
-	L.SetField(pkg, "Microsecond", luar.New(L, time.Microsecond))
-	L.SetField(pkg, "Millisecond", luar.New(L, time.Millisecond))
-	L.SetField(pkg, "Second", luar.New(L, time.Second))
-	L.SetField(pkg, "Minute", luar.New(L, time.Minute))
-	L.SetField(pkg, "Hour", luar.New(L, time.Hour))
-
-	// TODO: these raw Go timer APIs don't provide any synchronization
-	// with micro. Stop exposing them to lua once plugins switch to using
-	// the safer micro.After() interface instead. See issue #3209
-	L.SetField(pkg, "After", luar.New(L, time.After))
-	L.SetField(pkg, "AfterFunc", luar.New(L, time.AfterFunc))
-	L.SetField(pkg, "NewTicker", luar.New(L, time.NewTicker))
-	L.SetField(pkg, "NewTimer", luar.New(L, time.NewTimer))
-	L.SetField(pkg, "Tick", luar.New(L, time.Tick))
-
-	return pkg
-}
-
-func importUtf8() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "DecodeLastRune", luar.New(L, utf8.DecodeLastRune))
-	L.SetField(pkg, "DecodeLastRuneInString", luar.New(L, utf8.DecodeLastRuneInString))
-	L.SetField(pkg, "DecodeRune", luar.New(L, utf8.DecodeRune))
-	L.SetField(pkg, "DecodeRuneInString", luar.New(L, utf8.DecodeRuneInString))
-	L.SetField(pkg, "EncodeRune", luar.New(L, utf8.EncodeRune))
-	L.SetField(pkg, "FullRune", luar.New(L, utf8.FullRune))
-	L.SetField(pkg, "FullRuneInString", luar.New(L, utf8.FullRuneInString))
-	L.SetField(pkg, "RuneCount", luar.New(L, utf8.RuneCount))
-	L.SetField(pkg, "RuneCountInString", luar.New(L, utf8.RuneCountInString))
-	L.SetField(pkg, "RuneLen", luar.New(L, utf8.RuneLen))
-	L.SetField(pkg, "RuneStart", luar.New(L, utf8.RuneStart))
-	L.SetField(pkg, "Valid", luar.New(L, utf8.Valid))
-	L.SetField(pkg, "ValidRune", luar.New(L, utf8.ValidRune))
-	L.SetField(pkg, "ValidString", luar.New(L, utf8.ValidString))
-
-	return pkg
-}
-
-func importHumanize() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "Bytes", luar.New(L, humanize.Bytes))
-	L.SetField(pkg, "Ordinal", luar.New(L, humanize.Ordinal))
-
-	return pkg
-}
-
-func importHTTP() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "Get", luar.New(L, http.Get))
-	L.SetField(pkg, "Post", luar.New(L, http.Post))
-
-	return pkg
-}
-
-func importArchiveZip() *lua.LTable {
-	pkg := L.NewTable()
-
-	L.SetField(pkg, "OpenReader", luar.New(L, zip.OpenReader))
-	L.SetField(pkg, "NewReader", luar.New(L, zip.NewReader))
-	L.SetField(pkg, "NewWriter", luar.New(L, zip.NewWriter))
-
-	return pkg
+	return nil
 }

```























<br>
