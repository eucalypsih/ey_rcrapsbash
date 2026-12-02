# 

qa: 
Apakah Anda ingin agar saat Anda memilih commit urutan ke-2 (misalnya `u338`) tanpa menyertakan `u337` (*cherry-pick push*), skrip juga mendukung **tukar urutan commit secara virtual 0-byte** sebelum di-push ke GitHub?

---

qc: 
ingin agar saat memilih commit urutan ke-2 (misalnya `u338`) tanpa menyertakan `u337` (*cherry-pick push*), skrip juga mendukung **tukar urutan commit secara virtual 0-byte** sebelum di-push ke GitHub

---

aa: 
Untuk memungkinkan Anda memilih **commit urutan ke-2 atau ke-N** (misalnya `u338`) untuk di-push lebih dulu tanpa membawa `u337` (*cherry-pick push*), kita dapat menggunakan teknik **Virtual Reorder / Cherry-Pick Biner 0-Byte** (`git merge-tree --write-tree` + `git commit-tree -S` + `git update-ref`).

## Cara Kerja Mekanisme Virtual Reorder 0-Byte

Misalnya antrean commit lokal Anda adalah `origin/main -> u337 -> u338`, lalu Anda memilih `2` (`u338`) untuk di-push duluan:

1. **Opsi 1 (Push `u338` Saja Lebih Dulu — Tukar Urutan Virtual 0-Byte):**
   * Git menyusun ulang pohon biner commit yang Anda pilih (`u338`) tepat di atas `origin/main` menggunakan `git merge-tree --write-tree --merge-base=<parent_u338> origin/main <SHA_u338>` **(100% di memori objek Git tanpa menyentuh file disk atau status 0-byte)**.
   * Git menandatangani ulang (`commit-tree -S`) `u338` sebagai commit baru di atas `origin/main`, lalu menyusun ulang commit lainnya (`u337`) tepat di atasnya (`origin/main -> u338' -> u337'`).
   * Skrip langsung me-push `u338'` ke GitHub, sementara `u337'` tetap menunggu dengan rapi di antrean lokal Anda.

2. **Opsi 2 (Push Kumulatif `u337` + `u338`):**
   * Mengirim `u337` sekaligus `u338` apa adanya tanpa mengubah urutan.

---

## Kode Lengkap Menu `[pP])` dengan Virtual Cherry-Pick Reorder 0-Byte

Ganti seluruh blok `[pP])` di dalam `case "$pilihan" in` pada `main.sh` dengan kode berikut:

```bash
      [pP])
        # =====================================================================
        # FITUR: PUSH BERTAHAP & TUKAR URUTAN COMMIT VIRTUAL 0-BYTE (REORDER)
        # =====================================================================
        while true; do
          clear
          _header "PILIH URUTAN PUSH KE REMOTE" 50 "$FG_CYAN" "$FG_GREEN"
          echo -e "Repositori: ${FG_YELLOW}${r}${NC} | Branch: ${GREEN}${current_branch}${NC}"
          _line "=" 50 "$FG_CYAN"

          mapfile -t semua_remote < <(git -C "$rp" remote 2>/dev/null)
          behind_cnt=$(git -C "$rp" rev-list --count "refs/heads/${current_branch}..refs/remotes/origin/${current_branch}" 2>/dev/null)
          ahead_cnt=$(git -C "$rp" rev-list --count "refs/remotes/origin/${current_branch}..refs/heads/${current_branch}" 2>/dev/null)
          behind_cnt=${behind_cnt:-0}
          ahead_cnt=${ahead_cnt:-0}

          # KASUS 1: ADA COMMIT LOKAL YANG MAJU (AHEAD > 0)
          if [ "$ahead_cnt" -gt 0 ]; then
            mapfile -t pending_commits < <(git -C "$rp" log --reverse --format="%H|%h|%s" "refs/remotes/origin/${current_branch}..refs/heads/${current_branch}" 2>/dev/null)

            if [ "$behind_cnt" -eq 0 ]; then
              echo -e "Mode Push: ${FG_GREEN}[Push Biasa / Fast-Forward]${NC} (${ahead_cnt} Commit antre)"
            else
              echo -e "Mode Push: ${FG_YELLOW}[Force Push / Divergen]${NC} (+${ahead_cnt} Lokal / -${behind_cnt} Remote)"
            fi
            _line "-" 50 "$FG_CYAN"

            for idx_p in "${!pending_commits[@]}"; do
              IFS='|' read -r p_full p_short p_msg <<< "${pending_commits[$idx_p]}"
              bg_row="$BG_ZEBRA_1"
              (( idx_p % 2 != 0 )) && bg_row="$BG_ZEBRA_2"

              f_list=$(git -C "$rp" diff-tree --no-commit-id --name-only -r "$p_full" 2>/dev/null | paste -sd ", " -)
              [ -z "$f_list" ] && f_list="(commit kosong)"

              if [ "$behind_cnt" -eq 0 ]; then
                p_badge="${FG_GREEN}[Push Biasa]"
              else
                p_badge="${FG_YELLOW}[Force Push]"
              fi

              printf "%b%b [%d] %b%s%b (%s) %b\033[K%b\n" \
                "$bg_row" "$FG_REDUP" $((idx_p+1)) "$FG_CYAN" "$p_short" "${FG_REDUP}${bg_row}" "$p_msg" "$p_badge" "${NC}"
              printf "%b      ${LIGHT_GRAY}└─ File: %s\033[K%b\n" "$bg_row" "$f_list" "${NC}"
            done

            _line "-" 50 "$FG_CYAN"
            echo -e " [a] ${FG_GREEN}Push Semua Sekaligus (${ahead_cnt} Commit)${NC}"
            echo -e " [b] ${FG_YELLOW}Kembali ke Menu Sparse-Checkout${NC}"
            _line "=" 50 "$FG_CYAN"
            _p "Pilih nomor commit yang ingin di-push LEBIH DULU (1-${#pending_commits[@]})"
            read -r p_pilih

            [[ "$p_pilih" =~ ^[bB]$ ]] && break

            target_push_sha=""
            target_push_label=""

            if [[ "$p_pilih" =~ ^[aA]$ ]]; then
              target_push_sha="refs/heads/${current_branch}"
              target_push_label="SEMUA (${ahead_cnt} Commit)"

            elif [[ "$p_pilih" =~ ^[0-9]+$ ]] && [ "$p_pilih" -ge 1 ] && [ "$p_pilih" -le "${#pending_commits[@]}" ]; then
              sel_p=$((p_pilih - 1))
              target_push_sha=$(echo "${pending_commits[$sel_p]}" | cut -d'|' -f1)
              s_sha=$(echo "${pending_commits[$sel_p]}" | cut -d'|' -f2)
              s_msg=$(echo "${pending_commits[$sel_p]}" | cut -d'|' -f3)
              target_push_label="${s_sha} (${s_msg})"

              # JIKA MEMILIH URUTAN KE-2 ATAU LEBIH -> TAWARKAN VIRTUAL REORDER 0-BYTE
              if [ "$sel_p" -gt 0 ]; then
                _line "-" 50 "$FG_YELLOW"
                _w "Anda memilih commit urutan ke-$((sel_p+1)): ${FG_CYAN}${s_sha} (${s_msg})${NC}"
                _menu_opt "1" "$FG_GREEN"  "Push [${s_msg}] SAJA Lebih Dulu" "(Tukar Urutan Virtual 0-Byte)"
                _menu_opt "2" "$FG_CYAN"   "Push Kumulatif (Urutan 1 s/d $((sel_p+1)))" "(Tanpa ubah urutan)"
                _menu_opt "3" "$FG_REDUP"  "Batal"
                _line "-" 50 "$FG_YELLOW"
                _p "Pilih metode push (1/2/3)"
                read -r mode_urutan

                if [ "$mode_urutan" == "1" ]; then
                  trap '' INT
                  _ic "Menukar urutan commit secara biner (0-Byte) di memori objek..."

                  base_tip=$(git -C "$rp" rev-parse "refs/remotes/origin/${current_branch}" 2>/dev/null)
                  [ -z "$base_tip" ] && base_tip=$(git -C "$rp" rev-parse "${pending_commits[0]%%|*}^" 2>/dev/null)

                  # Susun ulang: [target_push_sha] diletakkan paling pertama setelah base_tip
                  reordered_list=("$target_push_sha")
                  for k in "${!pending_commits[@]}"; do
                    [ "$k" -eq "$sel_p" ] && continue
                    reordered_list+=("${pending_commits[$k]%%|*}")
                  done

                  curr_new_parent="$base_tip"
                  new_first_sha=""
                  reorder_ok=1

                  for orig_c in "${reordered_list[@]}"; do
                    orig_parent=$(git -C "$rp" rev-parse "${orig_c}^" 2>/dev/null)
                    orig_msg=$(git -C "$rp" log -1 --format="%B" "$orig_c" 2>/dev/null)

                    # Gabungkan diff commit secara virtual 0-Byte di memori (tanpa sentuh disk)
                    merged_tree=$(git -C "$rp" merge-tree --write-tree --merge-base="$orig_parent" "$curr_new_parent" "$orig_c" 2>/dev/null)
                    if [ -z "$merged_tree" ]; then
                      reorder_ok=0
                      break
                    fi

                    new_c=$(printf "%s" "$orig_msg" | git -C "$rp" commit-tree "$merged_tree" -S -p "$curr_new_parent" 2>/dev/null)
                    if [ -z "$new_c" ]; then
                      reorder_ok=0
                      break
                    fi

                    [ -z "$new_first_sha" ] && new_first_sha="$new_c"
                    curr_new_parent="$new_c"
                  done

                  if [ "$reorder_ok" -eq 1 ] && [ -n "$new_first_sha" ] && [ -n "$curr_new_parent" ]; then
                    git -C "$rp" update-ref "refs/heads/${current_branch}" "$curr_new_parent"
                    git -C "$rp" read-tree "$curr_new_parent"
                    _sync_zero_byte_index "$rp"
                    trap - INT

                    target_push_sha="$new_first_sha"
                    target_push_label="${new_first_sha:0:7} (${s_msg})"
                    _o "Urutan commit berhasil ditukar secara virtual 0-Byte!"
                  else
                    trap - INT
                    _e "Gagal menukar urutan otomatis (kemungkinan konflik baris antar commit)."
                    _an "Gunakan opsi [2] (Push Kumulatif) atau selesaikan terpisah."
                    sleep 2
                    continue
                  fi

                elif [ "$mode_urutan" == "2" ]; then
                  _ic "Melanjutkan push kumulatif urutan 1 s/d $((sel_p+1))..."
                else
                  continue
                fi
              fi
            else
              _an "Pilihan tidak valid."
              sleep 1
              continue
            fi

            # Eksekusi Push sesuai jenisnya (Push Biasa vs Force Push)
            if [ "$behind_cnt" -eq 0 ]; then
              _ic "Menjalankan [Push Biasa] untuk ${target_push_label}..."
              for rm_target in "${semua_remote[@]}"; do
                if git -C "$rp" push -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}" 2>/dev/null; then
                  _o "Push Biasa ke [${rm_target}] SUKSES (${target_push_label})!"
                else
                  _e "Gagal melakukan push ke [${rm_target}]! Periksa jaringan/SSH."
                fi
              done
            else
              log_critical "Riwayat divergen terdeteksi! Diperlukan [Force Push --force-with-lease]."
              _p "Ketik 'FORCE' (huruf besar) untuk konfirmasi"
              read -r konf_fp
              if [ "$konf_fp" == "FORCE" ]; then
                for rm_target in "${semua_remote[@]}"; do
                  _ic "Menjalankan [Force Push] ke ${rm_target} untuk ${target_push_label}..."
                  if git -C "$rp" push --force-with-lease -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}" 2>/dev/null; then
                    _o "Force Push ke [${rm_target}] SUKSES!"
                  else
                    _e "Gagal force-push ke [${rm_target}]!"
                  fi
                done
              else
                _an "Force Push dibatalkan."
              fi
            fi
            sleep 1.2

          # KASUS 2: MUNDUR MURNI PASCA RESET [v]->[r] (AHEAD = 0, BEHIND > 0)
          elif [ "$behind_cnt" -gt 0 ]; then
            head_now=$(git -C "$rp" log -1 --format="%h - %s" HEAD 2>/dev/null)
            echo -e "Mode Push : ${RED}[Force Push Mundur]${NC} (Remote lebih maju ${behind_cnt} commit)"
            echo -e "Target    : ${FG_CYAN}${head_now}${NC}"
            _line "-" 50 "$FG_REDUP"
            _p "Ketik 'FORCE' untuk menyelaraskan Remote mundur ke commit ini (atau 'b' batal)"
            read -r konf_fp_back

            [[ "$konf_fp_back" =~ ^[bB]$ ]] && break

            if [ "$konf_fp_back" == "FORCE" ]; then
              for rm_target in "${semua_remote[@]}"; do
                _ic "Menjalankan [Force Push Mundur] ke ${rm_target}..."
                if git -C "$rp" push --force-with-lease -q "${rm_target}" "refs/heads/${current_branch}" 2>/dev/null; then
                  _o "Force Push Mundur ke [${rm_target}] SUKSES!"
                else
                  _e "Gagal force-push ke [${rm_target}]!"
                fi
              done
              sleep 1.2
              break
            else
              _an "Dibatalkan."
              sleep 1
              break
            fi

          # KASUS 3: SUDAH SINKRON TOTAL
          else
            _o "Seluruh commit sudah sinkron dengan Remote (${current_branch})!"
            sleep 1.2
            break
          fi
          done
          continue 1
          ;;

```

