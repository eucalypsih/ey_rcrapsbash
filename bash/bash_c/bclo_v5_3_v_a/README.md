# 

qs: 
mendeteksi 1 commits yang melibatkan 2 file atau lebih, dari daftar log yang ada di remote, rekomendasikan sebaiknya fitur ini di taruh di menu mana

---

aa: 
Untuk mendeteksi commit multi-file (≥ 2 file) **dari daftar log yang sudah ada di remote**, lokasi terbaik adalah di dalam **Sub-Menu `[v]` *(Manajemen Branch)* dengan opsi `[a]` *(Audit & Split Multi-File Remote)*** atau langsung terintegrasi pada tampilan daftar log branch di `[v]`.

## Mengapa Sub-Menu `[v]` *(Manajemen Branch)* Adalah Tempat Terbaik?

1. **Cakupan Riwayat Penuh (`origin/branch`):** Sub-menu `[p]` hanya membaca antrean lokal yang *belum* di-push (`origin/branch..HEAD`), sehingga hasilnya kosong jika commit sudah ada di remote. Sebaliknya, `[v]` memang didesain untuk membaca daftar log riwayat branch secara keseluruhan.
2. **Satu Tempat dengan Operasi Penulisan Ulang Riwayat (*History Rewrite*):** Memecah commit yang sudah ada di remote pasti memerlukan penulisan ulang riwayat lokal diikuti Force Push (`--force-with-lease`). Menu `[v]` sudah memiliki pola kerja tersebut (seperti fitur *Reset Mundur* yang kemudian diarahkan ke `[p]` untuk Force Push).
3. **Menjaga Menu Utama Tetap Bersih:** Tidak perlu menambah huruf baru di layar utama Sparse-Checkout yang sudah padat.

---

## Perbandingan Lokasi Penempatan (Khusus Log Remote)

| Lokasi Menu | Kelebihan | Kekurangan |
| :--- | :--- | :--- |
| **Sub-Menu `[v]` (Rekomendasi)** | Membaca riwayat penuh `refs/remotes/origin/<branch>`, satu ekosistem dengan *Reset/Rewrite* riwayat branch. | Memerlukan konfirmasi ekstra karena setelah di-split wajib diikuti *Force Push* ke remote. |
| **Sub-Menu `[p]` *(Push Bertahap)*** | Sudah punya kode *Split 0-Byte*. | Secara default hanya memindai commit `ahead_cnt > 0` (belum di-push), tidak memindai log remote. |
| **Menu Utama (`[g]` Log atau huruf baru)** | Langsung terlihat di layar utama. | Memperpadat layar utama dan mencampur menu tampilan (*read-only*) dengan operasi destruktif (*rewrite history*). |

---

## Alur Kerja yang Disarankan di Dalam `[v]`

1. **Deteksi Otomatis Saat Masuk `[v]`:** Skrip memindai riwayat commit pada `refs/remotes/origin/${current_branch}` (misalnya 20–50 commit terakhir atau seluruh riwayat) dan menghitung file per commit (`git diff-tree --no-commit-id --name-only -r <sha> | wc -l`).
2. **Notifikasi Peringatan di Header `[v]`:** Jika ditemukan commit dengan ≥ 2 file di remote, muncul banner peringatan:
   `[!] Terdeteksi N commit multi-file di Remote (Contoh: abc1234 - 2 file)`
   beserta tombol aksi `[s] Audit & Split Multi-File Remote (0-Byte)`.
3. **Eksekusi & Sinkronisasi:** Saat pengguna memilih commit tersebut untuk dipecah, skrip memecahnya secara biner 0-byte, menyambung ulang seluruh commit di atasnya hingga `HEAD`, lalu langsung menawarkan opsi Force Push (`--force-with-lease`) agar remote ikut terbarui.

---

qa: 
Apakah Anda ingin saya buatkan **potongan kode lengkap** untuk deteksi log remote dan aksi **Split Commit Multi-File** di dalam sub-menu `[v]` *(Manajemen Branch)*?

---

qc: 
buatkan **potongan kode lengkap** untuk deteksi log remote dan aksi **Split Commit Multi-File** di dalam sub-menu `[v]` *(Manajemen Branch)*, sertakan juga opsi `[aA])` didalam menu `[vV])`, hanya tampilkan bagian yang diubah dan ditambahkan

---

aa: 
Berikut adalah potongan kode lengkap untuk **deteksi otomatis log remote dan opsi `[aA])` *(Audit & Split Commit Multi-File Remote 0-Byte)*** di dalam sub-menu `[vV])` *(Manajemen Branch)*.

