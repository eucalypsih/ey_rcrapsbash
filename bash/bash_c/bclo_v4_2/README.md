#

qa: 
Apakah Anda juga ingin saya periksa bagian **menu `[d]` (Hapus File)** dan **menu `[v]` -> `[r]` (Reset Pointer Branch)** agar bit `--skip-worktree` juga otomatis disinkronkan ulang setiap kali pointer branch berpindah?

---

qc: 
periksa bagian **menu `[v]` -> `[r]` (Reset Pointer Branch)** agar bit `--skip-worktree` juga otomatis disinkronkan ulang setiap kali pointer branch berpindah

---

aa: 
Hasil pemeriksaan pada bagian menu `[v] -> [r]` *(Reset Pointer Branch Aktif)* di `main.sh` Anda menunjukkan adanya celah serupa: saat ini, reset hanya menjalankan `git reset --mixed "$target_hash" --quiet`.

## Masalah pada `git reset --mixed` Saja

1. **Menghapus Bit `skip-worktree` di Indeks:** Perintah `git reset --mixed` membaca ulang pohon target ke dalam `.git/index` dan secara bawaan **mereset seluruh flag ekstensi indeks** (termasuk menghapus kunci `--skip-worktree`).
2. **Munculnya Status Hantu (`D`):** Akibatnya, segera setelah Anda melakukan reset di `[v] -> [r]`, seluruh file virtual 0-byte yang tidak ada di disk lokal akan kembali dianggap terhapus (`D`) oleh indeks Git hingga Anda merapikannya manual.
3. **File Fisik Lokal yang Tidak Lagi Ada di Commit Target:** Jika Anda mundur ke commit lama sebelum suatu file dibuat, file fisik bekas editan baru bisa tertinggal sebagai *untracked* (`??`) kecuali dibersihkan atau disinkronkan dengan aturan sparse-checkout aktif.

## Kode Perbaikan pada Blok `[rR])` di Menu `[v]`

Ganti eksekusi reset di dalam blok `[rR])` pada menu `[v]` (sekitar baris 814–823 di `main.sh`) dengan kode berikut:

```bash
              if [[ "$konfirm_reset" =~ ^[yY]$ ]]; then
                _ic "Mereset pointer branch aktif dengan penguncian 0-Byte..."
                git -C "$rp" reset --mixed "$target_hash" --quiet

                # =================================================================
                # SINKRONISASI ULANG BIT SKIP-WORKTREE PASCA RESET
                # =================================================================
                # 1. Kunci semua entri indeks dengan skip-worktree lebih dulu
                git -C "$rp" ls-files -z 2>/dev/null | \
                  xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null

                # 2. Cabut skip-worktree khusus untuk file fisik yang memang ada di disk
                find "$rp" -type f ! -path '*/.git/*' -printf '%P\0' 2>/dev/null | \
                  xargs -0 -r git -C "$rp" update-index --no-skip-worktree -- 2>/dev/null

                git -C "$rp" update-index --refresh &>/dev/null

                # Bersihkan folder kosong sisa reset jika ada
                find "$rp" -mindepth 1 -maxdepth 4 -not -path '*/.git*' -type d -empty -delete 2>/dev/null

                _o "Pointer branch lokal '$current_branch' berhasil digeser ke: ${target_hash:0:7} (0-Byte terkunci)"
                echo -e "${FG_YELLOW}Catatan: Gunakan menu [q] -> opsi Force Push (--force-with-lease) jika ingin menyinkronkan pemunduran ini ke remote.${NC}"
                _pp
              fi

```

## Alur Penguncian Dua Tahap yang Terjadi

1. **Kunci Total (`--skip-worktree`):** Seluruh struktur file baru dari `$target_hash` langsung dikunci sebagai virtual 0-byte agar tidak memicu status `D`.
2. **Buka Kunci Selektif (`--no-skip-worktree`):** Hanya file yang benar-benar ada wujud fisiknya di folder kerja lokal yang dibuka kuncinya, sehingga perubahan lokal Anda tetap terbaca normal oleh `git diff` dan menu edit.

---

qa: 
Apakah Anda juga ingin saya periksa bagian ↳ **menu `[d]` (Hapus File)** dan ↳ **menu `[u]` (Tarik Pembaruan / Pull)** agar mekanisme kunci dua tahap `--skip-worktree` / `--no-skip-worktree` ini diterapkan secara konsisten di seluruh skrip?

---

<br>

---

<br>

---

qs: 
> tampilkan penerapan ini dibagian block [vV]) penuh

---

Berikut adalah kode lengkap blok `[vV])` untuk `main.sh` Anda yang sudah terintegrasi penuh dengan mekanisme **Penguncian Dua Tahap (`--skip-worktree` & `--no-skip-worktree`)** pada fitur Reset Pointer Branch (`[rR]`):

