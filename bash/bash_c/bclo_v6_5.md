# 

qa: 
Apakah Anda juga ingin saya merapikan tampilan status baris `/ (Direktori Utama / Root)` di menu utama (baris 619–730) agar perhitungan jumlah file berubah (`status_commit`) untuk `.` hanya menghitung file-file di *root* saja (tidak ikut menghitung perubahan di dalam folder `/bash` yang sudah punya barisnya sendiri)?

---

qc: 
```bash
==================================================
          SISTEM SELEKSI SPARSE-CHECKOUT
==================================================
Daftar folder otomatis dari Remote:
Repositori   : ey_rcrapsbash | Branch: main
Status Indeks: [Mode: Indeks Biner]
Penyimpanan  : 754K Total (.git: 652K)
Berkas Aktif : 2 Lokal / 251 Virtual (0-Byte)
--------------------------------------------------
 [1] / (Direktori Utama / Root) [ sudah aktif ] (2 File: +2 -2)
      └─ README.md [Ubah/M] (+1 -1)
      └─ bash/bash_c/README.md [Ubah/M] (+1 -1)
 [2] /bash         [ sudah aktif ] (1 File: +1 -1)
      └─ bash/bash_c/README.md [Ubah/M] (+1 -1)
 [3] /diff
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

```
merapikan tampilan status baris `/ (Direktori Utama / Root)` di menu utama (baris 619–730) agar perhitungan jumlah file berubah (`status_commit`) untuk `.` hanya menghitung file-file di *root* saja (tidak ikut menghitung perubahan di dalam folder `/bash` yang sudah punya barisnya sendiri)

---

aa: 
Agar baris `/ (Direktori Utama / Root)` hanya menghitung perubahan dan sinkronisasi untuk **file-file langsung di *root*** (tidak menumpuk dengan file di dalam `/bash` atau sub-folder lainnya), kita perlu menyaring jalur file yang **tidak mengandung tanda `/`** khusus ketika `item == "."`.

### Kode Perbaikan pada Loop Status Menu Utama (Baris 619–730)

Ganti blok `if [ "$is_aktif" -eq 1 ]; then ... fi` (baris 619–730) dengan kode berikut:

```bash
      if [ "$is_aktif" -eq 1 ]; then
        perubahan_lokal=""
        if [ -e "$target_jalur_fisik" ]; then
          if [ "$item" == "." ]; then
            # Khusus Root (.): Ambil HANYA file langsung di root (tanpa karakter '/')
            perubahan_lokal=$(git -C "$rp" status --porcelain=v1 --untracked-files=all 2>/dev/null | \
              grep -v '^ D' | awk '{path=substr($0,4); gsub(/^"|"$/, "", path); if (index(path, "/") == 0) print $0}')
          else
            perubahan_lokal=$(git -C "$rp" status --porcelain=v1 --untracked-files=all "$item" 2>/dev/null | grep -v '^ D')
          fi
        fi
        
        if [ -n "$perubahan_lokal" ]; then
          # Hitung jumlah file & total baris (+add -del) khusus untuk item/folder ini
          jml_ubah=0
          tot_add=0
          tot_del=0
          
          while IFS= read -r p_line; do
            [ -z "$p_line" ] && continue
            ((jml_ubah++))
            st_xy="${p_line:0:2}"
            f_rel="${p_line:3}"
            f_rel="${f_rel%\"}"
            f_rel="${f_rel#\"}"
            
            if [[ "$st_xy" == "??" ]]; then
              tag_st="${FG_GREEN}[Baru/A]${NC}"
              add_c=$(wc -l < "${rp}/${f_rel}" 2>/dev/null | tr -d '[:space:]')
              add_c=${add_c:-0}
              del_c=0
            elif [[ "$st_xy" =~ D ]]; then
              tag_st="${RED}[Hapus/D]${NC}"
              add_c=0
              del_c=$(git -C "$rp" show "HEAD:${f_rel}" 2>/dev/null | wc -l | tr -d '[:space:]')
              del_c=${del_c:-0}
            else
              tag_st="${FG_YELLOW}[Ubah/M]${NC}"
              num_stat=$(git -C "$rp" diff --numstat HEAD -- "$f_rel" 2>/dev/null | head -n 1)
              add_c=$(echo "$num_stat" | awk '{print $1}')
              del_c=$(echo "$num_stat" | awk '{print $2}')
              [[ ! "$add_c" =~ ^[0-9]+$ ]] && add_c=0
              [[ ! "$del_c" =~ ^[0-9]+$ ]] && del_c=0
            fi
            
            tot_add=$((tot_add + add_c))
            tot_del=$((tot_del + del_c))
            
            if [ "${#detail_perubahan_lines[@]}" -lt 3 ]; then
              detail_perubahan_lines+=("      ${FG_REDUP}└─ ${LIGHT_GRAY}${f_rel} ${tag_st} ${FG_CYAN}(+${add_c} -${del_c})${NC}")
            fi
          done <<< "$perubahan_lokal"
          
          if [ "$jml_ubah" -gt 3 ]; then
            sisa_f=$((jml_ubah - 3))
            detail_perubahan_lines+=("      ${FG_REDUP}└─ ... dan ${sisa_f} file lainnya${NC}")
          fi
          
          status_commit="${FG_YELLOW} (${jml_ubah} File: ${FG_GREEN}+${tot_add} ${RED}-${tot_del}${FG_YELLOW})"
        else
          # --- KONDISI B: SUDAH DI-COMMIT / RESET, BELUM DI-PUSH KE ORIGIN ---
          # Gunakan pathspec ':(top,exclude)*/*' saat item == "." agar hanya memeriksa file root
          if [ "$item" == "." ]; then
            pathspec_args=(-- . ':(exclude)*/*')
          else
            pathspec_args=(-- "$item")
          fi
          
          ahead_check=$(git -C "$rp" rev-list --count "origin/${current_branch}..HEAD" "${pathspec_args[@]}" 2>/dev/null)
          behind_check=$(git -C "$rp" rev-list --count "HEAD..origin/${current_branch}" "${pathspec_args[@]}" 2>/dev/null)
          ahead_check=${ahead_check:-0}
          behind_check=${behind_check:-0}
          
          if [ "$ahead_check" -gt 0 ] || [ "$behind_check" -gt 0 ]; then
            if [ "$ahead_check" -gt 0 ]; then
              sync_badge="+${ahead_check} Commit"
            else
              sync_badge="-${behind_check} Commit"
            fi
            
            declare -A sync_st_map=()
            while IFS=$'\t' read -r st_code f_sync; do
              [ -n "$f_sync" ] && sync_st_map["$f_sync"]="$st_code"
            done < <(git -C "$rp" diff --name-status "origin/${current_branch}" "HEAD" "${pathspec_args[@]}" 2>/dev/null)
            
            jml_sync_f=0
            tot_sync_add=0
            tot_sync_del=0
            
            while IFS=$'\t' read -r s_add s_del s_path; do
              [ -z "$s_path" ] && continue
              ((jml_sync_f++))
              [[ ! "$s_add" =~ ^[0-9]+$ ]] && s_add=0
              [[ ! "$s_del" =~ ^[0-9]+$ ]] && s_del=0
              tot_sync_add=$((tot_sync_add + s_add))
              tot_sync_del=$((tot_sync_del + s_del))
              
              case "${sync_st_map[$s_path]}" in
                A*) tag_s="${FG_GREEN}[Baru/A]${NC}" ;;
                D*) tag_s="${RED}[Hapus/D]${NC}" ;;
                *)  tag_s="${FG_YELLOW}[Ubah/M]${NC}" ;;
              esac
              
              if [ "$jml_sync_f" -le 3 ]; then
                if [ "$ahead_check" -gt 0 ] && [ "$behind_check" -eq 0 ]; then
                  f_commit_info=$(git -C "$rp" log -1 --format="%h %s" "origin/${current_branch}..HEAD" -- "$s_path" 2>/dev/null)
                  [ -z "$f_commit_info" ] && f_commit_info=$(git -C "$rp" log -1 --format="%h %s" HEAD -- "$s_path" 2>/dev/null)
                  push_type_tag="${FG_GREEN}[Push Biasa]${NC}"
                elif [ "$ahead_check" -gt 0 ] && [ "$behind_check" -gt 0 ]; then
                  f_commit_info=$(git -C "$rp" log -1 --format="%h %s" "origin/${current_branch}..HEAD" -- "$s_path" 2>/dev/null)
                  push_type_tag="${FG_YELLOW}[Force Push / Divergen]${NC}"
                else
                  f_commit_info="Mundur ke $(git -C "$rp" rev-parse --short HEAD 2>/dev/null)"
                  push_type_tag="${RED}[Force Push Mundur]${NC}"
                fi
                
                commit_badge=""
                [ -n "$f_commit_info" ] && commit_badge=" ${BLUE}[Commit: ${f_commit_info}]${NC}"
                
                detail_perubahan_lines+=("      ${FG_REDUP}└─ ${LIGHT_GRAY}${s_path} ${tag_s} ${FG_CYAN}(+${s_add} -${s_del})${commit_badge} ${push_type_tag}")
              fi
            done < <(git -C "$rp" diff --numstat "origin/${current_branch}" "HEAD" "${pathspec_args[@]}" 2>/dev/null)
            
            if [ "$jml_sync_f" -gt 3 ]; then
              sisa_sf=$((jml_sync_f - 3))
              detail_perubahan_lines+=("      ${FG_REDUP}└─ ... dan ${sisa_sf} file lainnya${NC}")
            fi
            
            status_commit="${BLUE} (Butuh Sinkronisasi: ${sync_badge} | ${FG_GREEN}+${tot_sync_add} ${RED}-${tot_sync_del}${BLUE})"
          else
            status_commit="${FG_REDUP} (Sinkron)"
          fi
        fi
      fi

```

