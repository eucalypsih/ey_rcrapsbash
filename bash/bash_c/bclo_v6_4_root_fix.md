# 

qs: 
```bash
==================================================
          SISTEM SELEKSI SPARSE-CHECKOUT
==================================================
Daftar folder otomatis dari Remote:
Repositori   : ey_rcrapsbash | Branch: main
Status Indeks: [Mode: Indeks Biner]
Penyimpanan  : 852K Total (.git: 849K)
Berkas Aktif : 0 Lokal / 250 Virtual (0-Byte)
--------------------------------------------------
 [1]  README.md
 [2] /bash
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
[~] Masukkan pilihan Anda:

 buat root `[1] / (Direktori Utama / Root)` agar semua file yang ada di root terdeteksi semua saat masuk ke opsi [aA])

```

---

aa: 
Untuk menjadikan `/` (*Direktori Utama / Root*) sebagai item nomor `[1]` di menu utama—sehingga seluruh file di *root* (seperti `README.md`, `.gitignore`, dll.) otomatis ikut terdeteksi di opsi `[aA]` dan `[eE]` ketika `[1]` diaktifkan—lakukan **4 penyesuaian kecil** berikut:

---

## 1. Perbarui `_refresh_targets` (Tampilkan Hanya Folder + Tambah `.` sebagai Root)

Ganti fungsi `_refresh_targets` di bagian atas skrip (sekitar baris 174–197) serta pembacaan `targets` awal (sekitar baris 532–554) agar:

* Item pertama (`[1]`) selalu adalah `tree .` (`/` (*Direktori Utama / Root*)).
* File-file lepas di *root* (`blob`) tidak lagi menumpuk di menu utama karena sudah diwakili oleh `[1] / (Direktori Utama / Root)`.

```bash
_refresh_targets() {
  local repo_dir="$1"
  mapfile -t targets < <(
    {
      # 1. Selalu tempatkan Root Utama sebagai opsi [1]
      printf "tree\t.\n"
      
      # 2. Ambil HANYA folder (tree) & submodule (commit) tingkat pertama dari HEAD
      git -C "$repo_dir" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null | \
        awk -F'\t' '$1 != "blob"'
      
      # 3. Pindai folder baru (untracked) tingkat pertama di disk
      if [ -d "$repo_dir" ]; then
        find "$repo_dir" -mindepth 1 -maxdepth 1 -type d ! -name '.git' 2>/dev/null | sort | while IFS= read -r local_path; do
          printf "tree\t%s\n" "$(basename "$local_path")"
        done
      fi
    } | awk -F'\t' '!seen[$2]++'
  )
}

```

- sebelum diubah
```bash
_refresh_targets() {
  local repo_dir="$1"
  mapfile -t targets < <(
    {
      # 1. Item tingkat pertama dari HEAD
      git -C "$repo_dir" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null
      
      # 2. Item fisik tingkat pertama di disk (menangkap folder/file untracked)
      if [ -d "$repo_dir" ]; then
        find "$repo_dir" -mindepth 1 -maxdepth 1 ! -name '.git' 2>/dev/null | sort | while IFS= read -r local_path; do
          local base_name
          base_name=$(basename "$local_path")
          if [ -d "$local_path" ]; then
            printf "tree\t%s\n" "$base_name"
          elif [ -f "$local_path" ]; then
            printf "blob\t%s\n" "$base_name"
          fi
        done
      fi
    } | awk -F'\t' '!seen[$2]++'
  )
}

```

*(Catatan: Anda juga bisa memanggil `_refresh_targets "$rp"` langsung di baris 532 menggantikan blok `mapfile -t targets < <(...)` yang duplikat agar kode lebih ringkas).*

---

## 2. Perbarui Tampilan Baris `[1]` di Loop Cetak Menu Utama

Di dalam loop cetak `targets` (sekitar baris 735–755), tambahkan pengecekan khusus jika `item == "."`:

```bash
      case "$tipe_item" in
        "tree")
          if [ "$item" == "." ]; then
            printf "%b [%d] / (Direktori Utama / Root)%b%b%b\n" "$FG_REDUP" $((i+1)) "$status_aktif" "$status_commit" "$NC"
          else
            printf "%b [%d] /%-12s%b%b%b\n" "$FG_REDUP" $((i+1)) "$item" "$status_aktif" "$status_commit" "$NC"
          fi
          ;;

```