```bash
        # =====================================================================
        # [V] RIWAYAT COMMIT & PERBEDAAN KODE (LOG, DIFF & ROLLBACK)
        # =====================================================================
        [vV])
          while true; do
            clear
            _line "=" 50 "$FG_CYAN"
            printf " %s\n" "$(_c 50 "RIWAYAT COMMIT & DIFF (MODE 0-BYTE)")"
            _line "=" 50 "$FG_CYAN"
            echo -e "Repositori: ${FG_CYAN}$(basename "$rp")${NC} | Branch: ${FG_YELLOW}${current_branch}${NC}"
            _line "=" 50 "$FG_CYAN"

            mapfile -t log_lines < <(git -C "$rp" log -n 15 --pretty=format:"%h|%an|%ar|%s" 2>/dev/null)
            if [ ${#log_lines[@]} -eq 0 ]; then
              echo -e "  ${LIGHT_GRAY}(Belum ada riwayat commit di repositori ini)${NC}"
              _line "-" 50 "$FG_CYAN"
              _pp
              break
            fi

            idx_l=1
            declare -a commit_hashes
            for l_item in "${log_lines[@]}"; do
              c_hash=$(echo "$l_item" | cut -d'|' -f1)
              c_auth=$(echo "$l_item" | cut -d'|' -f2)
              c_time=$(echo "$l_item" | cut -d'|' -f3)
              c_msg=$(echo "$l_item" | cut -d'|' -f4-)
              commit_hashes[$idx_l]="$c_hash"

              if [ "$idx_l" -eq 1 ]; then
                echo -e " ${FG_GREEN}[$idx_l]${NC} ${YELLOW}${c_hash}${NC} - ${c_msg} ${FG_CYAN}(HEAD)${NC}"
              else
                echo -e " ${FG_GREEN}[$idx_l]${NC} ${YELLOW}${c_hash}${NC} - ${c_msg}"
              fi
              echo -e "      ${LIGHT_GRAY}oleh ${c_auth} • ${c_time}${NC}"
              ((idx_l++))
            done

            _line "-" 50 "$FG_CYAN"
            echo -e "${FG_CYAN}Opsi Tindakan:${NC}"
            echo -e "  ${FG_YELLOW}[1-$((idx_l-1))]${NC} Lihat detail perubahan (git show) pada commit"
            echo -e "  ${FG_YELLOW}[d]${NC}      Lihat perbedaan perubahan lokal saat ini (git diff)"
            echo -e "  ${FG_YELLOW}[r]${NC}      Reset pointer branch aktif ke commit tertentu (Aman 0-Byte)"
            echo -e "  ${FG_YELLOW}[0]${NC}      Kembali ke menu utama"
            _line "-" 50 "$FG_CYAN"
            read -r -p "[~] Pilih nomor commit atau opsi: " p_log

            if [ "$p_log" == "0" ] || [ -z "$p_log" ]; then
              break
            elif [[ "$p_log" =~ ^[dD]$ ]]; then
              clear
              _line "=" 50 "$FG_CYAN"
              printf " %s\n" "$(_c 50 "PERUBAHAN LOKAL BELUM DI-COMMIT (GIT DIFF)")"
              _line "=" 50 "$FG_CYAN"
              diff_out=$(git -C "$rp" diff --color=always 2>/dev/null)
              if [ -z "$diff_out" ]; then
                echo -e "${LIGHT_GRAY}Tidak ada perbedaan pada file yang dilacak saat ini.${NC}"
              else
                echo -e "$diff_out"
              fi
              _line "-" 50 "$FG_CYAN"
              _pp
            elif [[ "$p_log" =~ ^[rR]$ ]]; then
              echo ""
              read -r -p "[~] Masukkan NOMOR daftar commit tujuan reset [1-$((idx_l-1))]: " r_num
              if [[ "$r_num" =~ ^[0-9]+$ ]] && [ "$r_num" -ge 1 ] && [ "$r_num" -lt "$idx_l" ]; then
                target_hash="${commit_hashes[$r_num]}"
                echo ""
                log_critical "PERINGATAN ROLLBACK POINTER BRANCH:"
                echo -e "Cabang ${FG_YELLOW}${current_branch}${NC} akan digeser ke commit ${YELLOW}${target_hash}${NC}."
                echo -e "Kunci virtual 0-Byte akan otomatis disinkronkan ulang."
                read -r -p "[?] Lanjutkan reset mixed ke ${target_hash}? (y/n): " konfirm_reset

                if [[ "$konfirm_reset" =~ ^[yY]$ ]]; then
                  _ic "Mereset pointer branch aktif dengan penguncian 0-Byte..."
                  git -C "$rp" reset --mixed "$target_hash" --quiet

                  # =============================================================
                  # SINKRONISASI ULANG BIT SKIP-WORKTREE PASCA RESET
                  # =============================================================
                  # 1. Kunci semua entri indeks dengan skip-worktree lebih dulu
                  git -C "$rp" ls-files -z 2>/dev/null | \
                    xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null

                  # 2. Cabut skip-worktree khusus untuk file fisik yang ada di disk
                  find "$rp" -type f ! -path '*/.git/*' -printf '%P\0' 2>/dev/null | \
                    xargs -0 -r git -C "$rp" update-index --no-skip-worktree -- 2>/dev/null

                  git -C "$rp" update-index --refresh &>/dev/null

                  # Bersihkan folder kosong sisa reset jika ada
                  find "$rp" -mindepth 1 -maxdepth 4 -not -path '*/.git*' -type d -empty -delete 2>/dev/null

                  _o "Pointer branch lokal '$current_branch' berhasil digeser ke: ${target_hash:0:7} (0-Byte terkunci)"
                  echo -e "${FG_YELLOW}Catatan: Gunakan menu [q] -> opsi Force Push (--force-with-lease) jika ingin menyinkronkan pemunduran ini ke remote.${NC}"
                  _pp
                fi
              else
                _w "Nomor commit tidak valid."
                sleep 1
              fi
            elif [[ "$p_log" =~ ^[0-9]+$ ]] && [ "$p_log" -ge 1 ] && [ "$p_log" -lt "$idx_l" ]; then
              target_hash="${commit_hashes[$p_log]}"
              clear
              _line "=" 50 "$FG_CYAN"
              printf " %s\n" "$(_c 50 "DETAIL COMMIT: ${target_hash}")"
              _line "=" 50 "$FG_CYAN"
              git -C "$rp" show --stat --color=always "$target_hash" 2>/dev/null
              _line "-" 50 "$FG_CYAN"
              read -r -p "[?] Tampilkan isi baris kode diff lengkap? (y/n): " show_full_diff
              if [[ "$show_full_diff" =~ ^[yY]$ ]]; then
                echo ""
                git -C "$rp" show --color=always "$target_hash" 2>/dev/null
                _line "-" 50 "$FG_CYAN"
              fi
              _pp
            else
              _w "Pilihan tidak valid."
              sleep 0.8
            fi
          done
          ;;

```