- sebelum diubah
```bash
      [pP])
        # =====================================================================
        # FITUR: PUSH BERTAHAP / PILIH URUTAN COMMIT & JENIS PUSH (BIASA/FORCE)
        # =====================================================================
        while true; do
          clear
          _header "PILIH URUTAN PUSH KE REMOTE" 50 "$FG_CYAN" "$FG_GREEN"
          echo -e "Repositori: ${FG_YELLOW}${r}${NC} | Branch: ${GREEN}${current_branch}${NC}"
          _line "=" 50 "$FG_CYAN"

          mapfile -t semua_remote < <(git -C "$rp" remote 2>/dev/null)
          behind_cnt=$(git -C "$rp" rev-list --count "refs/heads/${current_branch}..refs/remotes/origin/${current_branch}" 2>/dev/null)
          ahead_cnt=$(git -C "$rp" rev-list --count "refs/remotes/origin/${current_branch}..refs/heads/${current_branch}" 2>/dev/null)
          behind_cnt=${behind_cnt:-0}
          ahead_cnt=${ahead_cnt:-0}

          # KASUS 1: ADA COMMIT LOKAL YANG MAJU (AHEAD > 0) -> BISA DIPILIH SATU PER SATU
          if [ "$ahead_cnt" -gt 0 ]; then
            # Urutkan dari commit terlama (--reverse) agar bisa di-push bertahap secara kronologis
            mapfile -t pending_commits < <(git -C "$rp" log --reverse --format="%H|%h|%s" "refs/remotes/origin/${current_branch}..refs/heads/${current_branch}" 2>/dev/null)

            if [ "$behind_cnt" -eq 0 ]; then
              echo -e "Mode Push: ${FG_GREEN}[Push Biasa / Fast-Forward]${NC} (${ahead_cnt} Commit antre)"
            else
              echo -e "Mode Push: ${FG_YELLOW}[Force Push / Divergen]${NC} (+${ahead_cnt} Lokal / -${behind_cnt} Remote)"
            fi
            _line "-" 50 "$FG_CYAN"

            for idx_p in "${!pending_commits[@]}"; do
              IFS='|' read -r p_full p_short p_msg <<< "${pending_commits[$idx_p]}"
              bg_row="$BG_ZEBRA_1"
              (( idx_p % 2 != 0 )) && bg_row="$BG_ZEBRA_2"

              # Ambil file-file yang disentuh pada commit spesifik ini
              f_list=$(git -C "$rp" diff-tree --no-commit-id --name-only -r "$p_full" 2>/dev/null | paste -sd ", " -)
              [ -z "$f_list" ] && f_list="(commit kosong)"

              if [ "$behind_cnt" -eq 0 ]; then
                p_badge="${FG_GREEN}[Push Biasa]"
              else
                p_badge="${FG_YELLOW}[Force Push]"
              fi

              printf "%b%b [%d] %b%s%b (%s) %b\033[K%b\n" \
                "$bg_row" "$FG_REDUP" $((idx_p+1)) "$FG_CYAN" "$p_short" "${FG_REDUP}${bg_row}" "$p_msg" "$p_badge" "${NC}"
              printf "%b      ${LIGHT_GRAY}└─ File: %s\033[K%b\n" "$bg_row" "$f_list" "${NC}"
            done

            _line "-" 50 "$FG_CYAN"
            echo -e " [a] ${FG_GREEN}Push Semua Sekaligus (${ahead_cnt} Commit)${NC}"
            echo -e " [b] ${FG_YELLOW}Kembali ke Menu Sparse-Checkout${NC}"
            _line "=" 50 "$FG_CYAN"
            _p "Pilih nomor commit yang ingin di-push LEBIH DULU (1-${#pending_commits[@]})"
            read -r p_pilih

            [[ "$p_pilih" =~ ^[bB]$ ]] && break

            target_push_sha=""
            target_push_label=""

            if [[ "$p_pilih" =~ ^[aA]$ ]]; then
              target_push_sha="refs/heads/${current_branch}"
              target_push_label="SEMUA (${ahead_cnt} Commit)"
            elif [[ "$p_pilih" =~ ^[0-9]+$ ]] && [ "$p_pilih" -ge 1 ] && [ "$p_pilih" -le "${#pending_commits[@]}" ]; then
              sel_p=$((p_pilih - 1))
              target_push_sha=$(echo "${pending_commits[$sel_p]}" | cut -d'|' -f1)
              s_sha=$(echo "${pending_commits[$sel_p]}" | cut -d'|' -f2)
              s_msg=$(echo "${pending_commits[$sel_p]}" | cut -d'|' -f3)
              target_push_label="${s_sha} (${s_msg})"

              if [ "$sel_p" -gt 0 ]; then
                _w "Catatan: Memilih commit urutan ke-$((sel_p+1)) akan otomatis menyertakan commit di atasnya."
              fi
            else
              _an "Pilihan tidak valid."
              sleep 1
              continue
            fi

            # Eksekusi Push sesuai jenisnya (Push Biasa vs Force Push)
            if [ "$behind_cnt" -eq 0 ]; then
              _ic "Menjalankan [Push Biasa] untuk ${target_push_label}..."
              for rm_target in "${semua_remote[@]}"; do
                if git -C "$rp" push -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}" 2>/dev/null; then
                  _o "Push Biasa ke [${rm_target}] SUKSES (${target_push_label})!"
                else
                  _e "Gagal melakukan push ke [${rm_target}]! Periksa jaringan/SSH."
                fi
              done
            else
              log_critical "Riwayat divergen terdeteksi! Diperlukan [Force Push --force-with-lease]."
              _p "Ketik 'FORCE' (huruf besar) untuk konfirmasi"
              read -r konf_fp
              if [ "$konf_fp" == "FORCE" ]; then
                for rm_target in "${semua_remote[@]}"; do
                  _ic "Menjalankan [Force Push] ke ${rm_target} untuk ${target_push_label}..."
                  if git -C "$rp" push --force-with-lease -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}" 2>/dev/null; then
                    _o "Force Push ke [${rm_target}] SUKSES!"
                  else
                    _e "Gagal force-push ke [${rm_target}]!"
                  fi
                done
              else
                _an "Force Push dibatalkan."
              fi
            fi
            sleep 1.2

          # KASUS 2: MUNDUR MURNI PASCA RESET [v]->[r] (AHEAD = 0, BEHIND > 0)
          elif [ "$behind_cnt" -gt 0 ]; then
            head_now=$(git -C "$rp" log -1 --format="%h - %s" HEAD 2>/dev/null)
            echo -e "Mode Push : ${RED}[Force Push Mundur]${NC} (Remote lebih maju ${behind_cnt} commit)"
            echo -e "Target    : ${FG_CYAN}${head_now}${NC}"
            _line "-" 50 "$FG_REDUP"
            _p "Ketik 'FORCE' untuk menyelaraskan Remote mundur ke commit ini (atau 'b' batal)"
            read -r konf_fp_back

            [[ "$konf_fp_back" =~ ^[bB]$ ]] && break

            if [ "$konf_fp_back" == "FORCE" ]; then
              for rm_target in "${semua_remote[@]}"; do
                _ic "Menjalankan [Force Push Mundur] ke ${rm_target}..."
                if git -C "$rp" push --force-with-lease -q "${rm_target}" "refs/heads/${current_branch}" 2>/dev/null; then
                  _o "Force Push Mundur ke [${rm_target}] SUKSES!"
                else
                  _e "Gagal force-push ke [${rm_target}]!"
                fi
              done
              sleep 1.2
              break
            else
              _an "Dibatalkan."
              sleep 1
              break
            fi

          # KASUS 3: SUDAH SINKRON TOTAL
          else
            _o "Seluruh commit sudah sinkron dengan Remote (${current_branch})!"
            sleep 1.2
            break
          fi
        done
        continue 1
        ;;



```

