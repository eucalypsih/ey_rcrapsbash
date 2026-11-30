


qs: 
dimenu sparse checkout yang tadinya (singkron) saat di _ic "Memutar ulang referensi branch & menyinkronkan indeks biner 0-byte..." lalu CTRL-C, memulai bash main.sh kenapa dimenu sparse checkout malah  [2] /bash         [ sudah aktif ] (Ada Perubahan Lokal) dan yang ada di /bash aktif semua

---

aa: 
## Penyebab Terjadinya Masalah Saat `CTRL+C`

1. **Interupsi di Tengah `read-tree` & `skip-worktree`:** Ketika Anda menekan `CTRL+C` tepat di pesan `_ic "Memutar ulang referensi branch..."`, skrip sempat menjalankan `git read-tree "$target_reset_sha"` (yang menghapus seluruh bit `skip-worktree` di `.git/index`), tetapi terhenti sebelum selesai mengunci ulang indeks.
2. **Efek Domino pada `git status --porcelain`:** Saat `bash main.sh` dijalankan ulang, puluhan file virtual 0-byte di dalam `/bash` yang belum diunduh tidak memiliki bit `skip-worktree`. Akibatnya, `git status` membacanya sebagai `D` (terhapus dari disk) atau terdeteksi sebagai perubahan lokal, memicu label `(Ada Perubahan Lokal)` dan membuat seluruh isi `/bash` seolah aktif/bermasalah.
3. **File `index.lock` Tertinggal:** `CTRL+C` saat operasi Git juga sering meninggalkan file `.git/index.lock` yang memblokir perintah sinkronisasi indeks berikutnya.

---

## Solusi 1: Auto-Healing Indeks & Trap `SIGINT` di `main.sh`

Tambahkan 1 fungsi pemulihan otomatis saat repositori dibuka dan pengaman `trap '' INT` selama operasi kritikal indeks berlangsung.

**A. Pasang Pengaman Saat Membuka Repositori (Sekitar Baris 395, sebelum `virtual_manifest_file`)**

Sisipkan blok ini tepat sebelum `virtual_manifest_file="${rp}/.git/virtual_sparse_manifest"`:

```bash
  # =====================================================================
  # AUTO-HEALING: PULIHKAN INDEKS & BIT SKIP-WORKTREE JIKA TERINTERUPSI CTRL+C
  # =====================================================================
  # 1. Bersihkan sisa lockfile jika proses Git sebelumnya terputus paksa
  rm -f "${rp}/.git/index.lock" "${rp}/.git/HEAD.lock" 2>/dev/null

  # 2. Pastikan indeks selaras dengan HEAD dan kunci ulang bit 0-byte (skip-worktree)
  if [ -d "${rp}/.git" ] && git -C "$rp" rev-parse --verify HEAD &>/dev/null; then
    _sync_zero_byte_index "$rp"
  fi

```

**B. Blokir `CTRL+C` Sementara Selama Operasi Reset di Blok `[rR])` (Sekitar Baris 952)**

Bungkus eksekusi reset pointer dengan `trap '' INT` dan `trap - INT` agar tidak bisa terputus di tengah jalan:

```bash
            if [[ "$konf_reset" =~ ^[yY]$ ]]; then
              trap '' INT # Blokir CTRL+C sementara selama manipulasi indeks biner
              _ic "Memutar ulang referensi branch & menyinkronkan indeks biner 0-byte..."

              # 1. Pindahkan pointer branch secara biner (0-byte)
              git -C "$rp" update-ref "refs/heads/${current_branch}" "$target_reset_sha"

              # 2. Baca ulang pohon file target ke indeks dan kunci 0-byte
              git -C "$rp" read-tree "$target_reset_sha"
              _sync_zero_byte_index "$rp"

              # 3. Sinkronkan hanya file fisik yang sudah eksis di disk lokal
              if [ -s "$virtual_manifest_file" ]; then
                while IFS= read -r act_f || [[ -n "$act_f" ]]; do
                  [ -z "$act_f" ] && continue
                  if [ -e "${rp}/${act_f}" ]; then
                    if git -C "$rp" cat-file -e "${target_reset_sha}:${act_f}" 2>/dev/null; then
                      git -C "$rp" ls-files -z -- "$act_f" 2>/dev/null | \
                        xargs -0 -r git -C "$rp" update-index --no-skip-worktree -- 2>/dev/null
                      git -C "$rp" checkout "$target_reset_sha" -- "$act_f" 2>/dev/null
                    else
                      rm -rf "${rp}/${act_f}"
                      sed -i "\|^${act_f}$|d" "$virtual_manifest_file"
                    fi
                  fi
                done < "$virtual_manifest_file"
              fi

              _sync_zero_byte_index "$rp"
              mapfile -t targets < <(git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null)
              trap - INT # Aktifkan kembali CTRL+C setelah indeks aman

              _o "Pointer '${current_branch}' berhasil di-reset ke ${target_reset_sha:0:7} (0-Byte & tanpa jejak ' D')!"
              sleep 1.5

```