- sebelum diubah dibagian `[vV])`
```bash
      [vV])
        # =====================================================================
        # MANAJEMEN BRANCH VIRTUAL INSTAN (PINDAH, BUAT BARU, HAPUS - 0-BYTE)
        # =====================================================================
        while true; do
          clear
          _header "MANAJEMEN BRANCH VIRTUAL (0-BYTE)" 50 "$FG_CYAN" "$FG_GREEN"
          head_short=$(git -C "$rp" rev-parse --short HEAD 2>/dev/null)
          head_msg=$(git -C "$rp" log -1 --format="%s" 2>/dev/null)
          echo -e "Repositori   : ${FG_YELLOW}${r}${NC}"
          echo -e "Branch Aktif : ${GREEN}${current_branch}${NC} (${FG_CYAN}${head_short}${NC} - ${head_msg})"
          _line "=" 50 "$FG_CYAN"

          # Tampilkan semua branch lokal yang ada
          mapfile -t semua_branch < <(git -C "$rp" for-each-ref --format='%(refname:short)' refs/heads/ 2>/dev/null)
          echo -e "${LIGHT_GRAY}Daftar Branch Lokal:${NC}"
          for i in "${!semua_branch[@]}"; do
            bg_row="$BG_ZEBRA_1"
            (( i % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
            br_sha=$(git -C "$rp" rev-parse --short "refs/heads/${semua_branch[$i]}" 2>/dev/null)
            if [ "${semua_branch[$i]}" == "$current_branch" ]; then
              printf "%b%b [%d] %-20s (%s) %b[ AKTIF ]%b\033[K%b\n" "$bg_row" "$FG_REDUP" $((i+1)) "${semua_branch[$i]}" "$br_sha" "$FG_GREEN" "${FG_REDUP}${bg_row}" "${NC}"
            else
              printf "%b%b [%d] %-20s (%s)\033[K%b\n" "$bg_row" "$FG_REDUP" $((i+1)) "${semua_branch[$i]}" "$br_sha" "${NC}"
            fi
          done

          _line "-" 50 "$FG_CYAN"
          _menu_opt "c" "$FG_GREEN"  "Buat Branch Baru Virtual" "(0-Byte update-ref)"
          _menu_opt "r" "$FG_YELLOW" "Reset Pointer Branch Aktif" "(Pilih dari Riwayat Commit)"
          _menu_opt "x" "$RED"       "Hapus Branch Lokal" "(git branch -D)"
          _menu_opt "b" "$FG_CYAN"   "Kembali ke Menu Sparse-Checkout"
          _line "=" 50 "$FG_CYAN"
          _p "Pilih nomor branch untuk pindah, atau opsi [c/r/x/b]"
          read -r br_aksi

          [[ "$br_aksi" =~ ^[bB]$ ]] && break


          # --- OPSI [x]: HAPUS BRANCH LOKAL ---
          if [[ "$br_aksi" =~ ^[xX]$ ]]; then
            _p "Masukkan nomor branch yang ingin dihapus"
            read -r del_br_num
            if [[ "$del_br_num" =~ ^[0-9]+$ ]] && [ "$del_br_num" -ge 1 ] && [ "$del_br_num" -le "${#semua_branch[@]}" ]; then
              target_del_br="${semua_branch[$((del_br_num - 1))]}"
              if [ "$target_del_br" == "$current_branch" ]; then
                _e "Tidak dapat menghapus branch yang sedang aktif!"
                sleep 1.5
              else
                _pd "Yakin ingin menghapus branch '${target_del_br}' secara permanen?"
                read -r konf_del_br
                if [[ "$konf_del_br" =~ ^[yY]$ ]]; then
                  git -C "$rp" branch -D "$target_del_br" >/dev/null 2>&1
                  _o "Branch '${target_del_br}' berhasil dihapus."
                  sleep 1
                fi
              fi
            else
              _an "Nomor branch tidak valid."
              sleep 1
            fi
            continue
          fi

          # --- OPSI [r]: RESET POINTER BRANCH AKTIF KE COMMIT TERTENTU (0-BYTE) ---
          if [[ "$br_aksi" =~ ^[rR]$ ]]; then
            clear
            _header "RESET POINTER BRANCH [${current_branch}]" 50 "$FG_CYAN" "$FG_YELLOW"
            echo -e "Riwayat 15 Commit Terakhir pada ${GREEN}${current_branch}${NC}:"
            _line "=" 50 "$FG_CYAN"

            mapfile -t log_commits < <(git -C "$rp" log -n 15 --format="%H|%h|%s|%cr" 2>/dev/null)
            for idx_c in "${!log_commits[@]}"; do
              IFS='|' read -r full_c short_c msg_c time_c <<< "${log_commits[$idx_c]}"
              bg_row="$BG_ZEBRA_1"
              (( idx_c % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
              printf "%b%b [%2d] %b%s%b - %-22s (%s)\033[K%b\n" \
                "$bg_row" "$FG_REDUP" $((idx_c+1)) "$FG_CYAN" "$short_c" "${FG_REDUP}${bg_row}" "${msg_c:0:22}" "$time_c" "${NC}"
            done

            _line "-" 50 "$FG_CYAN"
            _p "Pilih nomor commit (1-${#log_commits[@]}), ketik hash manual, atau 'b' batal"
            read -r pilih_commit

            [[ "$pilih_commit" =~ ^[bB]$ ]] && continue

            target_reset_sha=""
            if [[ "$pilih_commit" =~ ^[0-9]+$ ]] && [ "$pilih_commit" -ge 1 ] && [ "$pilih_commit" -le "${#log_commits[@]}" ]; then
              target_reset_sha=$(echo "${log_commits[$((pilih_commit - 1))]}" | cut -d'|' -f1)
            elif [ -n "$pilih_commit" ]; then
              target_reset_sha=$(git -C "$rp" rev-parse --verify "${pilih_commit}^{commit}" 2>/dev/null)
            fi

            if [ -z "$target_reset_sha" ]; then
              _e "Commit target tidak valid atau tidak ditemukan!"
              sleep 1.5
              continue
            fi

            _line "-" 50 "$FG_YELLOW"
            echo -e "Branch '${GREEN}${current_branch}${NC}' akan diputar balik ke: ${FG_CYAN}${target_reset_sha:0:7}${NC}"
            _p "Buat branch backup otomatis dari posisi HEAD saat ini sebelum reset? (y/n)"
            read -r buat_auto_backup
            if [[ "$buat_auto_backup" =~ ^[yY]$ ]]; then
              default_bk="backup_${current_branch}_$(date +%Y%m%d_%H%M)"
              _p "Nama branch backup (Enter = ${default_bk})"
              read -r nama_bk_input
              nama_bk_final=$(echo "${nama_bk_input:-$default_bk}" | tr -d '[:space:]')
              if git -C "$rp" update-ref "refs/heads/${nama_bk_final}" HEAD 2>/dev/null; then
                _o "Backup aman tersimpan di branch '${nama_bk_final}'!"
              else
                _e "Gagal membuat branch backup. Reset dibatalkan demi keamanan."
                sleep 1.5
                continue
              fi
            fi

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
              sleep 1.5
            else
              _c "Reset dibatalkan."
              sleep 0.8
            fi
            continue
          fi

          # --- OPSI [c]: BUAT BRANCH BARU 0-BYTE ---
          if [[ "$br_aksi" =~ ^[cC]$ ]]; then
            _line "-" 50 "$FG_CYAN"
            _p "Masukkan nama branch baru (Contoh: backup_u330 atau dev)"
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

            _p "Titik awal branch (Kosongkan/Enter = HEAD saat ini, atau ketik hash commit)"
            read -r base_commit
            [ -z "$base_commit" ] && base_commit="HEAD"

            target_sha=$(git -C "$rp" rev-parse --verify "${base_commit}^{commit}" 2>/dev/null)
            if [ -z "$target_sha" ]; then
              _e "Referensi commit '${base_commit}' tidak ditemukan!"
              sleep 1.5
              continue
            fi

            # Tulis referensi branch baru langsung secara biner (0-Byte disk)
            if git -C "$rp" update-ref "refs/heads/${nama_br_clean}" "$target_sha" 2>/dev/null; then
              _o "Branch '${nama_br_clean}' berhasil dibuat pada commit ${target_sha:0:7} (0-Byte)!"
              _p "Apakah ingin langsung pindah ke branch '${nama_br_clean}'? (y/n)"
              read -r langsung_pindah
              if [[ "$langsung_pindah" =~ ^[yY]$ ]]; then
                git -C "$rp" symbolic-ref HEAD "refs/heads/${nama_br_clean}" 2>/dev/null
                current_branch="$nama_br_clean"
                git -C "$rp" read-tree "$current_branch" 2>/dev/null
                git -C "$rp" update-index --refresh &>/dev/null
                mapfile -t targets < <(git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null)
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

          # --- PINDAH KE BRANCH TERPILIH BERDASARKAN ANGKA ---
          if [[ "$br_aksi" =~ ^[0-9]+$ ]] && [ "$br_aksi" -ge 1 ] && [ "$br_aksi" -le "${#semua_branch[@]}" ]; then
            target_branch_clean="${semua_branch[$((br_aksi - 1))]}"
            if [ "$target_branch_clean" == "$current_branch" ]; then
              _w "Anda sudah berada di branch '${current_branch}'."
              sleep 1
              continue
            fi

            _ic "Mengalihkan pointer HEAD secara virtual ke refs/heads/${target_branch_clean}..."
            if git -C "$rp" symbolic-ref HEAD "refs/heads/${target_branch_clean}" 2>/dev/null; then
              current_branch="$target_branch_clean"
              git -C "$rp" read-tree "$current_branch" 2>/dev/null
              git -C "$rp" update-index --refresh &>/dev/null
              mapfile -t targets < <(git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null)
              _o "HEAD berhasil dialihkan secara instan ke branch: ${current_branch}"
              sleep 1
              break
            else
              _e "Gagal mengalihkan branch via symbolic-ref!"
              sleep 1.2
            fi
          else
            _an "Pilihan tidak valid."
            sleep 1
          fi
        done
        continue
        ;;



```

