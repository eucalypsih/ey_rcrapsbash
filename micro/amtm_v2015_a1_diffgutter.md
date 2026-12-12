

qs: 
explorasi "Alt-[":          "DiffPrevious|CursorStart",

---

aa: 
Keybinding `"Alt-[": "DiffPrevious|CursorStart"` berarti Micro menjalankan aksi pertama yang berhasil (`DiffPrevious`) saat berkas memiliki perubahan Git/diff, atau berpindah ke aksi cadangan (`CursorStart`) jika tidak ada perubahan.

### Cara Kerja Pemisah `|` (Fallback) di Micro

Di dalam sistem *keybindings* Micro, tanda pipa `|` berfungsi sebagai *chain/fallback*:

1. **`DiffPrevious`:** Melompat ke baris perubahan (*diff hunk*) sebelumnya jika fitur `diffgutter` aktif dan berkas berada di dalam repositori Git yang memiliki perubahan.
2. **`CursorStart`:** Jika berkas bukan repositori Git, `diffgutter` mati, atau tidak ada perubahan lagi di atas kursor, Micro otomatis menjalankan `CursorStart` (memindahkan kursor ke paling awal dokumen / baris 1 kolom 1).

---

### Cara Mengeksplorasi & Mengujinya di Termux

#### 1. Menguji Fungsi `DiffPrevious` (dan `DiffNext`)

Untuk melihat cara kerja `DiffPrevious` secara nyata:

1. Pastikan opsi `diffgutter` aktif (bawaannya `true`). Anda bisa mengeceknya dengan menekan `Ctrl+E` lalu ketik `show diffgutter`.
2. Buka berkas yang berada di dalam folder repositori Git (misalnya folder repositori sumber `micro` Anda sendiri):

```bash
micro internal/display/statusline.go

```

3. Perhatikan kolom paling kiri (sebelah nomor baris):
   * Baris hijau (`+`) menandakan baris baru yang Anda tambahkan.
   * Baris biru/kuning (`-`) menandakan baris yang dimodifikasi.
4. Letakkan kursor di bagian bawah berkas, lalu tekan `Alt-[`. Kursor akan melompat mundur ke blok perubahan kode (`statusInfo`) yang baru saja Anda buat.
5. Tekan `Alt-]` (`DiffNext|CursorEnd`) untuk melompat maju ke blok perubahan berikutnya.

#### 2. Mencari Kode Sumber `DiffPrevious` di Repo Micro

Jika Anda ingin membedah atau memodifikasi bagaimana `DiffPrevious` bekerja di dalam kode sumber Go yang sedang Anda oprek:

* **Definisi aksi kursor:** Cari fungsi `DiffPrevious` dan `DiffNext` di dalam berkas `internal/action/actions.go`.
* **Logika pencarian baris diff:** Fungsi aksi tersebut memanggil `FindNextDiffLine` yang sudah ada di dalam berkas `internal/buffer/buffer.go` (yang sebelumnya Anda kirimkan).
* **Pengaturan tombol bawaan:** Daftar seluruh *keybinding* bawaan seperti `"Alt-["` dapat dilihat di `internal/config/bindings.go`.

---

### Mengatasi Konflik Tombol `Alt-[` di Terminal (Termux)

Pada sebagian besar terminal (termasuk Termux), kombinasi `Alt-[` secara teknis mengirimkan kode *escape sequence* `ESC [` (yang merupakan awalan/CSI untuk tombol panah dan tombol fungsi seperti `Up`, `Down`, `Home`, `End`).

Akibatnya, menekan `Alt-[` sering kali **tidak terdeteksi** atau malah dianggap menekan tombol lain. Untuk memastikan `Alt-[` berfungsi mulus atau menggantinya jika bentrok:

1. Tekan `Ctrl+E` lalu jalankan perintah `raw` untuk melihat kode apa yang sebenarnya diterima Micro saat Anda menekan `Alt-[` di keyboard HP/Termux Anda.
2. Jika tombol tersebut tidak merespons atau bentrok, Anda bisa memetakan ulang aksinya di `~/.config/micro/bindings.json` ke tombol lain yang lebih aman di Termux, misalnya:
```json
{
    "Alt-p": "DiffPrevious|CursorStart",
    "Alt-n": "DiffNext|CursorEnd"
}

```
*(Gunakan huruf lain jika `Alt-n` sudah Anda pakai untuk `SpawnMultiCursor`, misalnya `Alt-Up` dan `Alt-Down` atau `Alt-,` dan `Alt-.`).*

Apakah Anda ingin membedah kode `internal/action/actions.go` untuk memodifikasi perilaku lompatan diff-nya, atau mengecek **kombinasi tombol** yang tidak bentrok di Termux?



<br>