---

## Solusi 2: Memulihkan Kondisi `/bash` Anda Sekarang

Setelah menerapkan kode di atas:

1. Jalankan `bash main.sh` dan masuk ke repositori `ey_rcrapsbash`.
2. Blok **Auto-Healing** di atas akan langsung membersihkan sisa `index.lock` dan mengunci ulang seluruh file virtual di `/bash` dengan bit `--skip-worktree`.
3. Jika status `[2] /bash` masih tertulis `[ sudah aktif ]` namun tidak ada file fisik di dalamnya, cukup tekan angka `2` lalu pilih `y` untuk menyusutkannya kembali ke mode 0-byte bersih, dan statusnya akan langsung kembali menjadi `(Sinkron)`.

---

qa: 
Apakah Anda juga ingin saya periksa bagian **menu `[aA])` (Aktivasi File Massal)** agar saat Anda mengunduh file spesifik di dalam `/bash`, tidak seluruh sub-folder ikut ditandai aktif?

---

<br>

---

<br>

---

qs: 
saat di _ic "Memutar ulang referensi branch & menyinkronkan indeks biner 0-byte..." blok dibagian ini membuat folder membekak if [ -s "$virtual_manifest_file" ]; then saat du -sh eucalypsih/ey_rcrapsbash, mohon solusinya untuk tetap agar mempertahankan indeks biner 0-byte

---

aa: 
Penyebab ukuran folder (`du -sh`) membengkak saat menjalankan blok `if [ -s "$virtual_manifest_file" ]; then` adalah:

1. **Menyinkronkan Tingkat Folder Induk (`$act_f = "bash"`):** File `virtual_manifest_file` menyimpan nama folder induk (misalnya `bash`), bukan nama file satuan.
2. **Efek `git checkout "$target_reset_sha" -- "bash"`:** Perintah ini mengunduh seluruh isi folder `bash` beserta seluruh sub-foldernya secara rekursif (ribuan/puluhan file blob) dari server ke disk lokal Anda, menghancurkan status 0-byte.

## Solusi: Sinkronkan Hanya File Fisik yang Sudah Terunduh (`find`)

Jangan pernah menjalankan `git checkout` terhadap entri folder dari `virtual_manifest_file`. Sebaliknya, pindai **hanya file fisik yang memang sudah ada di disk lokal** (`find "$rp" -type f`), lalu perbarui isinya jika masih ada di commit target atau hapus jika tidak ada.

Ganti blok `if [ -s "$virtual_manifest_file" ]; then ... fi` di dalam `[rR])` dengan kode berikut:

```bash
              # 3. Sinkronkan HANYA file fisik yang sudah eksis di disk lokal (pertahankan 0-Byte)
              mapfile -t existing_local_files < <(find "$rp" -type f ! -path '*/.git/*' -printf '%P\n' 2>/dev/null)
              for lf in "${existing_local_files[@]}"; do
                [ -z "$lf" ] && continue
                if git -C "$rp" cat-file -e "${target_reset_sha}:${lf}" 2>/dev/null; then
                  # Timpa isi file fisik spesifik ini sesuai commit target tanpa mengunduh file lain
                  git -C "$rp" show "${target_reset_sha}:${lf}" > "${rp}/${lf}" 2>/dev/null
                else
                  # Hapus file fisik jika belum ada di commit target
                  rm -f "${rp}/${lf}"
                fi
              done

              # Bersihkan folder kosong yang tersisa setelah penghapusan file
              find "$rp" -mindepth 1 -not -path '*/.git*' -type d -empty -delete 2>/dev/null

```