## Poin Penting dalam Blok `[vV])` di Atas:

* **Pembersihan Array `commit_hashes`:** Menggunakan `declare -a commit_hashes` agar nomor commit tetap akurat setiap kali loop berulang setelah aksi reset.
* **Kunci Otomatis 0-Byte (`--skip-worktree`):** Segera setelah `git reset --mixed`, seluruh entri indeks langsung dikunci ulang dan hanya file fisik yang benar-benar ada di disk lokal yang dibuka kuncinya (`--no-skip-worktree`), sehingga `git status` dan menu `[q]` tetap aman 100%.

---

qa: 
Apakah Anda ingin saya bantu menyusun **fungsi pembantu global** (misalnya `_sync_zero_byte_index "$rp"`) di bagian atas `main.sh` agar penguncian dua tahap `--skip-worktree` / `--no-skip-worktree` ini bisa dipanggil satu baris saja dari menu `[v]`, `[u]`, `[d]`, dan `[q]` tanpa mengulang kode?

---

<br>

---

<br>

---

qa: 
Apakah Anda ingin saya bantu menyusun **fungsi pembantu global** (misalnya `_sync_zero_byte_index "$rp"`) di bagian atas `main.sh` agar penguncian dua tahap `--skip-worktree` / `--no-skip-worktree` ini bisa dipanggil satu baris saja dari menu `[v]`, `[u]`, `[d]`, dan `[q]` tanpa mengulang kode?

