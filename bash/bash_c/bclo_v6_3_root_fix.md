# 

qs: 
```bash
==================================================
 SISTEM SELEKSI SPARSE-CHECKOUT
==================================================
Daftar folder otomatis dari Remote:
Repositori : eucalypsih_rcrsl | Branch: main
Status Indeks: [Mode: Indeks Biner]
Penyimpanan : 220K Total (.git: 212K)
Berkas Aktif : 1 Lokal / 1 Virtual (0-Byte)
--------------------------------------------------
 [1] README.md [ sudah aktif ] (Sinkron)
--------------------------------------------------
 [a] Aktifkan File Massal (Unduh ke Lokal Ready)
 [e] Edit File Lokal Ready (Buka di Micro)
 [n] Buat File Baru di Folder Aktif
 [c] Commit File Lokal Satuan (Plumbing 0-Byte Interaktif)
 [p] Push Bertahap / Pilih Urutan (Pilih Commit Lebih Dulu)
 [d] Hapus File atau Sub-Folder (Git RM)
 [v] Pindah Branch Virtual Instan (symbolic-ref)
 [g] Rampungkan Cache .git (Prune & Repack Ramping)
 [s] Injeksi Submodule Virtual 0-Byte (Objek Commit)
 [i] Injeksi File 0-Byte dari Branch Lain (cacheinfo)
 [q] Keluar & Terapkan Perubahan (Checkout)
 [b] Kembali ke Menu Pilih Repositori Utama
==================================================
[~] Masukkan pilihan Anda: e

[!] Belum ada file lokal ready di folder aktif. Gunakan opsi [a] untuk mengaktifkan file terlebih dahulu.
Tekan [Enter] untuk kembali...

di repo ini hanya ada 1 file di root

```

---

aa: 
Penyebabnya ada pada pola regex di blok `[eE])` dan `[aA])` :

```bash
regex_pola="^($(printf '%s|' "${active_folders[@]}" | sed 's/|$//'))/"

```

Karena `README.md` ada di *root* (bukan folder), `active_folders` berisi `README.md`. Tanda `/` di akhir `^README.md/` memaksa pencocokan hanya untuk file di dalam folder (`README.md/...`), sehingga file langsung di *root* (`README.md`) tidak pernah lolos filter `grep -E "$regex_pola"`.

---

### Perbaikan Pola Regex di `[eE])` dan `[aA])`

Ganti pembentukan `regex_pola` pada keduanya (`[eE])` dan `[aA])`) agar mencocokkan **file tepat (`^item$`)** maupun **file di dalam folder (`^item/`)**:

**1. Pada Blok `[eE])`**

```bash
        if [ ${#active_folders[@]} -gt 0 ]; then
          escaped_items=$(printf '%s\n' "${active_folders[@]}" | sed 's/[.[\*^$()+?{|]/\\&/g' | paste -sd'|' -)
          regex_pola="^(${escaped_items})(/|$)"
        else
          regex_pola="^[^/]+$"
        fi

```

**2. Pada Blok `[aA])`**

```bash
        if [ ${#active_folders[@]} -gt 0 ]; then
          escaped_items=$(printf '%s\n' "${active_folders[@]}" | sed 's/[.[\*^$()+?{|]/\\&/g' | paste -sd'|' -)
          regex_pola="^(${escaped_items})(/|$)"
        else
          regex_pola="^[^/]+$"
        fi

```

---

## Mengapa Pola `^(\({escaped_items})(/\vert{}\))` Memperbaikinya?

* **Mendukung File di Root (`README.md`):** Bagian `|\(` cocok dengan akhir nama file *root* yang tercatat di `virtual_sparse_manifest`. * **Mendukung Folder (`bash/`):** Bagian `/` cocok dengan seluruh sub-file di dalam folder aktif seperti `bash/script.sh`. * **Aman dari Karakter Titik (`.`):** `sed 's/[.[\*^\)()+?{|]/\\&/g'` meng-*escape* tanda titik pada `README.md` agar tidak terbaca sebagai *wildcard* regex sembarang karakter.
* **Mendukung Folder (`bash/`):** Bagian `/` cocok dengan seluruh sub-file di dalam folder aktif seperti `bash/script.sh`.
* **Aman dari Karakter Titik (`.`):** `sed 's/[.[\*^$()+?{|]/\\&/g'` meng-*escape* tanda titik pada `README.md` agar tidak terbaca sebagai *wildcard* regex sembarang karakter.

---

## Catatan Tambahan pada `[dD])` Opsi `2`

Pada skrip yang Anda kirim, di bagian `[dD])` -> Opsi `2` (**Hapus Permanen**), pemanggilan `_unregister_sparse_path "$rp" "$target_hapus"` dan `_refresh_targets "$rp"` belum terpasang di sana (baru terpasang di Opsi `1`). Pastikan keduanya juga ditambahkan di Opsi `2` agar penghapusan file baru (*untracked*) secara permanen turut membersihkan `.git/info/sparse-checkout` dan menyegarkan menu utama.

Apakah Anda juga ingin saya memperbarui perilaku saat menekan angka pada **file root** (`blob`, misal `[1] README.md`) di menu utama agar langsung mengunduhnya ke lokal (atau menonaktifkannya ke 0-byte) seperti folder?




















<br>
