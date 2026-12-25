


qs: 
apakah akan lebih baik kalo tersedia opsi di main.sh yang mengarahkan ke misal satu folder $HOME/micro atau $HOME/project_lain, tujuannya biar flexibel

---

as: 
**Ya, ide tersebut sangat bagus dan jauh lebih fleksibel—terutama untuk alur kerja multi-proyek di Termux.**

Dengan menambahkan opsi ekspor/sinkronisasi folder eksternal (misalnya ke `$HOME/micro` atau `$HOME/project_lain`) langsung di `main.sh`, Anda mendapat **3 keuntungan utama**:

1. **Menjaga `$rp` (`ey_rcrapsbash`) Tetap Ramping & 0-Byte:** Proses kompilasi berat seperti `go build`, `go generate`, atau unduhan cache build Go terjadi di luar `$rp` (`$HOME/micro`), sehingga tidak mengotori indeks Git utama maupun memicu peringatan *untracked files*.
2. **Isolasi Akar Proyek (*Project Root*):** Untuk proyek Go seperti `micro`, perintah `go build` dan `patch -p1` wajib dijalankan di direktori yang memiliki `go.mod` sebagai root—mengekspornya ke `$HOME/micro` membuat path dan `go.mod` langsung pas tanpa perlu `cd` manual berulang kali.
3. **Alur Kerja Dua Arah (*Round-Trip*) yang Fleksibel:**
   * **Arah Keluar (`$rp/<folder>` → `$HOME/<tujuan>`):** Mengekspor folder proyek dari repositori sparse-checkout Anda ke folder kerja luar (misalnya `$HOME/micro`) untuk dikompilasi/diuji.
   * **Arah Masuk (`$HOME/<tujuan>` → `$rp/<folder>`):** Menyinkronkan kembali hasil perubahan dari folder kerja luar masuk ke cabang aktif di `$rp` (dengan pembersihan `.git` nested otomatis) sebelum di-commit secara 0-Byte.

---

### Integrasi Opsi `[x]` Ekspor / Sinkronisasi Folder Kerja Luar di `main.sh`

Anda bisa menambahkan satu opsi menu **`[x]` Ekspor / Sinkronisasi ke Folder Kerja Luar (`$HOME/...`)** di dalam menu sparse-checkout `main.sh`:

**1. Tambahkan Baris Menu (di bawah opsi `[i]`)**

```bash
    _menu_opt "i" "$FG_GREEN" "Injeksi File 0-Byte dari Branch Lain" "(cacheinfo)"
    _menu_opt "x" "$FG_CYAN"  "Ekspor / Sinkron ke Folder Kerja Luar" "(\$HOME/...)"

```

**2. Tambahkan Handler `case [xX])`**