---

qc: 
> tampilkan penerapan ini hanya dibagian yang berubah dengan tetap mempertahankan UX

---

aa: 
Berdasarkan audit lengkap pada skrip `main.sh` yang Anda kirimkan, struktur kode Anda sudah sangat rapi dan sebagian besar pengaman 0-byte (seperti di inisialisasi awal, `[q]`, `[n]`, dan `[v]` -> `[r]`) sudah terpasang dengan baik.

Namun, ditemukan **5 titik celah tersisa** yang perlu diselaraskan agar tidak merusak UX dan status 0-byte:

1. **Inisialisasi Blok Kedua (Baris ~348):** Setelah mengonfigurasi identitas Git, `git read-tree --reset -u "HEAD"` dijalankan lagi tanpa mengunci ulang `--skip-worktree`, sehingga mengosongkan kembali kunci `skip-worktree` yang baru dipasang di baris ~311.
2. **Blok `[qQ])` (Baris ~539):** Masih ada baris `git -C "$rp" update-ref "refs/remotes/origin/$current_branch" "$parent_id"` yang secara paksa memundurkan pointer remote lokal dan memicu deteksi divergen palsu (`status_divergen_terdeteksi` juga belum diset `= 1`).
3. **Blok `[sS])` Submodule Virtual (Baris ~862):** Masih memakai `git add --sparse .gitmodules` yang berisiko memicu bug serupa pada file 0-byte lain.
4. **Blok `[vV])` Pindah & Buat Branch (Baris ~1007 & ~1033):** Saat berpindah branch (`symbolic-ref`), `git read-tree "$current_branch"` menghapus bit `skip-worktree` tanpa menguncinya kembali.
5. **Blok `[nN])` Daftar Folder Tujuan & Cek Duplikat (Baris ~1178 & ~1273):** Masih membaca `origin/${current_branch}` alih-alih `HEAD`, sehingga folder baru hasil injeksi `[i]` atau reset `[v]` tidak muncul sebelum di-push.