- sebelum diubah
```bash
            _pd "Konfirmasi: Reset pointer '${current_branch}' ke ${target_reset_sha:0:7} sekarang?"
            read -r konf_reset
            if [[ "$konf_reset" =~ ^[yY]$ ]]; then
              _ic "Memutar ulang referensi branch & menyinkronkan indeks biner 0-byte..."

              # 1. Pindahkan pointer branch secara biner (0-byte)
              git -C "$rp" update-ref "refs/heads/${current_branch}" "$target_reset_sha"

              # 2. Baca ulang pohon file target ke indeks dan pertahankan bit skip-worktree
              git -C "$rp" read-tree "$target_reset_sha"
              git -C "$rp" ls-files -z 2>/dev/null | \
                xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null

              # 3. Jika ada file fisik aktif di disk (tercatat di manifest), sinkronkan isinya
              if [ -s "$virtual_manifest_file" ]; then
                while IFS= read -r act_f || [[ -n "$act_f" ]]; do
                  [ -z "$act_f" ] && continue
                  if git -C "$rp" cat-file -e "${target_reset_sha}:${act_f}" 2>/dev/null; then
                    git -C "$rp" ls-files -z -- "$act_f" 2>/dev/null | \
                      xargs -0 -r git -C "$rp" update-index --no-skip-worktree -- 2>/dev/null
                    git -C "$rp" checkout "$target_reset_sha" -- "$act_f" 2>/dev/null
                  else
                    rm -rf "${rp}/${act_f}"
                    sed -i "\|^${act_f}$|d" "$virtual_manifest_file"
                  fi
                done < "$virtual_manifest_file"
              fi

              git -C "$rp" update-index --refresh &>/dev/null
              mapfile -t targets < <(git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null)

              _o "Pointer '${current_branch}' berhasil di-reset ke ${target_reset_sha:0:7} (0-Byte & tanpa jejak ' D')!"

```

- sesudah diubah
```bash
            _pd "Konfirmasi: Reset pointer '${current_branch}' ke ${target_reset_sha:0:7} sekarang?"
            read -r konf_reset
            if [[ "$konf_reset" =~ ^[yY]$ ]]; then
              _ic "Memutar ulang referensi branch & menyinkronkan indeks biner 0-byte..."

              # 1. Pindahkan pointer branch secara biner (0-byte)
              git -C "$rp" update-ref "refs/heads/${current_branch}" "$target_reset_sha"

              # 2. Baca ulang pohon file target ke indeks dan pertahankan bit skip-worktree
              git -C "$rp" read-tree "$target_reset_sha"
              git -C "$rp" ls-files -z 2>/dev/null | \
                xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null

              # 3. Sinkronkan HANYA file fisik yang sudah eksis di disk lokal (pertahankan 0-Byte)
              mapfile -t existing_local_files < <(find "$rp" -type f ! -path '*/.git/*' -printf '%P\n' 2>/dev/null)
              for lf in "${existing_local_files[@]}"; do
                [ -z "$lf" ] && continue
                if git -C "$rp" cat-file -e "${target_reset_sha}:${lf}" 2>/dev/null; then
                  # Timpa isi file fisik spesifik ini sesuai commit target tanpa mengunduh file lain
                  git -C "$rp" show "${target_reset_sha}:${lf}" > "${rp}/${lf}" 2>/dev/null
                else
                  # Hapus file fisik jika belum ada di commit target
                  rm -f "${rp}/${lf}"
                fi
              done

              # Bersihkan folder kosong yang tersisa setelah penghapusan file
              find "$rp" -mindepth 1 -not -path '*/.git*' -type d -empty -delete 2>/dev/null

              git -C "$rp" update-index --refresh &>/dev/null
              mapfile -t targets < <(git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null)

              _o "Pointer '${current_branch}' berhasil di-reset ke ${target_reset_sha:0:7} (0-Byte & tanpa jejak ' D')!"

```

---

## Mengapa Solusi Ini Menjaga Ukuran Disk Tetap Minimal (0-Byte)?