Hanya bagian yang **diubah dan ditambahkan** di dalam blok `[vV])` yang ditampilkan agar mudah disisipkan ke `main.sh`.

---

## 1. Bagian yang Diubah: Pemindaian Log Remote & Tampilan Menu di `[vV])`

Letakkan kode pemindaian otomatis ini tepat sebelum daftar opsi menu `[vV])` ditampilkan, dan tambahkan baris opsi `[a]` jika terdeteksi commit multi-file di remote:

```bash
          # =====================================================================
          # [TAMBAHAN] DETEKSI OTOMATIS COMMIT MULTI-FILE (>= 2 FILE) DI REMOTE
          # =====================================================================
          remote_multi_commits=()
          remote_ref="refs/remotes/origin/${current_branch}"
          if git -C "$rp" rev-parse --verify -q "$remote_ref" >/dev/null 2>&1; then
            # Pindai 50 commit terakhir di remote (lewatkan merge commit)
            mapfile -t r_log_list < <(git -C "$rp" log -n 50 --no-merges --format="%H|%h|%s" "$remote_ref" 2>/dev/null)
            for r_entry in "${r_log_list[@]}"; do
              IFS='|' read -r r_full r_short r_msg <<< "$r_entry"
              r_fcount=$(git -C "$rp" diff-tree --no-commit-id --name-only -r "$r_full" 2>/dev/null | wc -l)
              r_fcount=${r_fcount// /}
              if [ "${r_fcount:-0}" -ge 2 ]; then
                remote_multi_commits+=("${r_full}|${r_short}|${r_msg}|${r_fcount}")
              fi
            done
          fi

          # Tampilkan banner peringatan otomatis jika ditemukan di log remote
          if [ "${#remote_multi_commits[@]}" -gt 0 ]; then
            _line "-" 50 "$FG_YELLOW"
            echo -e " ${RED}[!] AUDIT REMOTE:${NC} Terdeteksi ${FG_YELLOW}${#remote_multi_commits[@]} commit multi-file${NC} di ${FG_CYAN}origin/${current_branch}${NC}"
            _menu_opt "a" "$FG_YELLOW" "Audit & Split Commit Multi-File Remote (${#remote_multi_commits[@]} ditemukan)" "(0-Byte)"
          fi

          # --- Opsi menu [vV]) yang sudah ada tetap di bawah ini ---
          # _menu_opt "b" "$FG_GREEN"  "Buat Branch Baru" ...
          # _menu_opt "p" "$FG_CYAN"   "Pindah Branch" ...
          # dst.

```
## 2. Bagian yang Ditambahkan: Handler Opsi `[aA])` di Dalam `case` Sub-Menu `[vV])`

Sisipkan blok `case` berikut di dalam struktur `case "$v_pilih" in` milik sub-menu `[vV])`:

```bash
            # =================================================================
            # [TAMBAHAN] AKSI [aA]: AUDIT & SPLIT COMMIT MULTI-FILE REMOTE
            # =================================================================
            [aA])
              if [ "${#remote_multi_commits[@]}" -eq 0 ]; then
                _o "Tidak ada commit multi-file (>= 2 file) dalam 50 log terakhir di Remote."
                sleep 1.5
                continue
              fi

              clear
              _header "AUDIT & SPLIT MULTI-FILE REMOTE" 50 "$FG_CYAN" "$FG_YELLOW"
              echo -e "Branch Remote : ${FG_CYAN}origin/${current_branch}${NC}"
              echo -e "Ditemukan     : ${FG_YELLOW}${#remote_multi_commits[@]} commit${NC} melibatkan >= 2 file"
              _line "=" 50 "$FG_CYAN"

              for idx_rm in "${!remote_multi_commits[@]}"; do
                IFS='|' read -r rm_full rm_short rm_msg rm_fc <<< "${remote_multi_commits[$idx_rm]}"
                bg_row="$BG_ZEBRA_1"
                (( idx_rm % 2 != 0 )) && bg_row="$BG_ZEBRA_2"

                rm_files=$(git -C "$rp" diff-tree --no-commit-id --name-only -r "$rm_full" 2>/dev/null | tr '\n' ',' | sed 's/,$//; s/,/, /g')
                printf "%b%b [%d] %b%s%b (%s) %b[!] %s File\033[K%b\n" \
                  "$bg_row" "$FG_REDUP" $((idx_rm+1)) "$FG_CYAN" "$rm_short" "${FG_REDUP}${bg_row}" "$rm_msg" "$RED" "$rm_fc" "${NC}"
                printf "%b      ${LIGHT_GRAY}└─ %s\033[K%b\n" "$bg_row" "$rm_files" "${NC}"
              done

              _line "-" 50 "$FG_CYAN"
              _p "Pilih nomor commit remote yang akan dipecah (1-${#remote_multi_commits[@]}) atau 'b' batal"
              read -r a_pilih

              [[ "$a_pilih" =~ ^[bB]$ ]] && continue

              if [[ "$a_pilih" =~ ^[0-9]+$ ]] && [ "$a_pilih" -ge 1 ] && [ "$a_pilih" -le "${#remote_multi_commits[@]}" ]; then
                a_idx=$((a_pilih - 1))
                IFS='|' read -r t_full t_short t_msg t_fc <<< "${remote_multi_commits[$a_idx]}"

                # Pastikan commit target adalah leluhur (ancestor) dari HEAD lokal saat ini
                if ! git -C "$rp" merge-base --is-ancestor "$t_full" HEAD 2>/dev/null; then
                  _e "Commit [${t_short}] berada di remote tetapi belum ada di HEAD lokal. Jalankan Pull/Fetch dulu."
                  sleep 2
                  continue
                fi

                mapfile -t split_entries < <(git -C "$rp" diff-tree --no-commit-id --name-status -r "$t_full" 2>/dev/null)
                _line "-" 50 "$FG_YELLOW"
                echo -e "Target Commit : ${FG_CYAN}${t_short}${NC} (${t_msg})"
                echo -e "Akan dipecah  : ${FG_GREEN}${#split_entries[@]} commit satuan${NC}:"
                for idx_se in "${!split_entries[@]}"; do
                  se_st=$(echo "${split_entries[$idx_se]}" | awk '{print $1}')
                  se_fp=$(echo "${split_entries[$idx_se]}" | cut -f2-)
                  echo -e "  $((idx_se+1)). [${se_st}] ${LIGHT_GRAY}${se_fp}${NC}"
                done
                _line "-" 50 "$FG_YELLOW"
                echo -e "Pilih format pesan commit hasil pemecahan:"
                _menu_opt "1" "$FG_GREEN" "Auto-Increment (uXXX, uXXX+1, ...)" "(Direkomendasikan)"
                _menu_opt "2" "$FG_CYAN"  "Prefix Pesan Lama + Nama File" "(${t_msg}: nama_file)"
                _menu_opt "3" "$FG_REDUP" "Batal"
                _p "Pilihan format pesan (1/2/3)"
                read -r mode_split_msg

                [[ "$mode_split_msg" != "1" && "$mode_split_msg" != "2" ]] && continue

                trap '' INT
                _ic "Memecah commit remote [${t_short}] menjadi ${#split_entries[@]} commit satuan (0-Byte)..."

                t_parent=$(git -C "$rp" rev-parse "${t_full}^" 2>/dev/null)
                base_u_num=$(git -C "$rp" log --format="%s" "$t_parent" 2>/dev/null | grep -E "^u[0-9]+$" | head -n 1 | sed 's/^u//')
                [[ ! "$base_u_num" =~ ^[0-9]+$ ]] && base_u_num=0

                curr_split_parent="$t_parent"
                split_ok=1

                # Muat tree dari parent commit ke indeks memori
                git -C "$rp" read-tree "$t_parent" 2>/dev/null

                for idx_se in "${!split_entries[@]}"; do
                  se_st=$(echo "${split_entries[$idx_se]}" | awk '{print $1}')
                  se_fp=$(echo "${split_entries[$idx_se]}" | cut -f2-)

                  if [[ "$se_st" == D* ]]; then
                    git -C "$rp" update-index --force-remove -- "$se_fp" 2>/dev/null
                  else
                    obj_line=$(git -C "$rp" ls-tree "$t_full" -- "$se_fp" 2>/dev/null)
                    obj_m=$(echo "$obj_line" | awk '{print $1}')
                    obj_h=$(echo "$obj_line" | awk '{print $3}')
                    if [ -z "$obj_m" ] || [ -z "$obj_h" ]; then
                      split_ok=0
                      break
                    fi
                    git -C "$rp" update-index --add --cacheinfo "${obj_m},${obj_h},${se_fp}" 2>/dev/null
                  fi

                  step_tree=$(git -C "$rp" write-tree 2>/dev/null)
                  if [ -z "$step_tree" ]; then
                    split_ok=0
                    break
                  fi

                  if [ "$mode_split_msg" == "1" ]; then
                    next_u=$((base_u_num + idx_se + 1))
                    step_msg="u${next_u}"
                  else
                    step_msg="${t_msg}: $(basename "$se_fp")"
                  fi

                  new_step_c=$(printf "%s" "$step_msg" | git -C "$rp" commit-tree "$step_tree" -S -p "$curr_split_parent" 2>/dev/null)
                  if [ -z "$new_step_c" ]; then
                    split_ok=0
                    break
                  fi
                  curr_split_parent="$new_step_c"
                done

                # Sambung ulang seluruh commit di atas t_full sampai HEAD lokal
                if [ "$split_ok" -eq 1 ]; then
                  mapfile -t descendant_commits < <(git -C "$rp" rev-list --reverse "${t_full}..HEAD" 2>/dev/null)
                  for desc_c in "${descendant_commits[@]}"; do
                    desc_p=$(git -C "$rp" rev-parse "${desc_c}^" 2>/dev/null)
                    desc_msg=$(git -C "$rp" log -1 --format="%B" "$desc_c" 2>/dev/null)

                    m_tree=$(git -C "$rp" merge-tree --write-tree --merge-base="$desc_p" "$curr_split_parent" "$desc_c" 2>/dev/null)
                    if [ -z "$m_tree" ]; then
                      split_ok=0
                      break
                    fi

                    rebuilt_desc=$(printf "%s" "$desc_msg" | git -C "$rp" commit-tree "$m_tree" -S -p "$curr_split_parent" 2>/dev/null)
                    if [ -z "$rebuilt_desc" ]; then
                      split_ok=0
                      break
                    fi
                    curr_split_parent="$rebuilt_desc"
                  done
                fi

                if [ "$split_ok" -eq 1 ] && [ -n "$curr_split_parent" ]; then
                  git -C "$rp" update-ref "refs/heads/${current_branch}" "$curr_split_parent"
                  git -C "$rp" read-tree "$curr_split_parent"
                  _sync_zero_byte_index "$rp"
                  trap - INT

                  _o "BERHASIL: Commit [${t_short}] dipecah menjadi ${#split_entries[@]} commit satuan di lokal!"
                  _line "-" 50 "$FG_REDUP"
                  log_critical "Riwayat remote telah ditulis ulang. Diperlukan Force Push (--force-with-lease) ke origin."
                  _p "Ketik 'FORCE' untuk langsung menyelaraskan Remote sekarang (atau Enter untuk nanti via [p])"
                  read -r konf_fp_remote

                  if [ "$konf_fp_remote" == "FORCE" ]; then
                    mapfile -t semua_remote < <(git -C "$rp" remote 2>/dev/null)
                    for rm_target in "${semua_remote[@]}"; do
                      _ic "Menjalankan [Force Push] ke ${rm_target}..."
                      if git -C "$rp" push --force-with-lease -q "${rm_target}" "refs/heads/${current_branch}" 2>/dev/null; then
                        _o "Force Push ke [${rm_target}] SUKSES! Riwayat remote kini sudah satuan."
                      else
                        _e "Gagal Force Push ke [${rm_target}]! Silakan coba ulang melalui menu [p]."
                      fi
                    done
                    sleep 1.5
                  else
                    _an "Disimpan di lokal. Jalankan menu [p] kapan saja untuk Force Push ke remote."
                    sleep 1.5
                  fi
                else
                  git -C "$rp" read-tree HEAD 2>/dev/null
                  _sync_zero_byte_index "$rp"
                  trap - INT
                  _e "Gagal memecah commit remote (periksa SSH signing key atau konflik riwayat)."
                  sleep 1.8
                fi
              else
                _an "Nomor tidak valid."
                sleep 1
              fi
              ;;

```

## Ringkasan Mekanisme Kerja

* **Pemindaian 50 Log Terakhir:** Menggunakan `git log -n 50 --no-merges` pada `refs/remotes/origin/${current_branch}` sehingga ringan dijalankan di Termux dan mengabaikan commit merge.
* **Penyambungan Riwayat Penuh (`${t_full}..HEAD`):** Karena commit target berada di masa lalu (sudah di-push ke remote), skrip otomatis memutar ulang (`merge-tree` + `commit-tree -S`) seluruh commit setelahnya hingga ujung `HEAD` lokal agar tidak ada commit yang hilang.
* **Penyelarasan Remote Langsung:** Setelah lokal berhasil dipecah, pengguna langsung diberi opsi ketik `FORCE` untuk mengeksekusi `git push --force-with-lease` saat itu juga tanpa harus berpindah ke menu `[p]`.

---

qa: 
Apakah Anda ingin saya menyesuaikan batas pemindaian log remote (saat ini `50` commit terakhir) menjadi **seluruh riwayat branch** atau menambahkan opsi untuk **menomori ulang pesan `uXXX` pada commit-commit di atasnya** secara otomatis agar tetap berurutan rapi?




















<br>