```bash
      [xX])
        # =====================================================================
        # FITUR: EKSPOR / SINKRONISASI DUA ARAH DENGAN FOLDER KERJA LUAR ($HOME)
        # =====================================================================
        clear
        _header "EKSPOR / SINKRON FOLDER KERJA LUAR" 50 "$FG_CYAN" "$FG_GREEN"
        echo -e "Repositori : ${FG_YELLOW}${r}${NC} | Branch: ${GREEN}${current_branch}${NC}"
        _line "=" 50 "$FG_CYAN"
        _menu_opt "1" "$FG_CYAN"  "Ekspor Folder dari Repo -> \$HOME/<tujuan>" "(Untuk Build / Uji Coba)"
        _menu_opt "2" "$FG_GREEN" "Tarik Masuk \$HOME/<asal> -> Repo Ini" "(Siap Commit 0-Byte)"
        _menu_opt "b" "$FG_YELLOW" "Kembali ke Menu Sparse-Checkout"
        _line "=" 50 "$FG_CYAN"
        _p "Pilih mode arah sinkronisasi (1/2/b)"
        read -r arah_sync
        
        [[ "$arah_sync" =~ ^[bB]$ ]] && continue 1
        
        if [[ "$arah_sync" != "1" && "$arah_sync" != "2" ]]; then
          _an "Pilihan tidak valid."
          sleep 1
          continue 1
        fi
        
        # Pilih folder target di dalam repositori ($rp)
        mapfile -t repo_dirs < <(
          {
            git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null | awk -F'\t' '$1 == "tree" {print $2}'
            find "$rp" -mindepth 1 -maxdepth 1 -type d ! -name '.git' -printf '%f\n' 2>/dev/null
          } | sort -u
        )
        
        _line "-" 50 "$FG_CYAN"
        echo -e "${LIGHT_GRAY}Daftar folder proyek di repositori ini:${NC}"
        for idx_d in "${!repo_dirs[@]}"; do
          printf " [%2d] /%s\n" $((idx_d+1)) "${repo_dirs[$idx_d]}"
        done
        echo -e " [n]  Ketik nama folder baru secara manual"
        _line "-" 50 "$FG_CYAN"
        _p "Pilih nomor folder di repo, atau [n]"
        read -r pilih_sub
        
        sub_name=""
        if [[ "$pilih_sub" =~ ^[nN]$ ]]; then
          _p "Masukkan nama folder di repo (Misal: micro)"
          read -r sub_name
          sub_name=$(echo "$sub_name" | sed 's|^/||; s|/$||' | tr -d '[:space:]')
        elif [[ "$pilih_sub" =~ ^[0-9]+$ ]] && [ "$pilih_sub" -ge 1 ] && [ "$pilih_sub" -le "${#repo_dirs[@]}" ]; then
          sub_name="${repo_dirs[$((pilih_sub - 1))]}"
        fi
        
        if [ -z "$sub_name" ]; then
          _e "Nama folder tidak valid!"
          sleep 1.2
          continue 1
        fi
        
        default_ext="${HOME}/${sub_name}"
        _p "Jalur folder luar (Enter = ${default_ext})"
        read -r input_ext_dir
        ext_dir="${input_ext_dir:-$default_ext}"
        ext_dir="${ext_dir/#\~/$HOME}"
        
        if [ "$arah_sync" == "1" ]; then
          # --- ARAH 1: REPO -> FOLDER LUAR ($HOME/...) ---
          _ic "Mengekspor '/${sub_name}' ke '${ext_dir}' (dari HEAD + lokal)..."
          mkdir -p "$ext_dir"
          
          # 1. Ekstrak seluruh isi folder dari objek biner HEAD (tanpa mengotori disk $rp)
          if git -C "$rp" cat-file -e "HEAD:${sub_name}" 2>/dev/null; then
            git -C "$rp" archive "HEAD:${sub_name}" | tar -x -C "$ext_dir"
          fi
          
          # 2. Timpa dengan file fisik lokal jika sedang diedit di disk $rp
          if [ -d "${rp}/${sub_name}" ]; then
            cp -af "${rp}/${sub_name}/." "$ext_dir/"
          fi
          
          _o "Berhasil diekspor ke: ${ext_dir}"
          _ic "Anda bisa langsung membuka & mem-build proyek di '${ext_dir}'!"
          _pp
        else
          # --- ARAH 2: FOLDER LUAR ($HOME/...) -> REPO ---
          if [ ! -d "$ext_dir" ]; then
            _e "Folder sumber '${ext_dir}' tidak ditemukan!"
            sleep 1.5
            continue 1
          fi
          
          _pd "Tarik isi '${ext_dir}' masuk ke '${rp}/${sub_name}'?"
          read -r konf_tarik
          if [[ "$konf_tarik" =~ ^[yY]$ ]]; then
            _ic "Menyalin berkas ke '${rp}/${sub_name}' (mengabaikan .git nested)..."
            mkdir -p "${rp}/${sub_name}"
            
            # Salin seluruh isi kecuali folder .git milik sub-proyek luar
            tar --exclude='.git' -cf - -C "$ext_dir" . | tar -xf - -C "${rp}/${sub_name}"
            
            # Daftarkan ke virtual_manifest_file agar langsung berstatus [ sudah aktif ]
            if ! grep -qx "$sub_name" "$virtual_manifest_file" 2>/dev/null; then
              echo "$sub_name" >> "$virtual_manifest_file"
            fi
            
            _refresh_targets "$rp"
            _o "Berhasil ditarik ke '/${sub_name}'! Gunakan [c] atau [q] untuk merekam commit."
            sleep 1.5
          fi
        fi
        continue 1
        ;;
        
        

```

**Contoh Penggunaan Praktis dengan Alur Anda**