---

## 3. Perbarui Filter `regex_pola` di Blok `[aA])` dan `[eE])`

Pada `[aA])` dan `[eE])`, terjemahkan item `.` di `active_folders` menjadi pola regex `^[^/]+$` (mencocokkan semua file di *root*), dan folder biasa menjadi `^nama_folder/`:

```bash
        if [ ${#active_folders[@]} -gt 0 ]; then
          pola_parts=()
          for af in "${active_folders[@]}"; do
            if [ "$af" == "." ]; then
              pola_parts+=("[^/]+")
            else
              esc_af=$(printf '%s' "$af" | sed 's/[.[\*^$()+?{|]/\\&/g')
              pola_parts+=("${esc_af}/.+")
            fi
          done
          regex_pola="^($(IFS='|'; echo "${pola_parts[*]}"))$"
        else
          regex_pola="^$"
        fi

```

- sebelum diubah
```bash
        if [ ${#active_folders[@]} -gt 0 ]; then
          escaped_items=$(printf '%s\n' "${active_folders[@]}" | sed 's/[.[\*^$()+?{|]/\\&/g' | paste -sd'|' -)
          regex_pola="^(${escaped_items})(/|$)"
        else
          regex_pola="^[^/]+$"
        fi

```

---

### 4. Amankan Penonaktifan Root (`.`) di Blok `[0-9]*)`

Agar menonaktifkan `[1] / (Direktori Utama / Root)` **tidak** menjalankan `rm -rf "$rp"` (yang akan menghapus seluruh repositori beserta `.git`), ganti bagian penghapusan fisik pada blok `[0-9]*)` (sekitar baris 1720–1736) dengan pengecekan aman ini:

```bash
            if [ "$selected_folder" == "." ]; then
              # Khusus Root (.): Kunci & hapus HANYA file-file langsung di root (JANGAN rm -rf $rp!)
              git -C "$rp" ls-tree --name-only HEAD 2>/dev/null | while IFS= read -r root_entry; do
                if [ -f "${rp}/${root_entry}" ]; then
                  git -C "$rp" update-index --skip-worktree -- "$root_entry" 2>/dev/null
                  rm -f "${rp}/${root_entry}"
                  _unregister_sparse_path "$rp" "$root_entry"
                fi
              done
              # Hapus juga entri file root lain yang tercatat di sparse-checkout
              if [ -f "${rp}/.git/info/sparse-checkout" ]; then
                awk '$0 !~ /^\/[^/]+$/' "${rp}/.git/info/sparse-checkout" > "${rp}/.git/info/sparse-checkout.tmp" && \
                  mv "${rp}/.git/info/sparse-checkout.tmp" "${rp}/.git/info/sparse-checkout"
              fi
            else
              # Untuk Folder biasa: Kunci skip-worktree & hapus folder fisiknya
              git -C "$rp" ls-files -z -- "$selected_folder" 2>/dev/null | \
                xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
              
              if [ -e "$target_folder_fisik" ]; then
                rm -rf "$target_folder_fisik"
              fi
              _unregister_sparse_path "$rp" "$selected_folder"
            fi
            
            # Hapus dari virtual_manifest_file & segarkan targets
            awk -v t="$selected_folder" '$0 != t' "$virtual_manifest_file" > "${virtual_manifest_file}.tmp" && \
              mv "${virtual_manifest_file}.tmp" "$virtual_manifest_file"
            _refresh_targets "$rp"

```

