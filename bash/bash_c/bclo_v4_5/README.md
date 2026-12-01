# 

qa: 
Apakah Anda ingin agar label `(Butuh Sinkronisasi)` (saat sudah di-commit lokal tapi belum di-push ke GitHub) juga menampilkan rincian commit/file yang belum di-push dengan format `└─ nama_file (+X -Y)` yang serupa?

---

qc: 
ingin agar label `(Butuh Sinkronisasi)` (saat sudah di-commit lokal tapi belum di-push ke GitHub) juga menampilkan rincian commit/file yang belum di-push dengan format `└─ nama_file (+X -Y)` yang serupa

---

aa: 
Untuk menampilkan rincian commit dan file beserta statistik `(+X -Y)` pada status `(Butuh Sinkronisasi)` —baik saat Anda sudah membuat commit baru `(+N Commit)` maupun setelah melakukan reset mundur `(-N Commit dari [v] -> [r])`—Anda dapat melengkapi blok `else` di dalam pengecekan `status_commit` menggunakan `git diff --numstat` dan `--name-status` terhadap `origin/${current_branch}`.

### Kode Lengkap Blok Pengecekan Status di Menu Sparse-Checkout

Ganti bagian `# 2. VALIDASI STATUS COMMIT & STATISTIK PERUBAHAN REAL-TIME (+X -Y)` (tepat sebelum `# 3. CETAK MENU INTERAKTIF`) dengan kode berikut:

```bash
      # 2. VALIDASI STATUS COMMIT & STATISTIK PERUBAHAN REAL-TIME (+X -Y)
      status_commit=""
      detail_perubahan_lines=()
      target_jalur_fisik="${rp}/${item}"

      if [ "$is_aktif" -eq 1 ]; then
        perubahan_lokal=""
        if [ -e "$target_jalur_fisik" ]; then
          perubahan_lokal=$(git -C "$rp" status --porcelain=v1 --untracked-files=all "$item" 2>/dev/null | grep -v '^ D')
        fi

        if [ -n "$perubahan_lokal" ]; then
          # --- KONDISI A: BELUM DI-COMMIT (WORKING TREE DIRTY) ---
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
          ahead_check=$(git -C "$rp" rev-list --count "origin/${current_branch}..HEAD" -- "$item" 2>/dev/null)
          behind_check=$(git -C "$rp" rev-list --count "HEAD..origin/${current_branch}" -- "$item" 2>/dev/null)
          ahead_check=${ahead_check:-0}
          behind_check=${behind_check:-0}

          if [ "$ahead_check" -gt 0 ] || [ "$behind_check" -gt 0 ]; then
            # Ambil ringkasan commit terakhir pada item ini yang belum sinkron
            if [ "$ahead_check" -gt 0 ]; then
              last_sync_msg=$(git -C "$rp" log -1 --format="%h %s" "origin/${current_branch}..HEAD" -- "$item" 2>/dev/null)
              sync_badge="+${ahead_check} Commit"
            else
              last_sync_msg="Mundur ke $(git -C "$rp" rev-parse --short HEAD 2>/dev/null)"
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

            # Tambahkan baris info commit teratas
            [ -n "$last_sync_msg" ] && detail_perubahan_lines+=("      ${FG_REDUP}└─ ${BLUE}[Commit: ${last_sync_msg}]${NC}")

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

              # Maksimal 3 rincian file (total 4 baris termasuk baris info commit)
              if [ "$jml_sync_f" -le 3 ]; then
                detail_perubahan_lines+=("      ${FG_REDUP}└─ ${LIGHT_GRAY}${s_path} ${tag_s} ${FG_CYAN}(+${s_add} -${s_del})${NC}")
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

```

- sebelum diubah
```bash
          if [ "$jml_ubah" -gt 3 ]; then
            sisa_f=$((jml_ubah - 3))
            detail_perubahan_lines+=("      ${FG_REDUP}└─ ... dan ${sisa_f} file lainnya${NC}")
          fi

          status_commit="${FG_YELLOW} (${jml_ubah} File: ${FG_GREEN}+${tot_add} ${RED}-${tot_del}${FG_YELLOW})"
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

      # 3. CETAK MENU INTERAKTIF BERDASARKAN SPESIFIKASI TIPE OBJEK GIT
      case "$tipe_item" in

```

- sesudah diubah
```bash
          if [ "$jml_ubah" -gt 3 ]; then
            sisa_f=$((jml_ubah - 3))
            detail_perubahan_lines+=("      ${FG_REDUP}└─ ... dan ${sisa_f} file lainnya${NC}")
          fi

          status_commit="${FG_YELLOW} (${jml_ubah} File: ${FG_GREEN}+${tot_add} ${RED}-${tot_del}${FG_YELLOW})"
        else
          # Cek selisih maju (lokal ahead) maupun mundur (hasil reset [v]->[r]) terhadap origin
          ahead_check=$(git -C "$rp" rev-list --count "origin/${current_branch}..HEAD" -- "$item" 2>/dev/null)
          behind_check=$(git -C "$rp" rev-list --count "HEAD..origin/${current_branch}" -- "$item" 2>/dev/null)
          ahead_check=${ahead_check:-0}
          behind_check=${behind_check:-0}

          if [ "$ahead_check" -gt 0 ] || [ "$behind_check" -gt 0 ]; then
            # Ambil ringkasan commit terakhir pada item ini yang belum sinkron
            if [ "$ahead_check" -gt 0 ]; then
              last_sync_msg=$(git -C "$rp" log -1 --format="%h %s" "origin/${current_branch}..HEAD" -- "$item" 2>/dev/null)
              sync_badge="+${ahead_check} Commit"
            else
              last_sync_msg="Mundur ke $(git -C "$rp" rev-parse --short HEAD 2>/dev/null)"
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

            # Tambahkan baris info commit teratas
            [ -n "$last_sync_msg" ] && detail_perubahan_lines+=("      ${FG_REDUP}└─ ${BLUE}[Commit: ${last_sync_msg}]${NC}")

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

              # Maksimal 3 rincian file (total 4 baris termasuk baris info commit)
              if [ "$jml_sync_f" -le 3 ]; then
                detail_perubahan_lines+=("      ${FG_REDUP}└─ ${LIGHT_GRAY}${s_path} ${tag_s} ${FG_CYAN}(+${s_add} -${s_del})${NC}")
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

```



---

## Hasil Visual di Menu Sparse-Checkout
1. Saat file sudah di-commit lokal (`+1 Commit`) dan siap di-push lewat `[q]`:
```bash
 [2] /bash         [ sudah aktif ] (Butuh Sinkronisasi: +1 Commit | +269 -0)
      └─ [Commit: afb6363 u334]
      └─ bash/bash_c/bclo_v4_5/README.md [Baru/A] (+269 -0)

```

2.  Saat pointer branch baru di-reset mundur lewat `[v] -> [r]` (`-2 Commit`):
```bash

```

3. Setelah Anda menekan `[q]` dan menyelesaikan Push / Force-Push:
```bash
 /bash         [ sudah aktif ] (Sinkron)

```





<br>