- sesudah diubah
```bash
      [pP])
        # =====================================================================
        # FITUR: PUSH BERTAHAP & TUKAR URUTAN COMMIT VIRTUAL 0-BYTE (REORDER)
        # =====================================================================
        while true; do
          clear
          _header "PILIH URUTAN PUSH KE REMOTE" 50 "$FG_CYAN" "$FG_GREEN"
          echo -e "Repositori: ${FG_YELLOW}${r}${NC} | Branch: ${GREEN}${current_branch}${NC}"
          _line "=" 50 "$FG_CYAN"

          mapfile -t semua_remote < <(git -C "$rp" remote 2>/dev/null)
          behind_cnt=$(git -C "$rp" rev-list --count "refs/heads/${current_branch}..refs/remotes/origin/${current_branch}" 2>/dev/null)
          ahead_cnt=$(git -C "$rp" rev-list --count "refs/remotes/origin/${current_branch}..refs/heads/${current_branch}" 2>/dev/null)
          behind_cnt=${behind_cnt:-0}
          ahead_cnt=${ahead_cnt:-0}

          # KASUS 1: ADA COMMIT LOKAL YANG MAJU (AHEAD > 0) -> BISA DIPILIH SATU PER SATU
          if [ "$ahead_cnt" -gt 0 ]; then
            # Urutkan dari commit terlama (--reverse) agar bisa di-push bertahap secara kronologis
            mapfile -t pending_commits < <(git -C "$rp" log --reverse --format="%H|%h|%s" "refs/remotes/origin/${current_branch}..refs/heads/${current_branch}" 2>/dev/null)

            if [ "$behind_cnt" -eq 0 ]; then
              echo -e "Mode Push: ${FG_GREEN}[Push Biasa / Fast-Forward]${NC} (${ahead_cnt} Commit antre)"
            else
              echo -e "Mode Push: ${FG_YELLOW}[Force Push / Divergen]${NC} (+${ahead_cnt} Lokal / -${behind_cnt} Remote)"
            fi
            _line "-" 50 "$FG_CYAN"

            for idx_p in "${!pending_commits[@]}"; do
              IFS='|' read -r p_full p_short p_msg <<< "${pending_commits[$idx_p]}"
              bg_row="$BG_ZEBRA_1"
              (( idx_p % 2 != 0 )) && bg_row="$BG_ZEBRA_2"

              # Ambil file-file yang disentuh pada commit spesifik ini
              f_list=$(git -C "$rp" diff-tree --no-commit-id --name-only -r "$p_full" 2>/dev/null | paste -sd ", " -)
              [ -z "$f_list" ] && f_list="(commit kosong)"

              if [ "$behind_cnt" -eq 0 ]; then
                p_badge="${FG_GREEN}[Push Biasa]"
              else
                p_badge="${FG_YELLOW}[Force Push]"
              fi

              printf "%b%b [%d] %b%s%b (%s) %b\033[K%b\n" \
                "$bg_row" "$FG_REDUP" $((idx_p+1)) "$FG_CYAN" "$p_short" "${FG_REDUP}${bg_row}" "$p_msg" "$p_badge" "${NC}"
              printf "%b      ${LIGHT_GRAY}└─ File: %s\033[K%b\n" "$bg_row" "$f_list" "${NC}"
            done

            _line "-" 50 "$FG_CYAN"
            echo -e " [a] ${FG_GREEN}Push Semua Sekaligus (${ahead_cnt} Commit)${NC}"
            echo -e " [b] ${FG_YELLOW}Kembali ke Menu Sparse-Checkout${NC}"
            _line "=" 50 "$FG_CYAN"
            _p "Pilih nomor commit yang ingin di-push LEBIH DULU (1-${#pending_commits[@]})"
            read -r p_pilih

            [[ "$p_pilih" =~ ^[bB]$ ]] && break

            target_push_sha=""
            target_push_label=""

            if [[ "$p_pilih" =~ ^[aA]$ ]]; then
              target_push_sha="refs/heads/${current_branch}"
              target_push_label="SEMUA (${ahead_cnt} Commit)"

            elif [[ "$p_pilih" =~ ^[0-9]+$ ]] && [ "$p_pilih" -ge 1 ] && [ "$p_pilih" -le "${#pending_commits[@]}" ]; then
              sel_p=$((p_pilih - 1))
              target_push_sha=$(echo "${pending_commits[$sel_p]}" | cut -d'|' -f1)
              s_sha=$(echo "${pending_commits[$sel_p]}" | cut -d'|' -f2)
              s_msg=$(echo "${pending_commits[$sel_p]}" | cut -d'|' -f3)
              target_push_label="${s_sha} (${s_msg})"

              if [ "$sel_p" -gt 0 ]; then
                _line "-" 50 "$FG_YELLOW"
                _w "Anda memilih commit urutan ke-$((sel_p+1)): ${FG_CYAN}${s_sha} (${s_msg})${NC}"
                _menu_opt "1" "$FG_GREEN"  "Push [${s_msg}] SAJA Lebih Dulu" "(Tukar Urutan Virtual 0-Byte)"
                _menu_opt "2" "$FG_CYAN"   "Push Kumulatif (Urutan 1 s/d $((sel_p+1)))" "(Tanpa ubah urutan)"
                _menu_opt "3" "$FG_REDUP"  "Batal"
                _line "-" 50 "$FG_YELLOW"
                _p "Pilih metode push (1/2/3)"
                read -r mode_urutan

                if [ "$mode_urutan" == "1" ]; then
                  trap '' INT
                  _ic "Menukar urutan commit secara biner (0-Byte) di memori objek..."

                  base_tip=$(git -C "$rp" rev-parse "refs/remotes/origin/${current_branch}" 2>/dev/null)
                  [ -z "$base_tip" ] && base_tip=$(git -C "$rp" rev-parse "${pending_commits[0]%%|*}^" 2>/dev/null)

                  # Susun ulang: [target_push_sha] diletakkan paling pertama setelah base_tip
                  reordered_list=("$target_push_sha")
                  for k in "${!pending_commits[@]}"; do
                    [ "$k" -eq "$sel_p" ] && continue
                    reordered_list+=("${pending_commits[$k]%%|*}")
                  done

                  curr_new_parent="$base_tip"
                  new_first_sha=""
                  reorder_ok=1

                  for orig_c in "${reordered_list[@]}"; do
                    orig_parent=$(git -C "$rp" rev-parse "${orig_c}^" 2>/dev/null)
                    orig_msg=$(git -C "$rp" log -1 --format="%B" "$orig_c" 2>/dev/null)

                    # Gabungkan diff commit secara virtual 0-Byte di memori (tanpa sentuh disk)
                    merged_tree=$(git -C "$rp" merge-tree --write-tree --merge-base="$orig_parent" "$curr_new_parent" "$orig_c" 2>/dev/null)
                    if [ -z "$merged_tree" ]; then
                      reorder_ok=0
                      break
                    fi

                    new_c=$(printf "%s" "$orig_msg" | git -C "$rp" commit-tree "$merged_tree" -S -p "$curr_new_parent" 2>/dev/null)
                    if [ -z "$new_c" ]; then
                      reorder_ok=0
                      break
                    fi

                    [ -z "$new_first_sha" ] && new_first_sha="$new_c"
                    curr_new_parent="$new_c"
                  done

                  if [ "$reorder_ok" -eq 1 ] && [ -n "$new_first_sha" ] && [ -n "$curr_new_parent" ]; then
                    git -C "$rp" update-ref "refs/heads/${current_branch}" "$curr_new_parent"
                    git -C "$rp" read-tree "$curr_new_parent"
                    _sync_zero_byte_index "$rp"
                    trap - INT

                    target_push_sha="$new_first_sha"
                    target_push_label="${new_first_sha:0:7} (${s_msg})"
                    _o "Urutan commit berhasil ditukar secara virtual 0-Byte!"
                  else
                    trap - INT
                    _e "Gagal menukar urutan otomatis (kemungkinan konflik baris antar commit)."
                    _an "Gunakan opsi [2] (Push Kumulatif) atau selesaikan terpisah."
                    sleep 2
                    continue
                  fi

                elif [ "$mode_urutan" == "2" ]; then
                  _ic "Melanjutkan push kumulatif urutan 1 s/d $((sel_p+1))..."
                else
                  continue
                fi
              fi
            else
              _an "Pilihan tidak valid."
              sleep 1
              continue
            fi

            # Eksekusi Push sesuai jenisnya (Push Biasa vs Force Push)
            if [ "$behind_cnt" -eq 0 ]; then
              _ic "Menjalankan [Push Biasa] untuk ${target_push_label}..."
              for rm_target in "${semua_remote[@]}"; do
                if git -C "$rp" push -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}" 2>/dev/null; then
                  _o "Push Biasa ke [${rm_target}] SUKSES (${target_push_label})!"
                else
                  _e "Gagal melakukan push ke [${rm_target}]! Periksa jaringan/SSH."
                fi
              done
            else
              log_critical "Riwayat divergen terdeteksi! Diperlukan [Force Push --force-with-lease]."
              _p "Ketik 'FORCE' (huruf besar) untuk konfirmasi"
              read -r konf_fp
              if [ "$konf_fp" == "FORCE" ]; then
                for rm_target in "${semua_remote[@]}"; do
                  _ic "Menjalankan [Force Push] ke ${rm_target} untuk ${target_push_label}..."
                  if git -C "$rp" push --force-with-lease -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}" 2>/dev/null; then
                    _o "Force Push ke [${rm_target}] SUKSES!"
                  else
                    _e "Gagal force-push ke [${rm_target}]!"
                  fi
                done
              else
                _an "Force Push dibatalkan."
              fi
            fi
            sleep 1.2

          # KASUS 2: MUNDUR MURNI PASCA RESET [v]->[r] (AHEAD = 0, BEHIND > 0)
          elif [ "$behind_cnt" -gt 0 ]; then
            head_now=$(git -C "$rp" log -1 --format="%h - %s" HEAD 2>/dev/null)
            echo -e "Mode Push : ${RED}[Force Push Mundur]${NC} (Remote lebih maju ${behind_cnt} commit)"
            echo -e "Target    : ${FG_CYAN}${head_now}${NC}"
            _line "-" 50 "$FG_REDUP"
            _p "Ketik 'FORCE' untuk menyelaraskan Remote mundur ke commit ini (atau 'b' batal)"
            read -r konf_fp_back

            [[ "$konf_fp_back" =~ ^[bB]$ ]] && break

            if [ "$konf_fp_back" == "FORCE" ]; then
              for rm_target in "${semua_remote[@]}"; do
                _ic "Menjalankan [Force Push Mundur] ke ${rm_target}..."
                if git -C "$rp" push --force-with-lease -q "${rm_target}" "refs/heads/${current_branch}" 2>/dev/null; then
                  _o "Force Push Mundur ke [${rm_target}] SUKSES!"
                else
                  _e "Gagal force-push ke [${rm_target}]!"
                fi
              done
              sleep 1.2
              break
            else
              _an "Dibatalkan."
              sleep 1
              break
            fi

          # KASUS 3: SUDAH SINKRON TOTAL
          else
            _o "Seluruh commit sudah sinkron dengan Remote (${current_branch})!"
            sleep 1.2
            break
          fi
        done
        continue 1
        ;;



```