- sebelum diubah
```bash
          if [[ "$konfirmasi_nonaktif" =~ ^[yY]$ ]]; then
            _ic "Memproses penonaktifkan /${selected_folder} ke status 0-byte..."
            
            # 1. Kembalikan bit skip-worktree untuk seluruh file di dalam item ini
            #    agar Git tidak menganggapnya terhapus (' D') setelah rm -rf
            git -C "$rp" ls-files -z -- "$selected_folder" 2>/dev/null | \
              xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
            
            # 2. Hapus wujud fisik lokal jika ada
            if [ -e "$target_folder_fisik" ]; then
              rm -rf "$target_folder_fisik"
            fi
            
            # 3. Hapus dari virtual_manifest_file & bersihkan seluruh sub-path
            #    (termasuk file dari [aA] dan [nN]) di .git/info/sparse-checkout
            awk -v t="$selected_folder" '$0 != t' "$virtual_manifest_file" > "${virtual_manifest_file}.tmp" && \
              mv "${virtual_manifest_file}.tmp" "$virtual_manifest_file"
            _unregister_sparse_path "$rp" "$selected_folder"
            
            # 4. Segarkan daftar targets (menghapus item dari menu jika item tsb untracked)
            _refresh_targets "$rp"
            
            _o "Item /${selected_folder} berhasil dinonaktifkan & dibersihkan dari sparse-checkout!"
            sleep 1
          else
            _c "Tindakan dibatalkan. Folder tetap aktif aman."

```

- sesudah diubah
```bash
          if [[ "$konfirmasi_nonaktif" =~ ^[yY]$ ]]; then
            _ic "Memproses penonaktifkan /${selected_folder} ke status 0-byte..."
            
            if [ "$selected_folder" == "." ]; then
              # Khusus Root (.): Kunci & hapus HANYA file-file langsung di root (JANGAN rm -rf $rp!)
              git -C "$rp" ls-tree --name-only HEAD 2>/dev/null | while IFS= read -r root_entry; do
                if [ -f "${rp}/${root_entry}" ]; then
                  git -C "$rp" update-index --skip-worktree -- "$root_entry" 2>/dev/null
                  rm -f "${rp}/${root_entry}"
                  _unregister_sparse_path "$rp" "$root_entry"
                fi
              done
              # Hapus juga entri file root lain yang tercatat di sparse-checkout
              if [ -f "${rp}/.git/info/sparse-checkout" ]; then
                awk '$0 !~ /^\/[^/]+$/' "${rp}/.git/info/sparse-checkout" > "${rp}/.git/info/sparse-checkout.tmp" && \
                  mv "${rp}/.git/info/sparse-checkout.tmp" "${rp}/.git/info/sparse-checkout"
              fi
            else
              # 1. Kembalikan bit skip-worktree untuk seluruh file di dalam item ini
              #    agar Git tidak menganggapnya terhapus (' D') setelah rm -rf
              git -C "$rp" ls-files -z -- "$selected_folder" 2>/dev/null | \
                xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
              
              # 2. Hapus wujud fisik lokal jika ada
              if [ -e "$target_folder_fisik" ]; then
                rm -rf "$target_folder_fisik"
              fi
              _unregister_sparse_path "$rp" "$selected_folder"
            fi
            
            # 3. Hapus dari virtual_manifest_file & bersihkan seluruh sub-path
            #    (termasuk file dari [aA] dan [nN]) di .git/info/sparse-checkout
            awk -v t="$selected_folder" '$0 != t' "$virtual_manifest_file" > "${virtual_manifest_file}.tmp" && \
              mv "${virtual_manifest_file}.tmp" "$virtual_manifest_file"
            
            # 4. Segarkan daftar targets (menghapus item dari menu jika item tsb untracked)
            _refresh_targets "$rp"
            
            _o "Item /${selected_folder} berhasil dinonaktifkan & dibersihkan dari sparse-checkout!"
            sleep 1
          else
            _c "Tindakan dibatalkan. Folder tetap aktif aman."

```

## Tampilan Menu Utama Setelah Perubahan

```text
--------------------------------------------------
 [1] / (Direktori Utama / Root)
 [2] /bash
--------------------------------------------------

```

Saat Anda menekan `1` lalu masuk ke `[a]`, seluruh file di *root* (seperti `README.md`, `rp.txt`, dll.) langsung tampil lengkap untuk dipilih dan diunduh ke lokal.

Apakah Anda juga ingin bagian **Auto-Healing** (sekitar baris 558–585) diperbarui agar jika sudah ada file fisik di *root* (misal `README.md`), otomatis menandai `.` (`/` (*Direktori Utama / Root*)) sebagai `[ sudah aktif ]` di `virtual_sparse_manifest`?

---