1. **Kerjakan & Build di `$HOME/micro`:** Lakukan `git fetch 8ceb287`, terapkan 25 patch Lua, dan uji `make build` dengan leluasa di `$HOME/micro`.
2. **Tarik ke Cabang `micro`:** Masuk ke `main.sh` → pilih cabang `micro` via `[v]` → tekan `[x]` → pilih `[2]` *(Tarik Masuk `$HOME/micro` → Repo Ini)*. Skrip otomatis menyalin semua file sambil mengabaikan `$HOME/micro/.git`, lalu Anda tinggal tekan `[q]` (atau `[c]`) untuk merekamnya ke cabang `micro` dalam mode 0-Byte.
3. **Build Ulang Kapan Saja:** Saat ingin mengompilasi lagi di lain waktu, tekan `[x]` → pilih `[1]` *(Ekspor Folder dari Repo → `$HOME/micro`)*, dan seluruh source code langsung diekstrak dari objek biner Git tanpa membebani ruang penyimpanan `$rp`.

Apakah Anda ingin saya juga menambahkan fitur **daftar path favorit tersimpan** (misalnya otomatis mengingat bahwa `/micro` terhubung ke `$HOME/micro` dan `/project_lain` ke `$HOME/project_lain`) di dalam opsi `[x]` tersebut?

---



---



---

qs: 
```bash
==================================================
          SISTEM SELEKSI SPARSE-CHECKOUT
==================================================
Daftar folder otomatis dari Remote:
Repositori   : ey_rcrapsbash | Branch: micro-v2015-8ceb2874bc76c906977a4ad418cad8a061c018dd
Status Indeks: [Mode: Indeks Biner]
Penyimpanan  : 1.8M Total (.git: 1.5M)
Berkas Aktif : 10 Lokal / 265 Virtual (0-Byte)
--------------------------------------------------
 [1] / (Direktori Utama / Root)
 [2] /bash         [ sudah aktif ] (1 File: +174 -0)
      └─ /bash/bash_c/bclo_v6_9_x.md [Baru/A] (+174 -0)
 [3] /diff
 [4] /et_micro
 [5] /ftp
 [6] /gdb
 [7] /gef
 [8] /git
 [9] /go_r         [ sudah aktif ] (Sinkron)
 [10] /micro        [ sudah aktif ] (Sinkron)
 [11] /re
 [12] /rename
 [13] /rs
 [14] /rs_c
 [15] /rs_r
 [16] /search
 [17] /sed
 [18] /tar
 [19] /u_pwd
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
 [x] Ekspor / Sinkron ke Folder Kerja Luar ($HOME/...)
 [q] Keluar & Terapkan Perubahan (Checkout)
 [b] Kembali ke Menu Pilih Repositori Utama
==================================================
[~] Masukkan pilihan Anda:

```
sudah berhasil dibuat tapi kenapa tidak kosong kalo kosong kan tinggal masuk menu [vV] -> [xX] untuk mengisinya dengan FETCH yang ada di dalam folder micro

---

as: 
Cabang baru tersebut tidak kosong karena opsi **`[c]` Buat Branch Baru Virtual** di `main.sh` memang menyalin titik commit terakhir (`HEAD = 27b6402`) dari branch `main` beserta seluruh riwayat commit dan 265 file virtualnya.

Jika Anda ingin cabang baru ini benar-benar kosong dari nol (*orphan branch* — 0 commit & 0 file) sehingga hanya berisi proyek `micro` saja saat di-push:

### 1. Cara Mengosongkan Cabang Ini Sekarang (Plumbing 0-Byte)

Jalankan perintah berikut di terminal (di dalam folder repositori `ey_rcrapsbash`):

```bash
# 1. Buat pohon objek kosong murni (empty tree SHA: 4b825dc642cb6eb9a060e54bf8d69288fbee4904)
EMPTY_TREE=$(git hash-object -t tree /dev/null)

# 2. Buat commit akar (root commit tanpa parent) di cabang micro-v2015-...
INIT_COMMIT=$(echo "Initial empty branch for micro v2.0.15" | git commit-tree "$EMPTY_TREE" -S)

# 3. Arahkan cabang aktif ke commit kosong tersebut & bersihkan indeks virtual
git update-ref "refs/heads/$(git symbolic-ref --short HEAD)" "$INIT_COMMIT"
git read-tree "$INIT_COMMIT"

```