---

## Keamanan & Keunggulan Teknis

* **100% Tanpa Menyentuh Disk (`merge-tree --write-tree`):** Penggabungan objek pohon Git berlangsung murni di database objek internal Git. Jika kedua commit menyentuh file berbeda (misalnya `bclo_v4_8/README.md` dan `bclo_v4_9/README.md`), pertukaran urutan sukses instan 100% tanpa menyentuh *working directory* 0-byte.
* **Proteksi Konflik Otomatis:** Jika dua commit menyentuh baris yang sama persis dan berkonflik saat ditukar urutannya, `merge-tree` batal secara bersih tanpa merusak cabang atau indeks lokal Anda.
* **Tanda Tangan SSH Tetap Terjaga (`-S`):** Setiap commit yang disusun ulang otomatis ditandatangani ulang dengan kunci SSH lokal Anda sehingga tetap berstatus *Verified* di GitHub.

---

qa: 
Apakah Anda ingin agar saat memilih **opsi `1` (Push Commit Ini Saja Lebih Dulu)**, pesan commit otomatisnya juga ikut dirapikan nomor urutnya (misal `u338` otomatis menyesuaikan menjadi `u337` dan `u337` menjadi `u338` jika memakai format `u<angka>`), atau tetap mempertahankan pesan commit aslinya?

---

















<br>