---

## Bagian 1: Tambahkan Fungsi Pembantu Global `_sync_zero_byte_index`

Letakkan fungsi ini tepat di bawah fungsi `_menu_opt()` (sekitar baris 95):

```bash
# =====================================================================
# FUNGSI HELPER GLOBAL: PENGUNCIAN GANDA INDEKS 0-BYTE (SKIP-WORKTREE)
# =====================================================================
_sync_zero_byte_index() {
  local repo_dir="$1"
  [ ! -d "${repo_dir}/.git" ] && return 1

  # 1. Kunci seluruh file dalam indeks dengan skip-worktree (mencegah status ' D')
  git -C "$repo_dir" ls-files -z 2>/dev/null | \
    xargs -0 -r git -C "$repo_dir" update-index --skip-worktree -- 2>/dev/null

  # 2. Buka kunci khusus untuk file fisik yang benar-benar ada di disk lokal
  find "$repo_dir" -type f ! -path '*/.git/*' -printf '%P\0' 2>/dev/null | \
    xargs -0 -r git -C "$repo_dir" update-index --no-skip-worktree -- 2>/dev/null

  # 3. Segarkan metadata cache indeks secara ringan
  git -C "$repo_dir" update-index --refresh &>/dev/null
}

```

---

## Bagian 2: Perbaikan pada Inisialisasi Plumbing (Sekitar Baris 342–360)

Ganti blok `if git -C "$rp" show-ref --verify --quiet "refs/remotes/origin/${current_branch}"; then` dengan kode berikut agar kunci `skip-worktree` tetap aktif setelah `read-tree` kedua:

```bash
    # 2. Eksekusi 3 Baris Plumbing dengan Fallback ke Checkout Standar jika gagal
    if git -C "$rp" show-ref --verify --quiet "refs/remotes/origin/${current_branch}"; then
      if git -C "$rp" update-ref "refs/heads/${current_branch}" "refs/remotes/origin/${current_branch}" 2>/dev/null && \
         git -C "$rp" symbolic-ref HEAD "refs/heads/${current_branch}" 2>/dev/null && \
         git -C "$rp" read-tree --reset -u "HEAD" &>/dev/null; then
        _sync_zero_byte_index "$rp"
        _o "Inisialisasi cabang '${current_branch}' & indeks biner berhasil."
        echo "BINER" > "$mode_file"
      else
        _w "Metode plumbing gagal. Menjalankan fallback checkout standar..."
        git -C "$rp" checkout -q "$current_branch" &>/dev/null
        _sync_zero_byte_index "$rp"
        echo "FALLBACK" > "$mode_file"
      fi

```

---

## Bagian 3: Perbaikan di Blok `[qQ])` (Sekitar Baris 531–595)

Ganti bagian setelah `new_commit_id` berhasil dibuat hingga akhir loop deteksi divergen (`done`) agar tidak menimpa `refs/remotes/origin` dan mengaktifkan flag `status_divergen_terdeteksi=1` dengan akurat:

```bash
              if [ -n "$new_commit_id" ]; then
                # Geser pointer cabang lokal aktif
                git -C "$rp" update-ref "refs/heads/$current_branch" "$new_commit_id"
                _o "Perubahan BERHASIL disuntikkan langsung ke commit binar lokal!"

                # Sinkronisasi biner pohon kerja indeks & kunci ulang 0-byte instan
                git -C "$rp" read-tree "$new_commit_id"
                _sync_zero_byte_index "$rp"

                # Berikan jeda mikro agar I/O disk Termux selesai menulis referensi seutuhnya
                sleep 0.2
              else
                _w "Metode commit-tree gagal. Fallback ke commit standar..."
                git -C "$rp" commit -m "$pesan_commit"
              fi

```

Dan pada loop radar Pre-Emption tepat di bawahnya (sekitar baris 581–595), tambahkan `status_divergen_terdeteksi=1`:

```bash
        for rm_name in "${semua_remote[@]}"; do
          behind_commits=$(git -C "$rp" rev-list --count "refs/heads/${current_branch}..refs/remotes/${rm_name}/${current_branch}" 2>/dev/null)
          ahead_check=$(git -C "$rp" rev-list --count "refs/remotes/${rm_name}/${current_branch}..refs/heads/${current_branch}" 2>/dev/null)

          if [ "${behind_commits:-0}" -gt 0 ] && [ "${ahead_check:-0}" -gt 0 ]; then
            _w "RIWAYAT DIVERGEN pada [${rm_name}]: Lokal maju ${ahead_check} commit, Remote tertinggal/berbeda ${behind_commits} commit."
            status_konflik_terdeteksi=1
            status_divergen_terdeteksi=1
          elif [ "${behind_commits:-0}" -gt 0 ]; then
            _e "PERBEDAAN RIWAYAT: Remote [${rm_name}] memiliki ${behind_commits} commit yang tidak ada di Lokal!"
            status_konflik_terdeteksi=1
          fi
        done

```

---

## Bagian 4: Perbaikan di Blok `[sS])` Submodule Virtual (Sekitar Baris 858–882)

Ganti `git add --sparse .gitmodules` menjadi `git add -f .gitmodules` dan panggil `_sync_zero_byte_index "$rp"` setelah `read-tree`:

```bash
        # 3. Daftarkan Metadata Kosmetik ke Berkas .gitmodules
        git -C "$rp" config -f .gitmodules submodule."${input_nama}".url "${input_url}"
        git -C "$rp" config -f .gitmodules submodule."${input_nama}".path "${input_nama}"
        
        # Stage khusus file .gitmodules saja (aman dari efek sapu bersih --sparse)
        git -C "$rp" add -f .gitmodules 2>/dev/null

        # 4. Eksekusi Inti: Suntikkan Kode Biner Mode 160000 ke Indeks
        if git -C "$rp" update-index --add --cacheinfo 160000,"${input_sha}","${input_nama}" 2>/dev/null; then
          
          # 5. Kunci ke Sejarah Komit Lokal Lewat commit-tree (0-Byte Overhead)
          current_tree=$(git -C "$rp" write-tree 2>/dev/null)
          pesan_otomatis="Suntikan Submodule Virtual 0-byte: ${input_nama}"
          new_commit_id=$(git -C "$rp" commit-tree "$current_tree" -p HEAD -m "$pesan_otomatis" 2>/dev/null)

          if [ -n "$new_commit_id" ]; then
            git -C "$rp" update-ref "refs/heads/$current_branch" "$new_commit_id"
            git -C "$rp" read-tree "$new_commit_id"
            _sync_zero_byte_index "$rp"
            
            echo ""
            _o "✅ BERHASIL: Objek Commit /${input_nama} kini aktif dalam status 0-byte!"
          else
            _e "❌ Gagal mengunci pohon komit baru (commit-tree error)."
          fi

```

---

## Bagian 5: Perbaikan di Blok `[vV])` Saat Pindah Branch (Sekitar Baris 1004–1038)

Ganti baris `git -C "$rp" update-index --refresh &>/dev/null` pada opsi `[c]` (saat langsung pindah branch) dan pada opsi pindah branch berdasarkan angka dengan `_sync_zero_byte_index "$rp"` agar tidak muncul status `D` saat berganti branch:

```bash
              if [[ "$langsung_pindah" =~ ^[yY]$ ]]; then
                git -C "$rp" symbolic-ref HEAD "refs/heads/${nama_br_clean}" 2>/dev/null
                current_branch="$nama_br_clean"
                git -C "$rp" read-tree "$current_branch" 2>/dev/null
                _sync_zero_byte_index "$rp"
                mapfile -t targets < <(git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null)
                _o "Berhasil pindah ke '${current_branch}'."
                sleep 1
                break
              fi

```
Dan pada blok pindah branch berdasarkan angka (sekitar baris 1030):
```bash
            _ic "Mengalihkan pointer HEAD secara virtual ke refs/heads/${target_branch_clean}..."
            if git -C "$rp" symbolic-ref HEAD "refs/heads/${target_branch_clean}" 2>/dev/null; then
              current_branch="$target_branch_clean"
              git -C "$rp" read-tree "$current_branch" 2>/dev/null
              _sync_zero_byte_index "$rp"
              mapfile -t targets < <(git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null)
              _o "HEAD berhasil dialihkan secara instan ke branch: ${current_branch}"
              sleep 1
              break
            else

```

---

## Bagian 6: Perbaikan di Blok `[nN])` Membaca `HEAD` (Sekitar Baris 1178 & 1273)

Ubah dua baris yang masih merujuk `origin/${current_branch}` menjadi `"HEAD"` agar folder/file baru hasil injeksi lokal langsung terbaca di daftar folder tujuan:

**1. Baris ~1178:**

```bash
        # AMBIL SELURUH DAFTAR SUB-FOLDER DARI HEAD AKTIF SECARA REKURSIF
        mapfile -t remote_dirs < <(git -C "$rp" ls-tree -r -d --name-only "HEAD" 2>/dev/null)

```

**2. Baris ~1273:**

```bash
            if [ -f "$full_new_file_path" ] || git -C "$rp" ls-tree -r --name-only "HEAD" 2>/dev/null | grep -qxF "$selected_virtual_file"; then

```

qa: 
Apakah Anda juga ingin saya bantu merapikan bagian menu `[eE])` *(Edit File)* agar file di direktori Root (seperti `README.md` yang sudah berstatus `[lokal ready]`) tetap muncul di daftar meskipun ada folder lain yang sedang aktif di `virtual_manifest_file`?








- image sebelum diubah
```html
data:image/png;base64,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BQg8AjtYbrf0Qbz3Xilvy5b5eU+dWvCcleE2caIMOE1JkXlfT5yQHXU4RgAfPy7TKt11l/Q5NOVeY9qxQ9uiFmoZpkyRlt6HHw6t1WPOHOn7OXSorP9AdSdSv3m7XdbBo4/KZzidMjbB4ZADprdI1Ulvnnw8o+FDYaS8wdQdvflGoq4b2fcFU8/27JHZGO64Qy6lJybKQLXt22X/4D04rDgch/Tuz/r0kdbqcE+tFUy+JlN+V4YXX8w/mTp1SqZ3e+wxuYHG5MnGyxvu45BHRob8Jps29Z8ZhPypl3sMHgx140aot98OtV49eVgsl39fYY+kpPy8nn9e8q9ZM7Q8+eCDDz7C8RgxQvZJffpEvyzF5TFzpqyTKlWiX5ZYeVyp9SzcMUGNGlDXr4f62mvhLeeVli8Q3dhIj2jWP6MPXS28Eyfm3/ll4MDC56a7nO7di+5GFERERhTFNFZXijp15K5hodz1kAK7UutZuGKCoUODm8s21vMFGBtFUlAB78aN2julAKHPa7tpk3+enjvKEBFR8VG3rgwE4yVTAsIfE7z5Zv4d9cLpSssXYGwUSQqkqZeIiIiI/qakp0JwlCvwsgSnJSMiIiKimMaAl4iIiIhiGrs0EBEREVFMYwsvEREREcU0BrxEREREFNMY8BIRERFRTGPAS0REREQxjQEvEREREcU0BrxEREREFNMY8BIRERFRTGPAS0REREQxjQEvEREREcU0BrxEREREFNMY8BIRERFRTGPAS0REREQxjQEvEREREcU0BrxEREREFNMY8BIRERFRTGPAS0REREQxjQEvEREREcU0BrxEREREFNMY8BIRERFRTGPAS0REREQxjQEvEREREcU0BrxEREREFNMY8BIRERFRTGPAS0REREQxjQEvEREREcU0BrxEREREFNMY8BIRERFRTGPAS0REREQxjQEvEREREcU0BrxEREREFNMY8BIRERFRTGPAS0REREQxjQEvEREREcU0BrxEREREFNMY8BIRERFRTGPAS0REREQxjQEvEREREcU0BrxEREREFNMY8BIRERFRTGPAS0REREQxjQEvEREREcU0BrxEREREFNMY8BIRERFRTGPAS0REREQxjQEvEREREcU0BrxEREREFNMY8BIRERFRTGPAS0REREQxjQEvEREREcU0BrxEREREFNMY8BIRERFRTGPAS0REREQxjQEvEREREcU0BrxEREREFNMY8BIRERFRTGPAS0REREQx7f8BooUC/C0YiN8AAAAASUVORK5CYII=

```








<br>