- sebelum diubah
```bash
      target_jalur_fisik="${rp}/${item}"
      
      if [ "$is_aktif" -eq 1 ]; then
        perubahan_lokal=""
        if [ -e "$target_jalur_fisik" ]; then
          # Membaca manifes biner Git status secara kilat untuk file/folder spesifik ini
          # --porcelain menghasilkan output kosong jika file/folder 100% sinkron dan bersih
          perubahan_lokal=$(git -C "$rp" status --porcelain=v1 --untracked-files=all "$item" 2>/dev/null | grep -v '^ D')
        fi
        
        
        if [ -n "$perubahan_lokal" ]; then
          # Hitung jumlah file & total baris (+add -del) khusus untuk item/folder ini
          jml_ubah=0
          tot_add=0
          tot_del=0
          
          while IFS= read -r p_line; do
            [ -z "$p_line" ] && continue
            ((jml_ubah++))
            st_xy="${p_line:0:2}"
            f_rel="${p_line:3}"
            # Bersihkan tanda kutip jika nama file mengandung spasi
            f_rel="${f_rel%\"}"
            f_rel="${f_rel#\"}"
            
            if [[ "$st_xy" == "??" ]]; then
              tag_st="${FG_GREEN}[Baru/A]${NC}"
              add_c=$(wc -l < "${rp}/${f_rel}" 2>/dev/null | tr -d '[:space:]')
              add_c=${add_c:-0}
              del_c=0
            elif [[ "$st_xy" =~ D ]]; then
              tag_st="${RED}[Hapus/D]${NC}"
              add_c=0
              del_c=$(git -C "$rp" show "HEAD:${f_rel}" 2>/dev/null | wc -l | tr -d '[:space:]')
              del_c=${del_c:-0}
            else
              tag_st="${FG_YELLOW}[Ubah/M]${NC}"
              num_stat=$(git -C "$rp" diff --numstat HEAD -- "$f_rel" 2>/dev/null | head -n 1)
              add_c=$(echo "$num_stat" | awk '{print $1}')
              del_c=$(echo "$num_stat" | awk '{print $2}')
              [[ ! "$add_c" =~ ^[0-9]+$ ]] && add_c=0
              [[ ! "$del_c" =~ ^[0-9]+$ ]] && del_c=0
            fi
            
            tot_add=$((tot_add + add_c))
            tot_del=$((tot_del + del_c))
            
            # Simpan rincian maksimal 3 file pertama agar menu tidak meluber
            if [ "${#detail_perubahan_lines[@]}" -lt 3 ]; then
              detail_perubahan_lines+=("      ${FG_REDUP}└─ ${LIGHT_GRAY}${f_rel} ${tag_st} ${FG_CYAN}(+${add_c} -${del_c})${NC}")
            fi
          done <<< "$perubahan_lokal"
          
          if [ "$jml_ubah" -gt 3 ]; then
            sisa_f=$((jml_ubah - 3))
            detail_perubahan_lines+=("      ${FG_REDUP}└─ ... dan ${sisa_f} file lainnya${NC}")
          fi
          
          status_commit="${FG_YELLOW} (${jml_ubah} File: ${FG_GREEN}+${tot_add} ${RED}-${tot_del}${FG_YELLOW})"
        else
          # --- KONDISI B: SUDAH DI-COMMIT / RESET, BELUM DI-PUSH KE ORIGIN ---
          ahead_check=$(git -C "$rp" rev-list --count "origin/${current_branch}..HEAD" -- "$item" 2>/dev/null)
          behind_check=$(git -C "$rp" rev-list --count "HEAD..origin/${current_branch}" -- "$item" 2>/dev/null)
          ahead_check=${ahead_check:-0}
          behind_check=${behind_check:-0}
          
          if [ "$ahead_check" -gt 0 ] || [ "$behind_check" -gt 0 ]; then
            if [ "$ahead_check" -gt 0 ]; then
              sync_badge="+${ahead_check} Commit"
            else
              sync_badge="-${behind_check} Commit"
            fi
            
            # Kumpulkan status (A/M/D) ke associative array
            declare -A sync_st_map=()
            while IFS=$'\t' read -r st_code f_sync; do
              [ -n "$f_sync" ] && sync_st_map["$f_sync"]="$st_code"
            done < <(git -C "$rp" diff --name-status "origin/${current_branch}" "HEAD" -- "$item" 2>/dev/null)
            
            jml_sync_f=0
            tot_sync_add=0
            tot_sync_del=0
            
            while IFS=$'\t' read -r s_add s_del s_path; do
              [ -z "$s_path" ] && continue
              ((jml_sync_f++))
              [[ ! "$s_add" =~ ^[0-9]+$ ]] && s_add=0
              [[ ! "$s_del" =~ ^[0-9]+$ ]] && s_del=0
              tot_sync_add=$((tot_sync_add + s_add))
              tot_sync_del=$((tot_sync_del + s_del))
              
              case "${sync_st_map[$s_path]}" in
                A*) tag_s="${FG_GREEN}[Baru/A]${NC}" ;;
                D*) tag_s="${RED}[Hapus/D]${NC}" ;;
                *)  tag_s="${FG_YELLOW}[Ubah/M]${NC}" ;;
              esac
              
              # Ambil commit terakhir yang menyentuh file spesifik ini (maksimal 3 file pertama)
              if [ "$jml_sync_f" -le 3 ]; then
                if [ "$ahead_check" -gt 0 ] && [ "$behind_check" -eq 0 ]; then
                  f_commit_info=$(git -C "$rp" log -1 --format="%h %s" "origin/${current_branch}..HEAD" -- "$s_path" 2>/dev/null)
                  [ -z "$f_commit_info" ] && f_commit_info=$(git -C "$rp" log -1 --format="%h %s" HEAD -- "$s_path" 2>/dev/null)
                  push_type_tag="${FG_GREEN}[Push Biasa]${NC}"
                elif [ "$ahead_check" -gt 0 ] && [ "$behind_check" -gt 0 ]; then
                  f_commit_info=$(git -C "$rp" log -1 --format="%h %s" "origin/${current_branch}..HEAD" -- "$s_path" 2>/dev/null)
                  push_type_tag="${FG_YELLOW}[Force Push / Divergen]${NC}"
                else
                  f_commit_info="Mundur ke $(git -C "$rp" rev-parse --short HEAD 2>/dev/null)"
                  push_type_tag="${RED}[Force Push Mundur]${NC}"
                fi
                
                commit_badge=""
                [ -n "$f_commit_info" ] && commit_badge=" ${BLUE}[Commit: ${f_commit_info}]${NC}"
                
                detail_perubahan_lines+=("      ${FG_REDUP}└─ ${LIGHT_GRAY}${s_path} ${tag_s} ${FG_CYAN}(+${s_add} -${s_del})${commit_badge} ${push_type_tag}")
              fi
            done < <(git -C "$rp" diff --numstat "origin/${current_branch}" "HEAD" -- "$item" 2>/dev/null)
            
            if [ "$jml_sync_f" -gt 3 ]; then
              sisa_sf=$((jml_sync_f - 3))
              detail_perubahan_lines+=("      ${FG_REDUP}└─ ... dan ${sisa_sf} file lainnya${NC}")
            fi
            
            status_commit="${BLUE} (Butuh Sinkronisasi: ${sync_badge} | ${FG_GREEN}+${tot_sync_add} ${RED}-${tot_sync_del}${BLUE})"
          else
            status_commit="${FG_REDUP} (Sinkron)"
          fi
        fi
      fi
      
      # 3. CETAK MENU INTERAKTIF BERDASARKAN SPESIFIKASI TIPE OBJEK GIT
      case "$tipe_item" in
        "tree")
          if [ "$item" == "." ]; then
            printf "%b [%d] / (Direktori Utama / Root)%b%b%b\n" "$FG_REDUP" $((i+1)) "$status_aktif" "$status_commit" "$NC"

```

## Apa yang Berubah?

* **Perubahan Belum Di-commit (`status --porcelain`):** Saat `item == "."`, filter `index(path, "/") == 0` membuang semua file di dalam sub-folder (seperti `bash/...`) sehingga hanya menampilkan file langsung di *root* (misal `README.md`).
* **Perubahan Sudah Di-commit (`rev-list` & `diff`):** Menggunakan pathspec bawaan Git `':(exclude)*/*'`, sehingga hitungan `+X Commit` dan rincian `└─` di bawah `/ (Direktori Utama / Root)` murni hanya milik file di *root*.

Apakah Anda juga ingin menyesuaikan deteksi `perubahan_folder` saat menonaktifkan item `/ (Direktori Utama / Root)` di blok `[0-9]*)` (baris 1689–1698) agar peringatan file belum di-commit juga hanya memeriksa file-file di *root* saja (bukan file untracked di dalam `/bash`)?













<br>
