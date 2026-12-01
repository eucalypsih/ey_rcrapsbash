# 

qs: 
└─ bash/bash_c/bclo_v4_5/README.md [Baru/A] (+269 -0) buat mekanisme seperti di menu [iI]) ▶ [14] rs_r/README.md [Ubah/M] (+315 -0) ◀ [ TARGET: u323 ] atau jauh lebih baik

---

aa: 
Untuk memudahkan Anda menyuntikkan atau men-commit file lokal yang sedang berubah (seperti `bash/bash_c/bclo_v4_5/README.md [Baru/A] (+269 -0)`) secara satuan per file dengan UX sorotan `▶ [nomor] file [Baru/A] (+269 -0) ◀ [ TARGET: u323 ]`—persis seperti di menu `[iI]`) bahkan lebih baik karena mendukung file baru (`??`), editan (`M`), maupun penghapusan (`D`)—kita dapat menambahkan menu cepat **`[c]` (Commit File Satuan Interaktif)**.

### Mengapa Ini Jauh Lebih Baik dari Sekadar Commit Massal di `[q]`?

* **Commit Terpisah & Bersih per File:** Jika Anda memiliki 3 file yang berubah, Anda bisa men-commit masing-masing file secara berurutan dengan nomor pesan otomatis (`u335`, `u336`, `u337`) tanpa mencampur semua file ke dalam satu commit.
* **Sorotan Visual Real-Time + Diff Cepat (`[d]`):** Anda bisa mengintip isi perubahan (`git diff`) sebelum men-commit, dan baris yang dipilih langsung disorot dengan `▶ ... ◀ [ TARGET: uXXX ]` lalu ditandai `✓ [ SELESAI ]`.
* **100% Aman 0-Byte:** Menggunakan `git hash-object -w` + `git update-index --add --cacheinfo` secara spesifik hanya untuk 1 file terpilih, sehingga tidak pernah menyentuh file virtual 0-byte lain.

---

## Langkah 1: Tambahkan Opsi Menu `[c]` di Menu Sparse-Checkout

Tambahkan baris berikut di bagian daftar `_menu_opt` (misalnya tepat di atas `_menu_opt "q"`):

```bash
    _menu_opt "c" "$FG_GREEN"  "Commit File Lokal Satuan" "(Plumbing 0-Byte Interaktif)"

```

---

## Langkah 2: Tambahkan Blok `[cC])` di dalam `case "$pilihan" in`

Tempelkan blok `case` lengkap berikut di dalam `case "$pilihan" in` (misalnya tepat di bawah blok `[qQ])`):