* **Zero Network/Blob Download:** Menggunakan `git show "${target_reset_sha}:${lf}" > "${rp}/${lf}"` hanya menulis ulang file fisik yang sebelumnya sudah Anda unduh, tanpa pernah menarik seluruh isi folder `bash/` dari GitHub.
* **Bersih Tanpa Sisa:** Jika Anda mundur ke commit sebelum file tersebut dibuat, file fisik dihapus (`rm -f`) dan folder kosong ikut dibersihkan (`-empty -delete`).

*(Untuk mengecilkan kembali ukuran folder `eucalypsih/ey_rcrapsbash` Anda saat ini: masuk ke menu utama -> pilih `[2] /bash` -> konfirmasi `y` untuk menonaktifkan & menghapus fisik folder `/bash`, lalu aktifkan kembali `[2] /bash` jika perlu agar kembali menjadi 0-byte).*

---

qa: 
Apakah Anda ingin saya berikan perintah pembersihan cache objek Git (`.git/objects/pack`) agar ukuran folder `.git` yang terlanjur membengkak akibat unduhan massal sebelumnya juga ikut menyusut kembali?

---

<br>

---

<br>

---

qs: 
saat selesai di blok if [[ "$br_aksi" =~ ^[rR]$ ]]; then dan kembali [bB]) ke menu sparse checkout status singkron malah menghilang  [2] /bash         [ sudah aktif ]

---

aa: 
Penyebab hilangnya status `(Sinkron)` pada `[2] /bash [ sudah aktif ]` setelah melakukan reset di `[rR])` ada pada syarat pengecekan di menu utama (sekitar baris 477):

```bash
if [ "$is_aktif" -eq 1 ] && [ -e "$target_jalur_fisik" ]; then

```

## Mengapa `(Sinkron)` Menghilang Setelah Reset?

1. **Mode 0-Byte Menghapus Folder Fisik Kosong:** Saat reset berlangsung, folder fisik `${rp}/bash` dihapus (`-empty -delete`) agar ukuran disk tetap 0-byte, meskipun `/bash` masih terdaftar di `virtual_manifest_file` (`is_aktif=1`).
2. **Syarat `-e "$target_jalur_fisik"` Gagal:** Karena folder fisik `/bash` tidak ada di disk (0-byte), kondisi `[ -e "$target_jalur_fisik" ]` bernilai *false*, sehingga blok penentu `status_commit` (`(Sinkron)`, `(Ada Perubahan Lokal)`, atau `(Butuh Sinkronisasi)`) dilewati dan kosong.

## Solusi Perbaikan di Menu Utama (Sekitar Baris 474–496)

Hapus syarat `&& [ -e "$target_jalur_fisik" ]` dan tambahkan pengecekan mundur (`HEAD..origin`) agar saat folder berstatus 0-byte atau baru saja di-reset mundur via `[rR])`, statusnya tetap muncul akurat:

Ganti blok pengecekan `status_commit` di loop menu utama (sekitar baris 474–496) dengan kode berikut:

```bash
      # 2. VALIDASI STATUS COMMIT REAL-TIME (MENDUKUNG MODE FISIK & VIRTUAL 0-BYTE)
      status_commit=""
      target_jalur_fisik="${rp}/${item}"

      if [ "$is_aktif" -eq 1 ]; then
        perubahan_lokal=""
        if [ -e "$target_jalur_fisik" ]; then
          perubahan_lokal=$(git -C "$rp" status --porcelain=v1 --untracked-files=all "$item" 2>/dev/null | grep -v '^ D')
        fi

        if [ -n "$perubahan_lokal" ]; then
          # Jika ada modifikasi yang belum di-commit di lokal
          status_commit="${FG_YELLOW} (Ada Perubahan Lokal)"
        else
          # Cek selisih maju (lokal ahead) maupun mundur (hasil reset [v]->[r]) terhadap origin
          ahead_check=$(git -C "$rp" rev-list --count "origin/${current_branch}..HEAD" -- "$item" 2>/dev/null)
          behind_check=$(git -C "$rp" rev-list --count "HEAD..origin/${current_branch}" -- "$item" 2>/dev/null)

          if [ "${ahead_check:-0}" -gt 0 ] || [ "${behind_check:-0}" -gt 0 ]; then
            status_commit="${BLUE} (Butuh Sinkronisasi)"
          else
            status_commit="${FG_REDUP} (Sinkron)"
          fi
        fi
      fi

```

