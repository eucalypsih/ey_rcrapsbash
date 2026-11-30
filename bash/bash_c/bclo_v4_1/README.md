# 

qc: 
> periksa saat inisialisasi awal `git read-tree --reset -u HEAD`

---

aa: 
Hasil pemeriksaan pada bagian inisialisasi awal (`git read-tree --reset -u HEAD`) di `main.sh` Anda menunjukkan bahwa langkah tersebut **berisiko meloloskan file virtual 0-byte menjadi berstatus `D` (terhapus) di indeks** jika tidak segera dikunci dengan bit `--skip-worktree`.

## Mengapa `git read-tree --reset -u HEAD` Perlu Dikunci Ulang?

1. **Pola `!*` Pada Sparse-Checkout Mematikan Semua File:** Di awal inisialisasi, skrip Anda menjalankan `git sparse-checkout set --no-cone '!/*'`, yang membuat Git tidak menuliskan satupun file fisik ke folder kerja.
2. **Efek `--reset -u` Tanpa Flag `--skip-worktree`:** Ketika `git read-tree --reset -u HEAD` dijalankan setelah sparse-checkout diinisialisasi, Git terkadang mengatur ulang metadata `.git/index` sehingga entri file yang tidak memiliki wujud fisik di disk berpotensi terbaca sebagai *deleted* (`D`) oleh perintah Git standar (seperti `git status` atau `git add`).
3. **Kunci Ganda (`--skip-worktree`):** Dengan memasang bit `--skip-worktree` secara eksplisit ke seluruh daftar file di indeks tepat setelah `git read-tree --reset -u HEAD`, Git akan **mengabaikan ketidakhadiran fisik file-file tersebut secara mutlak** sampai Anda benar-benar mengunduhnya lewat menu `[s]`.

## Kode Perbaikan pada Inisialisasi Awal

Ganti blok inisialisasi sparse-checkout (sekitar baris 174–191 pada `main.sh`) dengan kode berikut:

```bash
      _ic "Mengatur sistem sparse-checkout untuk mengunci status 0-byte..."
      git -C "$rp" config core.sparseCheckout true
      git -C "$rp" config core.sparseCheckoutCone false
      git -C "$rp" sparse-checkout init --no-cone &>/dev/null
      git -C "$rp" sparse-checkout set --no-cone '!/*' &>/dev/null

      _ic "Sinkronisasi indeks metadata (Mode 0-Byte murni)..."
      git -C "$rp" read-tree --reset -u HEAD &>/dev/null

      # =================================================================
      # KUNCI MUTLAK 0-BYTE: PASANG BIT SKIP-WORKTREE KE SELURUH INDEKS
      # =================================================================
      # Memastikan Git menganggap semua file virtual yang belum diunduh
      # dalam keadaan utuh dan tidak pernah dianggap terhapus (D).
      git -C "$rp" ls-files -z 2>/dev/null | \
        xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
      git -C "$rp" update-index --refresh &>/dev/null

```

- sebelum diubah
```bash
    if [ -z "$rp" ] || [ -z "$o" ] || [ -z "$owner_pubkey" ] || [ -z "$owner_privkey" ]; then
      _e "Parameter untuk inisialisasi identitas Git tidak lengkap!"
      _pp
      # exit 1
      continue 1 # Kembali ke atas, tampilkan kembali Menu Utama Pilih Repo

      # break  # Keluar dari alur inisialisasi saat ini
      # exit 0
    fi

    # 3. EKSEKUSI INISIALISASI AWAL SPARSE-CHECKOUT
    _ic "Menyiapkan inisialisasi awal sparse-checkout..."
      
    # Inisialisasi awal sparse-checkout
    # PERBAIKAN: Mengaktifkan sparse-checkout dan mengizinkan SEMUA file langsung di root direktori
    # Pola "/*" memastikan file di root terunduh lengkap, sedangkan "!/*/" memastikan folder tingkat 1 tidak ikut terunduh sebelum dipilih
    if git -C "$rp" sparse-checkout set --no-cone '!/*'; then
      _o "Sukses mengonfigurasi akses file root direktori."
    else
      _e "Gagal menginisialisasi aturan sparse-checkout!"
      # exit 1   # Langsung keluar dari program/skrip secara total

      continue 1 # Kembali ke atas, tampilkan kembali Menu Utama Pilih Repo
      ## Menggunakan `continue 2` (Rekomendasi jika ingin Mengulang Menu Utama)
      ### Jika kegagalan tersebut terjadi pada satu repositori, namun Anda **tidak ingin skrip mati total** dan ingin memberikan kesempatan kepada pengguna untuk memilih repositori lain di Menu Utama, gunakan `continue 2`.
      ### - Efek: Perintah ini akan melompati sisa kode di bawahnya dan langsung **melompat kembali ke awal siklus `while true` terluar** (Menu Seleksi Repositori Utama).
      ### - Alasan: Angka 2 memberi tahu Bash untuk melakukan continue pada loop tingkat ke-2 (loop terluar).
    fi
    sleep 0.5

    # 4. TERAPKAN KONFIGURASI INTERNAL IDENTITAS GIT LOKAL REPOSITORI
    # =====================================================================
    # KONFIGURASI GIT DINAMIS BERDASARKAN OWNER
    # =====================================================================
    # Jalankan loop konfigurasi lokal repositori secara otomatis
    # SATU BLOK LOOP untuk semua Konfigurasi (cfg) otomatis  
    # Terapkan konfigurasi internal Git secara otomatis
    _ic "Mengunci konfigurasi identitas Git lokal..."

```