qs: 
apakah ini sudah benar, karena masih belum muncul [1] / (Direktori Utama / Root)

---

aa: 
Penyebabnya ada pada baris 532–554: Anda sudah memperbarui fungsi `_refresh_targets` di baris 174, tetapi pada inisialisasi `targets` awal sebelum loop menu dimulai (baris 532), kode Anda masih memakai blok `mapfile -t targets < <(...)` versi lama (belum memanggil `_refresh_targets "$rp"`).

Selain itu, ada 2 tempat lain yang masih menimpa `targets` dengan versi lama (di `[iI]` dan `[vV]`) serta 1 penyesuaian kecil di `_register_sparse_path` dan `[dD]` agar file *root* (seperti `README.md`) tidak ikut tercatat sebagai item terpisah di `virtual_sparse_manifest`.

---

## 1. Ganti Blok `mapfile -t targets` Awal (Baris 532–554)

Hapus blok `mapfile -t targets < <(...)` yang panjang di baris 532–554, lalu ganti cukup dengan 1 baris panggilan `_refresh_targets`:

```bash
  _refresh_targets "$rp"
  
```

*(Bonus: Pemanggilan `_refresh_targets "$rp"` ini juga bisa menggantikan 3 baris `mapfile -t targets < <(git -C "$rp" ls-tree ...)` yang masih tersisa di dalam blok `[iI]` (baris 1054) dan `[vV]` (baris 1293, 1344, 1368) supaya opsi `/` (Direktori Utama / Root) tidak hilang setelah pindah branch atau injeksi).*

---

## 2. Perbarui `_register_sparse_path` (Baris 128–137)

Ketika Anda mengunduh file *root* (misal `README.md`) lewat `[aA]`, variabel `top_item="${rel_file%%/*}"` menghasilkan `README.md`. Jika `README.md` ditulis ke `virtual_sparse_manifest`, nanti di `[aA]` ia bisa memunculkan pola `README.md/.+`.

Ubah bagian nomor 1 di dalam `_register_sparse_path` (baris 130–137) agar jika file berada di *root* (`[[ "$rel_file" != */* ]]`), yang didaftarkan ke `virtual_sparse_manifest` adalah `.`:

```bash
  # 1. Daftarkan item/folder tingkat pertama ke virtual_sparse_manifest
  local top_item
  if [[ "$rel_file" == */* ]]; then
    top_item="${rel_file%%/*}"
  else
    top_item="."
  fi
  if [ -n "$top_item" ]; then
    touch "$manifest_file"
    if ! grep -qxF "$top_item" "$manifest_file" 2>/dev/null; then
      echo "$top_item" >> "$manifest_file"
    fi
  fi

```

- sebelum diubah
```bash
_register_sparse_path() {
  local repo_dir="$1"
  local rel_file="$2"
  local manifest_file="${repo_dir}/.git/virtual_sparse_manifest"
  local sparse_info_file="${repo_dir}/.git/info/sparse-checkout"
  
  [ -z "$repo_dir" ] || [ -z "$rel_file" ] && return 1
  
  # 1. Daftarkan item/folder tingkat pertama ke virtual_sparse_manifest
  local top_item="${rel_file%%/*}"
  if [ -n "$top_item" ]; then
    touch "$manifest_file"
    if ! grep -qxF "$top_item" "$manifest_file" 2>/dev/null; then
      echo "$top_item" >> "$manifest_file"
    fi
  fi
  
  # 2. Tulis HANYA jalur file spesifik secara pasif ke .git/info/sparse-checkout
  #    (JANGAN pakai 'git sparse-checkout add' agar tidak men-download seluruh folder)
  if [ -f "$sparse_info_file" ]; then
    if ! grep -qxF "/${rel_file}" "$sparse_info_file" 2>/dev/null; then
      echo "/${rel_file}" >> "$sparse_info_file"
    fi
  fi
}

```