- sebelum diubah
```bash
      # 2. VALIDASI STATUS COMMIT REAL-TIME (HANYA JIKA ITEM AKTIF DI DISK)
      status_commit=""
      target_jalur_fisik="${rp}/${item}"

      if [ "$is_aktif" -eq 1 ] && [ -e "$target_jalur_fisik" ]; then
        # Membaca manifes biner Git status secara kilat untuk file/folder spesifik ini
        # --porcelain menghasilkan output kosong jika file/folder 100% sinkron dan bersih
        perubahan_lokal=$(git -C "$rp" status --porcelain=v1 --untracked-files=all "$item" 2>/dev/null | grep -v '^ D')
        
        
        if [ -n "$perubahan_lokal" ]; then
          # Jika ada modifikasi yang belum di-commit di lokal
          status_commit="${FG_YELLOW} (Ada Perubahan Lokal)"
        else
          # Jika bersih, cek apakah HEAD lokal berbeda dengan pelacak remote origin
          diff_check=$(git -C "$rp" rev-list --count "origin/${current_branch}..HEAD" -- "$item" 2>/dev/null)
          if [ "${diff_check:-0}" -gt 0 ]; then
            status_commit="${BLUE} (Butuh Sinkronisasi)"
          else
            status_commit="${FG_REDUP} (Sinkron)"
          fi
        fi
      fi

```

- setelah diubah
```bash
      # 2. VALIDASI STATUS COMMIT REAL-TIME (HANYA JIKA ITEM AKTIF DI DISK)
      status_commit=""
      target_jalur_fisik="${rp}/${item}"

      if [ "$is_aktif" -eq 1 ]; then
        perubahan_lokal=""
        if [ -e "$target_jalur_fisik" ]; then
          # Membaca manifes biner Git status secara kilat untuk file/folder spesifik ini
          # --porcelain menghasilkan output kosong jika file/folder 100% sinkron dan bersih
          perubahan_lokal=$(git -C "$rp" status --porcelain=v1 --untracked-files=all "$item" 2>/dev/null | grep -v '^ D')
        fi
        
        
        if [ -n "$perubahan_lokal" ]; then
          # Jika ada modifikasi yang belum di-commit di lokal
          status_commit="${FG_YELLOW} (Ada Perubahan Lokal)"
        else
          # Cek selisih maju (lokal ahead) maupun mundur (hasil reset [v]->[r]) terhadap origin
          ahead_check=$(git -C "$rp" rev-list --count "origin/${current_branch}..HEAD" -- "$item" 2>/dev/null)
          behind_check=$(git -C "$rp" rev-list --count "HEAD..origin/${current_branch}" -- "$item" 2>/dev/null)

          if [ "${ahead_check:-0}" -gt 0 ] || [ "${behind_check:-0}" -gt 0 ]; then
            status_commit="${BLUE} (Butuh Sinkronisasi)"
          else
            status_commit="${FG_REDUP} (Sinkron)"
          fi
        fi
      fi

```

## Peningkatan UX yang Didapat

* **Tetap Tampil di Mode 0-Byte:** Meskipun folder `/bash` belum memiliki file fisik di disk (`0-byte`), label `(Sinkron)` tetap tampil konsisten.
* **Deteksi Akurat Pasca-Reset `[v] -> [r]`:** Jika Anda memundurkan pointer branch lewat `[r]` sehingga isi `/bash` berbeda dengan `origin/main`, labelnya otomatis berubah menjadi `(Butuh Sinkronisasi)` sebagai pengingat untuk melakukan Force Push di `[q]`, lalu kembali menjadi `(Sinkron)` setelah di-push.

---

qa: 
Apakah Anda juga ingin saya bantu merapikan kondisi yang sama pada **opsi `[qQ])`** (bagian pengecekan `status_konflik_terdeteksi` vs `status_divergen_terdeteksi`) agar alur Force Push setelah reset di `[v] -> [r]` berjalan mulus dalam satu kali pilih?

---

























<br>