*(Catatan: sebelum menjalankan perintah di atas, amankan dulu file baru `/bash/bash_c/bclo_v6_9_x.md` jika memang milik branch `main`, lalu susutkan folder `/bash`, `/go_r`, `/micro` lama via menu `main.sh` agar tidak ikut terbawa ke cabang kosong).*

### 2. Tambahkan Opsi "Branch Kosong (Orphan 0-Byte)" di Menu `[v]` -> `[c]` `main.sh`

Agar ke depan Anda bisa langsung memilih apakah cabang baru menyalin `HEAD` atau kosong total (0 commit & 0 file) dari dalam `main.sh`, ganti bagian pembuatan branch di blok `if [[ "$br_aksi" =~ ^[cC]$ ]]; then` dengan kode berikut:

```bash
          # --- OPSI [c]: BUAT BRANCH BARU 0-BYTE (NORMAL / ORPHAN KOSONG) ---
          if [[ "$br_aksi" =~ ^[cC]$ ]]; then
            _line "-" 50 "$FG_CYAN"
            _p "Masukkan nama branch baru (Contoh: micro-v2015 atau dev)"
            read -r nama_br_baru
            nama_br_clean=$(echo "$nama_br_baru" | tr -d '[:space:]')
            
            if [ -z "$nama_br_clean" ]; then
              _e "Nama branch tidak boleh kosong!"
              sleep 1
              continue
            fi
            
            if git -C "$rp" show-ref --verify --quiet "refs/heads/${nama_br_clean}"; then
              _w "Branch '${nama_br_clean}' sudah ada!"
              sleep 1.2
              continue
            fi
            
            _menu_opt "1" "$FG_GREEN" "Salin dari HEAD saat ini" "(Mewarisi riwayat & file virtual)"
            _menu_opt "2" "$FG_CYAN"  "Branch Kosong Total (Orphan)" "(0 Commit & 0 File dari nol)"
            _p "Pilih jenis branch baru (1/2, Enter = 1)"
            read -r tipe_br_baru
            
            if [ "$tipe_br_baru" == "2" ]; then
              empty_tree=$(git -C "$rp" hash-object -t tree /dev/null 2>/dev/null)
              target_sha=$(echo "Initial empty branch: ${nama_br_clean}" | git -C "$rp" commit-tree "$empty_tree" -S 2>/dev/null)
              if [ -z "$target_sha" ]; then
                _e "Gagal membuat root commit kosong (periksa SSH signing key)."
                sleep 1.5
                continue
              fi
            else
              _p "Titik awal branch (Kosongkan/Enter = HEAD saat ini, atau ketik hash commit)"
              read -r base_commit
              [ -z "$base_commit" ] && base_commit="HEAD"
              
              target_sha=$(git -C "$rp" rev-parse --verify "${base_commit}^{commit}" 2>/dev/null)
              if [ -z "$target_sha" ]; then
                _e "Referensi commit '${base_commit}' tidak ditemukan!"
                sleep 1.5
                continue
              fi
            fi
            
            if git -C "$rp" update-ref "refs/heads/${nama_br_clean}" "$target_sha" 2>/dev/null; then
              _o "Branch '${nama_br_clean}' berhasil dibuat pada commit ${target_sha:0:7} (0-Byte)!"
              _p "Apakah ingin langsung pindah ke branch '${nama_br_clean}'? (y/n)"
              read -r langsung_pindah
              if [[ "$langsung_pindah" =~ ^[yY]$ ]]; then
                git -C "$rp" symbolic-ref HEAD "refs/heads/${nama_br_clean}" 2>/dev/null
                current_branch="$nama_br_clean"
                git -C "$rp" read-tree "$current_branch" 2>/dev/null
                _sync_zero_byte_index "$rp"
                _refresh_targets "$rp"
                _o "Berhasil pindah ke '${current_branch}'."
                sleep 1
                break
              fi
            else
              _e "Gagal membuat branch '${nama_br_clean}'."
            fi
            sleep 1.2
            continue
          fi

```

Setelah cabang menjadi kosong total, Anda tinggal masuk ke `[x]` → *(Tarik Masuk `$HOME/micro` → Repo Ini)* untuk mengisi dan meng-commit versi asli `8ceb287` sebagai commit pertama, diikuti hasil patch Lua sebagai commit kedua.

Apakah Anda ingin menerapkan pembaruan **Branch Kosong Total (Orphan)** tersebut ke `main.sh` sekarang?
















<br>