```bash
      [cC])
        # =====================================================================
        # FITUR: COMMIT FILE LOKAL SATUAN INTERAKTIF (UX ALA [iI] + PLUMBING)
        # =====================================================================
        raw_local_changes=$(git -C "$rp" status --porcelain=v1 --untracked-files=all 2>/dev/null)
        local_change_items=()

        while IFS= read -r p_line; do
          [ -z "$p_line" ] && continue
          st_xy="${p_line:0:2}"
          f_rel="${p_line:3}"
          f_rel="${f_rel%\"}"
          f_rel="${f_rel#\"}"

          # Abaikan status ' D' palsu dari file virtual 0-byte yang tidak diunduh
          if [[ "$st_xy" == " D" ]]; then
            continue
          fi

          local_change_items+=("${st_xy}|${f_rel}")
        done <<< "$raw_local_changes"

        if [ ${#local_change_items[@]} -eq 0 ]; then
          _o "Tidak ada perubahan file lokal yang perlu di-commit saat ini."
          sleep 1.2
          continue 1
        fi

        # Hitung statistik (+add -del) satu kali untuk semua file berubah
        declare -A c_stat_map=()
        declare -A c_done_log=()

        for entry in "${local_change_items[@]}"; do
          st_xy="${entry%%|*}"
          f_rel="${entry#*|}"
          if [[ "$st_xy" == "??" ]]; then
            a_c=$(wc -l < "${rp}/${f_rel}" 2>/dev/null | tr -d '[:space:]')
            c_stat_map["$f_rel"]="+${a_c:-0} -0"
          elif [[ "$st_xy" =~ D ]]; then
            d_c=$(git -C "$rp" show "HEAD:${f_rel}" 2>/dev/null | wc -l | tr -d '[:space:]')
            c_stat_map["$f_rel"]="+0 -${d_c:-0}"
          else
            ns=$(git -C "$rp" diff --numstat HEAD -- "$f_rel" 2>/dev/null | head -n 1)
            a_c=$(echo "$ns" | awk '{print $1}')
            d_c=$(echo "$ns" | awk '{print $2}')
            [[ ! "$a_c" =~ ^[0-9]+$ ]] && a_c=0
            [[ ! "$d_c" =~ ^[0-9]+$ ]] && d_c=0
            c_stat_map["$f_rel"]="+${a_c} -${d_c}"
          fi
        done

        while true; do
          clear
          _header "COMMIT FILE LOKAL SATUAN (0-BYTE AMAN)" 50 "$FG_CYAN" "$FG_GREEN"
          echo -e "Repositori: ${FG_YELLOW}${r}${NC} | Branch: ${GREEN}${current_branch}${NC}"
          _line "=" 50 "$FG_CYAN"

          for i in "${!local_change_items[@]}"; do
            bg_row="$BG_ZEBRA_1"
            (( i % 2 != 0 )) && bg_row="$BG_ZEBRA_2"

            st_xy="${local_change_items[$i]%%|*}"
            f_path="${local_change_items[$i]#*|}"
            stat_lbl="${c_stat_map[$f_path]:-+0 -0}"

            if [[ "$st_xy" == "??" ]]; then
              st_tag="${FG_GREEN}[Baru/A]"
            elif [[ "$st_xy" =~ D ]]; then
              st_tag="${RED}[Hapus/D]"
            else
              st_tag="${FG_YELLOW}[Ubah/M]"
            fi

            if [ -n "${c_done_log[$f_path]}" ]; then
              printf "%b%b ✓ [%d] %s %b %b(%s) %b[ SELESAI: %s ]%b\033[K%b\n" \
                "$bg_row" "$FG_GREEN" $((i+1)) "$f_path" "$st_tag" "$FG_CYAN" "$stat_lbl" "$FG_GREEN" "${c_done_log[$f_path]}" "${FG_GREEN}${bg_row}" "${NC}"
            else
              printf "%b%b   [%d] %s %b %b(%s)%b\033[K%b\n" \
                "$bg_row" "$FG_REDUP" $((i+1)) "$f_path" "$st_tag" "$FG_CYAN" "$stat_lbl" "${FG_REDUP}${bg_row}" "${NC}"
            fi
          done

          _line "-" 50 "$FG_CYAN"
          echo -e " [d] ${FG_CYAN}Lihat Diff Baris Perubahan File${NC}"
          echo -e " [q] ${FG_GREEN}Selesai & Langsung Sinkron Push ke Remote${NC}"
          echo -e " [b] ${FG_YELLOW}Kembali ke Menu Sparse-Checkout${NC}"
          _line "=" 50 "$FG_CYAN"
          _p "Pilih nomor file untuk di-commit satuan"
          read -r c_pilihan

          [[ "$c_pilihan" =~ ^[bB]$ ]] && break

          if [[ "$c_pilihan" =~ ^[qQ]$ ]]; then
            next_menu_action="q"
            break
          fi

          # Pratinjau Diff Baris
          if [[ "$c_pilihan" =~ ^[dD]$ ]]; then
            _p "Masukkan nomor file yang ingin dilihat diff-nya"
            read -r cd_num
            if [[ "$cd_num" =~ ^[0-9]+$ ]] && [ "$cd_num" -ge 1 ] && [ "$cd_num" -le "${#local_change_items[@]}" ]; then
              t_st="${local_change_items[$((cd_num - 1))]%%|*}"
              t_df="${local_change_items[$((cd_num - 1))]#*|}"
              clear
              if [[ "$t_st" == "??" ]]; then
                _header "ISI FILE BARU: ${t_df}" 50 "$FG_CYAN" "$FG_GREEN"
                cat "${rp}/${t_df}"
              else
                git -C "$rp" diff --color=always HEAD -- "$t_df"
              fi
              _line "=" 50 "$FG_CYAN"
              _p "Tekan [Enter] untuk kembali"
              read -r _
            fi
            continue
          fi

          if [[ "$c_pilihan" =~ ^[0-9]+$ ]] && [ "$c_pilihan" -ge 1 ] && [ "$c_pilihan" -le "${#local_change_items[@]}" ]; then
            sel_idx=$((c_pilihan - 1))
            sel_st="${local_change_items[$sel_idx]%%|*}"
            sel_file="${local_change_items[$sel_idx]#*|}"

            if [ -n "${c_done_log[$sel_file]}" ]; then
              _w "File '${sel_file}' sudah di-commit (${c_done_log[$sel_file]})!"
              sleep 1.2
              continue
            fi

            # Hitung pesan commit otomatis berikutnya (uXXX)
            last_num=$(git -C "$rp" log --format="%s" 2>/dev/null | grep -E "^u[0-9]+$" | head -n 1 | sed 's/^u//')
            if [[ "$last_num" =~ ^[0-9]+$ ]]; then
              auto_msg="u$((last_num + 1))"
            else
              auto_msg="u1"
            fi

            # Gambar ulang daftar dengan tanda sorotan ▶ ... ◀ [ TARGET: uXXX ]
            clear
            _header "COMMIT FILE LOKAL SATUAN (0-BYTE AMAN)" 50 "$FG_CYAN" "$FG_GREEN"
            echo -e "Repositori: ${FG_YELLOW}${r}${NC} | Branch: ${GREEN}${current_branch}${NC}"
            _line "=" 50 "$FG_CYAN"

            for i in "${!local_change_items[@]}"; do
              st_xy="${local_change_items[$i]%%|*}"
              f_path="${local_change_items[$i]#*|}"
              stat_lbl="${c_stat_map[$f_path]:-+0 -0}"

              if [[ "$st_xy" == "??" ]]; then
                st_tag="${FG_GREEN}[Baru/A]"
              elif [[ "$st_xy" =~ D ]]; then
                st_tag="${RED}[Hapus/D]"
              else
                st_tag="${FG_YELLOW}[Ubah/M]"
              fi

              if [ "$i" -eq "$sel_idx" ]; then
                printf "%b%b ▶ [%d] %s %b %b(%s) %b◀ [ TARGET: %s ]%b\033[K%b\n" \
                  "$BG_ZEBRA_2" "$FG_GREEN" $((i+1)) "$f_path" "$st_tag" "$FG_CYAN" "$stat_lbl" "$FG_YELLOW" "$auto_msg" "${FG_GREEN}${BG_ZEBRA_2}" "${NC}"
              elif [ -n "${c_done_log[$f_path]}" ]; then
                bg_row="$BG_ZEBRA_1"
                (( i % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
                printf "%b%b ✓ [%d] %s %b %b(%s) %b[ SELESAI: %s ]%b\033[K%b\n" \
                  "$bg_row" "$FG_GREEN" $((i+1)) "$f_path" "$st_tag" "$FG_CYAN" "$stat_lbl" "$FG_GREEN" "${c_done_log[$f_path]}" "${FG_GREEN}${bg_row}" "${NC}"
              else
                bg_row="$BG_ZEBRA_1"
                (( i % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
                printf "%b%b   [%d] %s %b %b(%s)%b\033[K%b\n" \
                  "$bg_row" "$FG_REDUP" $((i+1)) "$f_path" "$st_tag" "$FG_CYAN" "$stat_lbl" "${FG_REDUP}${bg_row}" "${NC}"
              fi
            done

            _line "=" 50 "$FG_CYAN"
            echo -e "File terpilih  : ${FG_YELLOW}${sel_file}${NC}"
            echo -e "Pesan otomatis: ${GREEN}${auto_msg}${NC}"
            _p "Tekan [Enter] untuk '${auto_msg}', ketik pesan manual, atau 'b' batal"
            read -r pesan_satuan

            [[ "$pesan_satuan" =~ ^[bB]$ ]] && continue
            [ -z "$pesan_satuan" ] && pesan_satuan="$auto_msg"

            _ic "Menyuntikkan '${sel_file}' ke objek commit biner..."

            # Pastikan index bersih sejajar HEAD sebelum menyuntikkan 1 file ini
            parent_id=$(git -C "$rp" rev-parse HEAD 2>/dev/null)
            [ -n "$parent_id" ] && git -C "$rp" read-tree "$parent_id" 2>/dev/null

            if [[ "$sel_st" =~ D ]]; then
              git -C "$rp" update-index --force-remove -- "$sel_file" 2>/dev/null
            else
              new_blob_sha=$(git -C "$rp" hash-object -w -- "${rp}/${sel_file}" 2>/dev/null)
              f_mode="100644"
              [ -x "${rp}/${sel_file}" ] && f_mode="100755"
              git -C "$rp" update-index --add --cacheinfo "${f_mode},${new_blob_sha},${sel_file}" 2>/dev/null
              git -C "$rp" update-index --no-skip-worktree -- "$sel_file" 2>/dev/null
            fi

            tree_id=$(git -C "$rp" write-tree 2>/dev/null)

            if [ -n "$tree_id" ] && [ -n "$parent_id" ]; then
              # Audit pengaman jumlah file agar tidak ada penyusutan massal
              c_before=$(git -C "$rp" ls-tree -r --name-only "$parent_id" 2>/dev/null | wc -l | tr -d '[:space:]')
              c_after=$(git -C "$rp" ls-tree -r --name-only "$tree_id" 2>/dev/null | wc -l | tr -d '[:space:]')
              hilang_cnt=$(( c_before - c_after ))

              if [ "$hilang_cnt" -gt 1 ]; then
                _e "DIBATALKAN: Terdeteksi penyusutan ${hilang_cnt} file virtual!"
                git -C "$rp" read-tree "$parent_id" 2>/dev/null
                _sync_zero_byte_index "$rp"
                sleep 1.5
                continue
              fi

              new_commit_id=$(echo "$pesan_satuan" | git -C "$rp" commit-tree "$tree_id" -S -p "$parent_id" 2>/dev/null)
              if [ -n "$new_commit_id" ]; then
                git -C "$rp" update-ref "refs/heads/${current_branch}" "$new_commit_id"
                git -C "$rp" read-tree "$new_commit_id"
                _sync_zero_byte_index "$rp"

                c_done_log["$sel_file"]="${pesan_satuan} (${new_commit_id:0:7})"
                mapfile -t targets < <(git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null)

                _line "=" 50 "$FG_GREEN"
                _o "BERHASIL: '${sel_file}' di-commit ke [${pesan_satuan}] (${new_commit_id:0:7})"
                _line "-" 50 "$FG_CYAN"
                _p "Tekan [Enter] untuk lanjut"
                read -r _
              else
                _e "Gagal membuat commit-tree (periksa SSH signing key)."
                sleep 1.5
              fi
            else
              _e "Gagal menulis tree biner Git."
             sleep 1.5
            fi
          else
            _an "Pilihan tidak valid."
            sleep 1
          fi
        done
        continue 1
        ;;

```

---

## Alur Kerja & Visual yang Anda Dapatkan
1. Tekan **`[c]`** dari menu sparse-checkout.
2. Pilih nomor file (misal `1`), layar langsung menyorot baris tersebut:
```bash
   ▶ [1] bash/bash_c/bclo_v4_5/README.md [Baru/A] (+269 -0) ◀ [ TARGET: u335 ]

```
3. Tekan `[Enter]`, file langsung ter-commit dengan tanda tangan SSH (`-S`), ditandai `✓ [ SELESAI: u335 (a1b2c3d) ]`, dan Anda bisa langsung menekan `[q]` dari submenu tersebut untuk otomatis melompat ke proses Push ke GitHub.

---

qa: 
Apakah Anda juga ingin menambahkan pintasan cepat dari **menu `[eE])` (Edit File)** atau **menu `[nN])` (Buat File Baru)** agar setelah Anda keluar dari editor `micro`, muncul pertanyaan langsung *"Apakah ingin langsung commit file ini sekarang?"* yang otomatis membuka alur commit satuan di atas?

---










<br>