- setelah diubah 
```bash
    if [ -z "$rp" ] || [ -z "$o" ] || [ -z "$owner_pubkey" ] || [ -z "$owner_privkey" ]; then
      _e "Parameter untuk inisialisasi identitas Git tidak lengkap!"
      _pp
      # exit 1
      continue 1 # Kembali ke atas, tampilkan kembali Menu Utama Pilih Repo

      # break  # Keluar dari alur inisialisasi saat ini
      # exit 0
    fi

    _ic "Mengatur sistem sparse-checkout untuk mengunci status 0-byte..."
    git -C "$rp" config core.sparseCheckout true
    git -C "$rp" config core.sparseCheckoutCone false
    git -C "$rp" sparse-checkout init --no-cone &>/dev/null

    # 3. EKSEKUSI INISIALISASI AWAL SPARSE-CHECKOUT
    _ic "Menyiapkan inisialisasi awal sparse-checkout..."
      
    # Inisialisasi awal sparse-checkout
    # PERBAIKAN: Mengaktifkan sparse-checkout dan mengizinkan SEMUA file langsung di root direktori
    # Pola "/*" memastikan file di root terunduh lengkap, sedangkan "!/*/" memastikan folder tingkat 1 tidak ikut terunduh sebelum dipilih
    if git -C "$rp" sparse-checkout set --no-cone '!/*'; then
      _o "Sukses mengonfigurasi akses file root direktori."
    else
      _e "Gagal menginisialisasi aturan sparse-checkout!"
      # exit 1   # Langsung keluar dari program/skrip secara total

      continue 1 # Kembali ke atas, tampilkan kembali Menu Utama Pilih Repo
      ## Menggunakan `continue 2` (Rekomendasi jika ingin Mengulang Menu Utama)
      ### Jika kegagalan tersebut terjadi pada satu repositori, namun Anda **tidak ingin skrip mati total** dan ingin memberikan kesempatan kepada pengguna untuk memilih repositori lain di Menu Utama, gunakan `continue 2`.
      ### - Efek: Perintah ini akan melompati sisa kode di bawahnya dan langsung **melompat kembali ke awal siklus `while true` terluar** (Menu Seleksi Repositori Utama).
      ### - Alasan: Angka 2 memberi tahu Bash untuk melakukan continue pada loop tingkat ke-2 (loop terluar).
    fi

    _ic "Sinkronisasi indeks metadata (Mode 0-Byte murni)..."
    git -C "$rp" read-tree --reset -u HEAD &>/dev/null

    # =================================================================
    # KUNCI MUTLAK 0-BYTE: PASANG BIT SKIP-WORKTREE KE SELURUH INDEKS
    # =================================================================
    # Memastikan Git menganggap semua file virtual yang belum diunduh
    # dalam keadaan utuh dan tidak pernah dianggap terhapus (D).
    git -C "$rp" ls-files -z 2>/dev/null | \
      xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
    git -C "$rp" update-index --refresh &>/dev/null
    sleep 0.5

    # 4. TERAPKAN KONFIGURASI INTERNAL IDENTITAS GIT LOKAL REPOSITORI
    # =====================================================================
    # KONFIGURASI GIT DINAMIS BERDASARKAN OWNER
    # =====================================================================
    # Jalankan loop konfigurasi lokal repositori secara otomatis
    # SATU BLOK LOOP untuk semua Konfigurasi (cfg) otomatis  
    # Terapkan konfigurasi internal Git secara otomatis
    _ic "Mengunci konfigurasi identitas Git lokal..."

```

---

## Manfaat Tambahan Setelah Perubahan Ini

* **Zero False-Deletion:** Perintah `git status -s` tidak akan pernah lagi menampilkan ratusan baris `D nama_file` pada file virtual yang memang belum diunduh.
* **Sinkron dengan Menu `[s]` (Unduh File):** Saat Anda memilih file di menu `[s]` dan menjalankan `git sparse-checkout add` lalu `git checkout HEAD -- "$f_target"`, Git otomatis mencabut bit `skip-worktree` hanya untuk file yang diunduh tersebut, sementara file lain tetap terkunci rapat.

---

qa: 
Apakah Anda juga ingin saya periksa bagian **menu `[d]` (Hapus File)** dan **menu `[v]` -> `[r]` (Reset Pointer Branch)** agar bit `--skip-worktree` juga otomatis disinkronkan ulang setiap kali pointer branch berpindah?

---













<br>