- sesudah diubah
```bash
_register_sparse_path() {
  local repo_dir="$1"
  local rel_file="$2"
  local manifest_file="${repo_dir}/.git/virtual_sparse_manifest"
  local sparse_info_file="${repo_dir}/.git/info/sparse-checkout"
  
  [ -z "$repo_dir" ] || [ -z "$rel_file" ] && return 1
  
  # 1. Daftarkan item/folder tingkat pertama ke virtual_sparse_manifest
  local top_item
  if [[ "$rel_file" == */* ]]; then
    top_item="${rel_file%%/*}"
  else
    top_item="."
  fi
  if [ -n "$top_item" ]; then
    touch "$manifest_file"
    if ! grep -qxF "$top_item" "$manifest_file" 2>/dev/null; then
      echo "$top_item" >> "$manifest_file"
    fi
  fi
  
  # 2. Tulis HANYA jalur file spesifik secara pasif ke .git/info/sparse-checkout
  #    (JANGAN pakai 'git sparse-checkout add' agar tidak men-download seluruh folder)
  if [ -f "$sparse_info_file" ]; then
    if ! grep -qxF "/${rel_file}" "$sparse_info_file" 2>/dev/null; then
      echo "/${rel_file}" >> "$sparse_info_file"
    fi
  fi
}

```

---

## 3. Sesuaikan Blok `[dD])` agar Mendukung Hapus File di Root (`.`)

Di dalam blok `[dD])` (sekitar baris 1403–1414), saat `active_folders` berisi `.`, ubah pengecekan pencocokan item agar file di *root* (yang tidak mengandung `/`) ikut tampil di daftar hapus `[dD]`:

```bash
            while IFS= read -r item; do
              [ -z "$item" ] && continue
              for active_dir in "${active_folders[@]}"; do
                if [ "$active_dir" == "." ] && [[ "$item" != */* ]]; then
                  all_local_items+=("$item")
                  break
                elif [ "$active_dir" != "." ] && [[ "$item" == "$active_dir"/* || "$item" == "$active_dir" ]]; then
                  all_local_items+=("$item")
                  break
                fi
              done
            done < <(find "$rp" -mindepth 1 ! -path '*/.git*' 2>/dev/null | sed "s|^${rp}/||" | sort)

```

## 4. Perbaiki Bug Kecil pada Bagian Auto-Healing (Baris 561–593)

Pada bagian Auto-Healing (sekitar baris 561–593), karena `targets` sekarang memiliki item pertama `tree .`, `[ -d "${rp}/." ]` selalu bernilai `true` dan berisiko otomatis menandai `.` aktif terus-menerus meskipun tidak ada file *root* di disk.

Tambahkan pengecekan khusus untuk `target_item == "."` pada loop Auto-Healing tersebut:

```bash
      if [ "$target_item" == "." ]; then
        # Cek apakah ada file fisik langsung di root (bukan folder)
        if find "$rp" -mindepth 1 -maxdepth 1 -type f 2>/dev/null | grep -q .; then
          item_ditemukan_di_disk=1
        fi
      elif [ "$tipe_item" == "tree" ]; then
        if [ -d "${rp}/${target_item}" ]; then
          item_ditemukan_di_disk=1
        fi
      elif [ "$tipe_item" == "blob" ]; then
        if [ -f "${rp}/${target_item}" ]; then
          item_ditemukan_di_disk=1
        fi
      fi

```

- sebelum diubah
```bash
      # 2. Inisialisasi bendera status keberadaan fisik di disk lokal Termux
      item_ditemukan_di_disk=0
      
      # 3. Jalankan pengecekan spesifik berdasarkan tipe manifes biner Git
      if [ "$tipe_item" == "tree" ]; then
        # Cek apakah folder fisik benar-benar eksis di penyimpanan
        if [ -d "${rp}/${target_item}" ]; then
          item_ditemukan_di_disk=1
        fi
      elif [ "$tipe_item" == "blob" ]; then
        # Cek apakah file fisik benar-benar eksis di penyimpanan
        if [ -f "${rp}/${target_item}" ]; then
          item_ditemukan_di_disk=1
        fi
      fi

```

---

qa: 
Apakah Anda juga ingin saya merapikan tampilan status baris `/ (Direktori Utama / Root)` di menu utama (baris 619–730) agar perhitungan jumlah file berubah (`status_commit`) untuk `.` hanya menghitung file-file di *root* saja (tidak ikut menghitung perubahan di dalam folder `/bash` yang sudah punya barisnya sendiri)?

























<br>
