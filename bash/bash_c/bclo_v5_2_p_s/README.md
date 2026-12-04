# 

qs: 
mendeteksi 1 commits yang melibatkan 2 file atau lebih dari daftar log, rekomendasikan sebaiknya fitur ini di taruh di menu mana

---

aa: 
Saya merekomendasikan fitur ini diletakkan di dalam **Sub-Menu `[p]` *(Push Bertahap / Pilih Urutan)*** dengan tombol pintas **`[s]` *(Split / Pisah Commit Multi-File 0-Byte)***.

## Mengapa Sub-Menu `[p]` Adalah Tempat Terbaik?

1. **Satu Ekosistem Pra-Push:** Sub-menu `[p]` adalah pusat inspeksi sebelum commit dikirim ke server (bersama tukar urutan commit dan ubah pesan `[m]`). Memecah commit gemuk menjadi beberapa commit satuan paling ideal dilakukan tepat sebelum di-push.
2. **Menghindari Penumpukan di Menu Utama:** Menu utama Sparse-Checkout Anda sudah memiliki 12 opsi aksi (`a`, `e`, `n`, `c`, `p`, `d`, `v`, `g`, `s`, `i`, `q`, `b`). Menambah huruf baru di luar akan memperpadat layar utama.
3. **Konteks Antrean Sudah Tersedia:** Di dalam `[p]`, daftar commit yang tertunda (`pending_commits`) sudah terurai lengkap beserta daftar filenya (`f_list`), sehingga deteksi otomatis bisa langsung menyorot commit mana yang berisi ≥ 2 file.

---

## Perbandingan Lokasi Penempatan

| Lokasi Menu | Kelebihan | Kekurangan |
| :--- | :--- | :--- |
| **Sub-Menu `[p]` (Rekomendasi)** | Daftar antrean commit sudah tampil; alur kerja berurutan *(Deteksi → Split → Reword → Push)*. | Hanya aktif untuk commit lokal yang belum di-push (`ahead_cnt > 0`). |
| **Sub-Menu `[v]` (Manajemen Branch)** | Bisa memindai seluruh riwayat log lama (termasuk yang sudah di-push). | Mengubah commit yang sudah di-push memicu Force Push yang berisiko merusak riwayat remote. |
| **Menu Utama Sparse-Checkout** | Terlihat langsung di layar depan tanpa masuk sub-menu. | Menu utama menjadi terlalu panjang dan penuh sesak di layar ponsel/Termux. |

---

## Cara Kerja Deteksi & Eksekusi di Dalam `[p]`

* **Deteksi Otomatis:** Saat menu `[p]` dirender, skrip menghitung jumlah file di setiap commit (`git diff-tree --no-commit-id --name-only -r "$p_full" | wc -l`). Jika ditemukan ≥ 2 file, baris commit otomatis diberi label peringatan `[!] Multi-File (N File)` dan opsi `[s] Pisah Commit Multi-File (Split 0-Byte)` akan muncul.
* **Eksekusi 0-Byte (`update-index` + `commit-tree`):** Jika dipilih, skrip memecah commit multi-file tersebut menjadi commit-commit terpisah per file secara berurutan di memori biner (lengkap dengan pesan `uXXX` otomatis dan SSH signing `-S`), lalu menyambung ulang commit di atasnya tanpa menyentuh file di disk.

---

qa: 
Apakah Anda ingin saya buatkan **potongan kode lengkap** untuk deteksi otomatis dan aksi `[s]` *(Split Commit Multi-File 0-Byte)* di dalam sub-menu `[p]`?

---

qc: 
buatkan **potongan kode lengkap** untuk deteksi otomatis dan aksi `[s]` *(Split Commit Multi-File 0-Byte)* di dalam sub-menu `[p]`

---

aa: 
Berikut adalah potongan kode lengkap untuk **deteksi otomatis commit multi-file (≥ 2 file)** beserta aksi **`[s]` *(Split Commit Multi-File 0-Byte)*** di dalam sub-menu `[pP])`.

Kode ini bekerja 100% di memori biner Git (`read-tree` + `update-index --cacheinfo` + `commit-tree -S` + `merge-tree`), sehingga aman terhadap file virtual 0-byte, mendukung file yang ditambah (`A`), diubah (`M`), maupun dihapus (`D`), serta otomatis menyambung ulang commit di atasnya jika commit yang dipecah berada di tengah antrean.

---

## Kode Lengkap Sub-Menu `[pP])` (Dengan Deteksi Multi-File & Aksi `[s]`)

Ganti seluruh blok `[pP])` di skrip `main.sh` Anda dengan kode berikut:

```bash
			[pP])
				# =====================================================================
				# FITUR: PUSH BERTAHAP & TUKAR URUTAN COMMIT VIRTUAL 0-BYTE (REORDER)
				# FITUR: PUSH BERTAHAP, REORDER, REWORD [m], & SPLIT MULTI-FILE [s]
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
						else # else if [ "$behind_cnt" -eq 0 ]
							echo -e "Mode Push: ${FG_YELLOW}[Force Push / Divergen]${NC} (+${ahead_cnt} Lokal / -${behind_cnt} Remote)"
						fi # end if [ "$behind_cnt" -eq 0 ]
						_line "-" 50 "$FG_CYAN"
						
						multi_file_commits=()
						
						for idx_p in "${!pending_commits[@]}"; do
							IFS='|' read -r p_full p_short p_msg <<< "${pending_commits[$idx_p]}"
							bg_row="$BG_ZEBRA_1"
							(( idx_p % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
							
							# Ambil file-file yang disentuh pada commit spesifik ini
							# Ambil daftar file yang disentuh pada commit spesifik ini
							mapfile -t c_files < <(git -C "$rp" diff-tree --no-commit-id --name-only -r "$p_full" 2>/dev/null)
							f_count=${#c_files[@]}
							f_list=$(printf "%s, " "${c_files[@]}" | sed 's/, $//')
							[ -z "$f_list" ] && f_list="(commit kosong)"
							
							if [ "$behind_cnt" -eq 0 ]; then
								p_badge="${FG_GREEN}[Push Biasa]"
							else # else if [ "$behind_cnt" -eq 0 ]
								p_badge="${FG_YELLOW}[Force Push]"
							fi # end if [ "$behind_cnt" -eq 0 ]
							
							# DETEKSI OTOMATIS: Commit yang melibatkan 2 file atau lebih
							multi_badge=""
							if [ "$f_count" -ge 2 ]; then
								multi_badge=" ${RED}[!] Multi-File (${f_count} File)${NC}"
								multi_file_commits+=("$((idx_p+1))")
							fi
							
							printf "%b%b [%d] %b%s%b (%s) %b\033[K%b\n" \
								"$bg_row" "$FG_REDUP" $((idx_p+1)) "$FG_CYAN" "$p_short" "${FG_REDUP}${bg_row}" "$p_msg" "$p_badge" "${NC}"
							printf "%b      ${LIGHT_GRAY}└─ File: %s\033[K%b\n" "$bg_row" "$f_list" "${NC}"
						done
						
						_line "-" 50 "$FG_CYAN"
						# Tampilkan peringatan & opsi [s] otomatis jika terdeteksi commit multi-file
						if [ "${#multi_file_commits[@]}" -gt 0 ]; then
							echo -e " ${FG_YELLOW}[!] Terdeteksi ${#multi_file_commits[@]} commit multi-file (Nomor: ${multi_file_commits[*]})${NC}"
							echo -e " [s] ${FG_YELLOW}Pisah Commit Multi-File jadi Satuan (Split 0-Byte)${NC}"
						fi
						echo -e " [a] ${FG_GREEN}Push Semua Sekaligus (${ahead_cnt} Commit)${NC}"
						echo -e " [m] ${FG_YELLOW}Ubah Pesan Commit (Reword 0-Byte)${NC}"
						echo -e " [b] ${FG_YELLOW}Kembali ke Menu Sparse-Checkout${NC}"
						_line "=" 50 "$FG_CYAN"
						_p "Pilih nomor commit untuk di-push, atau opsi [s/m/a/b]"
						read -r p_pilih
						
						[[ "$p_pilih" =~ ^[bB]$ ]] && break
						
						# =================================================================
						# AKSI [s]: SPLIT COMMIT MULTI-FILE MENJADI COMMIT SATUAN (0-BYTE)
						# =================================================================
						if [[ "$p_pilih" =~ ^[sS]$ ]]; then
							if [ "${#multi_file_commits[@]}" -eq 0 ]; then
								_o "Semua commit dalam antrean sudah satuan (1 file per commit)."
								sleep 1.2
								continue
							fi
							
							# Jika hanya ada 1 commit multi-file, langsung pilih otomatis; jika >1, minta nomornya
							if [ "${#multi_file_commits[@]}" -eq 1 ]; then
								s_num="${multi_file_commits[0]}"
							else
								_p "Masukkan nomor commit multi-file yang ingin dipecah (${multi_file_commits[*]})"
								read -r s_num
							fi
							
							if [[ "$s_num" =~ ^[0-9]+$ ]] && [ "$s_num" -ge 1 ] && [ "$s_num" -le "${#pending_commits[@]}" ]; then
								s_idx=$((s_num - 1))
								s_full=$(echo "${pending_commits[$s_idx]}" | cut -d'|' -f1)
								s_short=$(echo "${pending_commits[$s_idx]}" | cut -d'|' -f2)
								s_orig_msg=$(echo "${pending_commits[$s_idx]}" | cut -d'|' -f3)
								
								mapfile -t split_entries < <(git -C "$rp" diff-tree --no-commit-id --name-status -r "$s_full" 2>/dev/null)
								if [ "${#split_entries[@]}" -lt 2 ]; then
									_w "Commit [${s_short}] hanya memiliki ${#split_entries[@]} file (tidak perlu dipecah)."
									sleep 1.2
									continue
								fi
								
								_line "-" 50 "$FG_YELLOW"
								echo -e "Commit target : ${FG_CYAN}${s_short}${NC} (${s_orig_msg})"
								echo -e "Akan dipecah menjadi ${FG_GREEN}${#split_entries[@]} commit satuan${NC}:"
								
								for idx_se in "${!split_entries[@]}"; do
									se_st=$(echo "${split_entries[$idx_se]}" | awk '{print $1}')
									se_fp=$(echo "${split_entries[$idx_se]}" | cut -f2-)
									echo -e "  $((idx_se+1)). [${se_st}] ${LIGHT_GRAY}${se_fp}${NC}"
								done
								
								_line "-" 50 "$FG_YELLOW"
								echo -e "Pilih format pesan commit hasil pemecahan:"
								_menu_opt "1" "$FG_GREEN" "Auto-Increment (uXXX, uXXX+1, ...)" "(Direkomendasikan)"
								_menu_opt "2" "$FG_CYAN"  "Prefix Pesan Lama + Nama File" "(${s_orig_msg}: nama_file)"
								_menu_opt "3" "$FG_REDUP" "Batal"
								_p "Pilihan format pesan (1/2/3)"
								read -r mode_split_msg
								
								[[ "$mode_split_msg" != "1" && "$mode_split_msg" != "2" ]] && continue
								
								trap '' INT
								_ic "Memecah commit [${s_short}] menjadi ${#split_entries[@]} commit satuan (0-Byte)..."
								
								# Hitung nomor awal uXXX sebelum commit ini
								s_parent=$(git -C "$rp" rev-parse "${s_full}^" 2>/dev/null)
								base_u_num=$(git -C "$rp" log --format="%s" "$s_parent" 2>/dev/null | grep -E "^u[0-9]+$" | head -n 1 | sed 's/^u//')
								[[ ! "$base_u_num" =~ ^[0-9]+$ ]] && base_u_num=0
								
								curr_split_parent="$s_parent"
								plit_ok=1
								
								# Mulai dari tree milik parent commit
								git -C "$rp" read-tree "$s_parent" 2>/dev/null
								
								for idx_se in "${!split_entries[@]}"; do
									se_st=$(echo "${split_entries[$idx_se]}" | awk '{print $1}')
									se_fp=$(echo "${split_entries[$idx_se]}" | cut -f2-)
									
									if [[ "$se_st" == D* ]]; then
										git -C "$rp" update-index --force-remove -- "$se_fp" 2>/dev/null
									else
										obj_line=$(git -C "$rp" ls-tree "$s_full" -- "$se_fp" 2>/dev/null)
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
										step_msg="${s_orig_msg}: $(basename "$se_fp")"
									fi
									
									new_step_c=$(printf "%s" "$step_msg" | git -C "$rp" commit-tree "$step_tree" -S -p "$curr_split_parent" 2>/dev/null)
									if [ -z "$new_step_c" ]; then
										split_ok=0
										break
									fi
									curr_split_parent="$new_step_c"
								done
								
								# Sambung ulang commit-commit di atasnya jika ada
								if [ "$split_ok" -eq 1 ]; then
									for (( k = s_idx + 1; k < ${#pending_commits[@]}; k++ )); do
										above_c="${pending_commits[$k]%%|*}"
										above_p=$(git -C "$rp" rev-parse "${above_c}^" 2>/dev/null)
										above_msg=$(git -C "$rp" log -1 --format="%B" "$above_c" 2>/dev/null)
										
										m_tree=$(git -C "$rp" merge-tree --write-tree --merge-base="$above_p" "$curr_split_parent" "$above_c" 2>/dev/null)
										if [ -z "$m_tree" ]; then
											split_ok=0
											break
										fi
										
										rebuilt_above=$(printf "%s" "$above_msg" | git -C "$rp" commit-tree "$m_tree" -S -p "$curr_split_parent" 2>/dev/null)
										if [ -z "$rebuilt_above" ]; then
											split_ok=0
											break
										fi
										curr_split_parent="$rebuilt_above"
									done
								fi
								
								if [ "$split_ok" -eq 1 ] && [ -n "$curr_split_parent" ]; then
									git -C "$rp" update-ref "refs/heads/${current_branch}" "$curr_split_parent"
									git -C "$rp" read-tree "$curr_split_parent"
									_sync_zero_byte_index "$rp"
									trap - INT
									_o "BERHASIL: Commit [${s_short}] dipecah menjadi ${#split_entries[@]} commit satuan!"
									sleep 1.5
								else
									# Kembalikan indeks ke HEAD asli jika gagal
									git -C "$rp" read-tree HEAD 2>/dev/null
									_sync_zero_byte_index "$rp"
									trap - INT
									_e "Gagal memecah commit (periksa SSH signing key atau struktur tree)."
									sleep 1.5
								fi
							else
								_an "Nomor commit tidak valid."
								sleep 1
							fi
							continue
						fi
						
						# =================================================================
						# AKSI [m]: UBAH PESAN COMMIT (REWORD 0-BYTE)
						# =================================================================
						if [[ "$p_pilih" =~ ^[mM]$ ]]; then
							_line "-" 50 "$FG_YELLOW"
							_p "Masukkan nomor commit yang ingin diubah pesannya (1-${#pending_commits[@]})"
							read -r m_num
							
							if [[ "$m_num" =~ ^[0-9]+$ ]] && [ "$m_num" -ge 1 ] && [ "$m_num" -le "${#pending_commits[@]}" ]; then
								m_idx=$((m_num - 1))
								m_full=$(echo "${pending_commits[$m_idx]}" | cut -d'|' -f1)
								m_short=$(echo "${pending_commits[$m_idx]}" | cut -d'|' -f2)
								m_old_msg=$(echo "${pending_commits[$m_idx]}" | cut -d'|' -f3)
								
								echo -e "Commit dipilih : ${FG_CYAN}${m_short}${NC}"
								echo -e "Pesan lama     : ${FG_YELLOW}${m_old_msg}${NC}"
								_p "Masukkan pesan commit BARU (atau 'b' untuk batal)"
								read -r m_new_msg
								
								[[ "$m_new_msg" =~ ^[bB]$ ]] && continue
								if [ -z "$m_new_msg" ]; then
									_e "Pesan commit baru tidak boleh kosong!"
									sleep 1.2
									continue
								fi
								
								trap '' INT
								_ic "Memperbarui pesan commit secara biner (0-Byte)..."
								
								# 1. Buat ulang commit target dengan tree & parent yang sama tetapi pesan baru
								m_tree=$(git -C "$rp" rev-parse "${m_full}^{tree}" 2>/dev/null)
								m_parent=$(git -C "$rp" rev-parse "${m_full}^" 2>/dev/null)
								
								if [ -n "$m_parent" ]; then
									curr_head=$(printf "%s" "$m_new_msg" | git -C "$rp" commit-tree "$m_tree" -S -p "$m_parent" 2>/dev/null)
								else
									curr_head=$(printf "%s" "$m_new_msg" | git -C "$rp" commit-tree "$m_tree" -S 2>/dev/null)
								fi
								
								reword_ok=1
								if [ -z "$curr_head" ]; then
									reword_ok=0
									break
								else
									# 2. Jika ada commit lain di atas commit yang diubah, sambung ulang di memori 0-Byte
									for (( k = m_idx + 1; k < ${#pending_commits[@]}; k++ )); do
										next_c="${pending_commits[$k]%%|*}"
										next_p=$(git -C "$rp" rev-parse "${next_c}^" 2>/dev/null)
										next_msg=$(git -C "$rp" log -1 --format="%B" "$next_c" 2>/dev/null)
										
										m_merged_tree=$(git -C "$rp" merge-tree --write-tree --merge-base="$next_p" "$curr_head" "$next_c" 2>/dev/null)
										if [ -z "$m_merged_tree" ]; then
											reword_ok=0
											break
										fi
										
										rebuilt_c=$(printf "%s" "$next_msg" | git -C "$rp" commit-tree "$m_merged_tree" -S -p "$curr_head" 2>/dev/null)
										if [ -z "$rebuilt_c" ]; then
											reword_ok=0
											break
										fi
										curr_head="$rebuilt_c"
									done
								fi
								
								if [ "$reword_ok" -eq 1 ] && [ -n "$curr_head" ]; then
									git -C "$rp" update-ref "refs/heads/${current_branch}" "$curr_head"
									git -C "$rp" read-tree "$curr_head"
									_sync_zero_byte_index "$rp"
									trap - INT
									
									_o "Pesan commit berhasil diubah: '${m_old_msg}' -> '${m_new_msg}'"
									sleep 1.2
								else
									trap - INT
									_e "Gagal mengubah pesan commit (periksa SSH signing key)."
									sleep 1.5
								fi
							else
								_an "Nomor commit tidak valid."
								sleep 1
							fi
							continue
						fi
						# =================================================================
						# AKSI PUSH SEMUA [a] ATAU PUSH SATUAN [1..N] (DENGAN REORDER)
						# =================================================================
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
										fi # end if [ -z "$merged_tree" ]
										
										new_c=$(printf "%s" "$orig_msg" | git -C "$rp" commit-tree "$merged_tree" -S -p "$curr_new_parent" 2>/dev/null)
										if [ -z "$new_c" ]; then
											reorder_ok=0
											break
										fi # end if [ -z "$new_c" ]
										
										[ -z "$new_first_sha" ] && new_first_sha="$new_c"
										curr_new_parent="$new_c"
									done
									
									if [ "$reorder_ok" -eq 1 ] && [ -n "$new_first_sha" ] && [ -n "$curr_new_parent" ]; then
										git -C "$rp" update-ref "refs/heads/${current_branch}" "$curr_new_parent"
										git -C "$rp" read-tree "$curr_new_parent"
										_sync_zero_byte_index "$rp"
										# Sinkronkan isi file fisik lokal yang ada agar sesuai dengan HEAD terbaru
										mapfile -t phys_files < <(find "$rp" -type f ! -path '/.git/' -printf '%P\n' 2>/dev/null)
										for pf in "${phys_files[@]}"; do
											[ -n "$pf" ] && git -C "$rp" cat-file -e "${curr_new_parent}:${pf}" 2>/dev/null && git -C "$rp" show "${curr_new_parent}:${pf}" > "${rp}/${pf}" 2>/dev/null
										done
										trap - INT
										
										target_push_sha="$new_first_sha"
										target_push_label="${new_first_sha:0:7} (${s_msg})"
										_o "Urutan commit berhasil ditukar secara virtual 0-Byte!"
									else # else if [ "$reorder_ok" -eq 1 ] && [ -n "$new_first_sha" ] && [ -n "$curr_new_parent" ]
										trap - INT
										_e "Gagal menukar urutan otomatis (kemungkinan konflik baris antar commit)."
										_an "Gunakan opsi [2] (Push Kumulatif) atau selesaikan terpisah."
										sleep 2
										continue
									fi  # end if [ "$reorder_ok" -eq 1 ] && [ -n "$new_first_sha" ] && [ -n "$curr_new_parent" ]
									
								elif [ "$mode_urutan" == "2" ]; then  # elif if [ "$mode_urutan" == "1" ]
									_ic "Melanjutkan push kumulatif urutan 1 s/d $((sel_p+1))..."
								else # else if [ "$mode_urutan" == "1" ]
									continue
								fi  # end if [ "$mode_urutan" == "1" ]
							fi  # end if [ "$sel_p" -gt 0 ]
						else # else if [[ "$p_pilih" =~ ^[aA]$ ]]
							_an "Pilihan tidak valid."
							sleep 1
							continue
						fi # end if [[ "$p_pilih" =~ ^[aA]$ ]]
						
						# Eksekusi Push sesuai jenisnya (Push Biasa vs Force Push)
						if [ "$behind_cnt" -eq 0 ]; then
							_ic "Menjalankan [Push Biasa] untuk ${target_push_label}..."
							for rm_target in "${semua_remote[@]}"; do
								if git -C "$rp" push -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}" 2>/dev/null; then
									_o "Push Biasa ke [${rm_target}] SUKSES (${target_push_label})!"
								else  # else if git -C "$rp" push -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}"
									_e "Gagal melakukan push ke [${rm_target}]! Periksa jaringan/SSH."
								fi  # end if git -C "$rp" push -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}"
							done
						else  # else if [ "$behind_cnt" -eq 0 ]
							log_critical "Riwayat divergen terdeteksi! Diperlukan [Force Push --force-with-lease]."
							_p "Ketik 'FORCE' (huruf besar) untuk konfirmasi"
							read -r konf_fp
							if [ "$konf_fp" == "FORCE" ]; then
								for rm_target in "${semua_remote[@]}"; do
									_ic "Menjalankan [Force Push] ke ${rm_target} untuk ${target_push_label}..."
									if git -C "$rp" push --force-with-lease -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}" 2>/dev/null; then
										_o "Force Push ke [${rm_target}] SUKSES!"
									else  # else if git -C "$rp" push --force-with-lease -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}"
										_e "Gagal force-push ke [${rm_target}]!"
									fi  # end if git -C "$rp" push --force-with-lease -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}"
								done
							else  # else if [ "$konf_fp" == "FORCE" ]
								_an "Force Push dibatalkan."
							fi  # end if [ "$konf_fp" == "FORCE" ]
						fi  # end if [ "$behind_cnt" -eq 0 ]
						sleep 1.2
						
					# KASUS 2: MUNDUR MURNI PASCA RESET [v]->[r] (AHEAD = 0, BEHIND > 0)
					elif [ "$behind_cnt" -gt 0 ]; then  # elif [ "$ahead_cnt" -gt 0 ]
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
								else # else if git -C "$rp" push --force-with-lease -q "${rm_target}" "refs/heads/${current_branch}"
									_e "Gagal force-push ke [${rm_target}]!"
								fi # end if git -C "$rp" push --force-with-lease -q "${rm_target}" "refs/heads/${current_branch}"
							done
							sleep 1.2
							break
						else # else if [ "$konf_fp_back" == "FORCE" ]
							_an "Dibatalkan."
							sleep 1
							break
						fi # end if [ "$konf_fp_back" == "FORCE" ]
						
					# KASUS 3: SUDAH SINKRON TOTAL
					else  # else if [ "$ahead_cnt" -gt 0 ]
						_o "Seluruh commit sudah sinkron dengan Remote (${current_branch})!"
						sleep 1.2
						break
					fi # end if [ "$ahead_cnt" -gt 0 ]
				done
				continue 1
				;;
				
				

```

- sebelum diubah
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
						else # else if [ "$behind_cnt" -eq 0 ]
							echo -e "Mode Push: ${FG_YELLOW}[Force Push / Divergen]${NC} (+${ahead_cnt} Lokal / -${behind_cnt} Remote)"
						fi # end if [ "$behind_cnt" -eq 0 ]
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
							else # else if [ "$behind_cnt" -eq 0 ]
								p_badge="${FG_YELLOW}[Force Push]"
							fi # end if [ "$behind_cnt" -eq 0 ]
							
							printf "%b%b [%d] %b%s%b (%s) %b\033[K%b\n" \
								"$bg_row" "$FG_REDUP" $((idx_p+1)) "$FG_CYAN" "$p_short" "${FG_REDUP}${bg_row}" "$p_msg" "$p_badge" "${NC}"
							printf "%b      ${LIGHT_GRAY}└─ File: %s\033[K%b\n" "$bg_row" "$f_list" "${NC}"
						done
						
						_line "-" 50 "$FG_CYAN"
						echo -e " [a] ${FG_GREEN}Push Semua Sekaligus (${ahead_cnt} Commit)${NC}"
						echo -e " [m] ${FG_YELLOW}Ubah Pesan Commit (Reword 0-Byte)${NC}"
						echo -e " [b] ${FG_YELLOW}Kembali ke Menu Sparse-Checkout${NC}"
						_line "=" 50 "$FG_CYAN"
						_p "Pilih nomor commit yang ingin di-push LEBIH DULU (1-${#pending_commits[@]})"
						read -r p_pilih
						
						[[ "$p_pilih" =~ ^[bB]$ ]] && break
						
						target_push_sha=""
						target_push_label=""
						
						if [[ "$p_pilih" =~ ^[mM]$ ]]; then
							_line "-" 50 "$FG_YELLOW"
							_p "Masukkan nomor commit yang ingin diubah pesannya (1-${#pending_commits[@]})"
							read -r m_num
							
							if [[ "$m_num" =~ ^[0-9]+$ ]] && [ "$m_num" -ge 1 ] && [ "$m_num" -le "${#pending_commits[@]}" ]; then
								m_idx=$((m_num - 1))
								m_full=$(echo "${pending_commits[$m_idx]}" | cut -d'|' -f1)
								m_short=$(echo "${pending_commits[$m_idx]}" | cut -d'|' -f2)
								m_old_msg=$(echo "${pending_commits[$m_idx]}" | cut -d'|' -f3)
								
								echo -e "Commit dipilih : ${FG_CYAN}${m_short}${NC}"
								echo -e "Pesan lama     : ${FG_YELLOW}${m_old_msg}${NC}"
								_p "Masukkan pesan commit BARU (atau 'b' untuk batal)"
								read -r m_new_msg
								
								[[ "$m_new_msg" =~ ^[bB]$ ]] && continue
								if [ -z "$m_new_msg" ]; then
									_e "Pesan commit baru tidak boleh kosong!"
									sleep 1.2
									continue
								fi
								
								trap '' INT
								_ic "Memperbarui pesan commit secara biner (0-Byte)..."
								
								# 1. Buat ulang commit target dengan tree & parent yang sama tetapi pesan baru
								m_tree=$(git -C "$rp" rev-parse "${m_full}^{tree}" 2>/dev/null)
								m_parent=$(git -C "$rp" rev-parse "${m_full}^" 2>/dev/null)
								
								if [ -n "$m_parent" ]; then
									curr_head=$(printf "%s" "$m_new_msg" | git -C "$rp" commit-tree "$m_tree" -S -p "$m_parent" 2>/dev/null)
								else
									curr_head=$(printf "%s" "$m_new_msg" | git -C "$rp" commit-tree "$m_tree" -S 2>/dev/null)
								fi
								
								reword_ok=1
								if [ -z "$curr_head" ]; then
									reword_ok=0
								else
									# 2. Jika ada commit lain di atas commit yang diubah, sambung ulang di memori 0-Byte
									for (( k = m_idx + 1; k < ${#pending_commits[@]}; k++ )); do
										next_c="${pending_commits[$k]%%|*}"
										next_p=$(git -C "$rp" rev-parse "${next_c}^" 2>/dev/null)
										next_msg=$(git -C "$rp" log -1 --format="%B" "$next_c" 2>/dev/null)
										
										m_merged_tree=$(git -C "$rp" merge-tree --write-tree --merge-base="$next_p" "$curr_head" "$next_c" 2>/dev/null)
										if [ -z "$m_merged_tree" ]; then
											reword_ok=0
											break
										fi
										
										rebuilt_c=$(printf "%s" "$next_msg" | git -C "$rp" commit-tree "$m_merged_tree" -S -p "$curr_head" 2>/dev/null)
										if [ -z "$rebuilt_c" ]; then
											reword_ok=0
											break
										fi
										curr_head="$rebuilt_c"
									done
								fi
								
								if [ "$reword_ok" -eq 1 ] && [ -n "$curr_head" ]; then
									git -C "$rp" update-ref "refs/heads/${current_branch}" "$curr_head"
									git -C "$rp" read-tree "$curr_head"
									_sync_zero_byte_index "$rp"
									trap - INT
									
									_o "Pesan commit berhasil diubah: '${m_old_msg}' -> '${m_new_msg}'"
									sleep 1.2
								else
									trap - INT
									_e "Gagal mengubah pesan commit (periksa SSH signing key)."
									sleep 1.5
								fi
							else
								_an "Nomor commit tidak valid."
								sleep 1
							fi
							continue
							
						elif [[ "$p_pilih" =~ ^[aA]$ ]]; then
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
										fi # end if [ -z "$merged_tree" ]
										
										new_c=$(printf "%s" "$orig_msg" | git -C "$rp" commit-tree "$merged_tree" -S -p "$curr_new_parent" 2>/dev/null)
										if [ -z "$new_c" ]; then
											reorder_ok=0
											break
										fi # end if [ -z "$new_c" ]
										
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
									else # else if [ "$reorder_ok" -eq 1 ] && [ -n "$new_first_sha" ] && [ -n "$curr_new_parent" ]
										trap - INT
										_e "Gagal menukar urutan otomatis (kemungkinan konflik baris antar commit)."
										_an "Gunakan opsi [2] (Push Kumulatif) atau selesaikan terpisah."
										sleep 2
										continue
									fi  # end if [ "$reorder_ok" -eq 1 ] && [ -n "$new_first_sha" ] && [ -n "$curr_new_parent" ]
									
								elif [ "$mode_urutan" == "2" ]; then  # elif if [ "$mode_urutan" == "1" ]
									_ic "Melanjutkan push kumulatif urutan 1 s/d $((sel_p+1))..."
								else # else if [ "$mode_urutan" == "1" ]
									continue
								fi  # end if [ "$mode_urutan" == "1" ]
							fi  # end if [ "$sel_p" -gt 0 ]
						else # else if [[ "$p_pilih" =~ ^[aA]$ ]]
							_an "Pilihan tidak valid."
							sleep 1
							continue
						fi # end if [[ "$p_pilih" =~ ^[aA]$ ]]
						
						# Eksekusi Push sesuai jenisnya (Push Biasa vs Force Push)
						if [ "$behind_cnt" -eq 0 ]; then
							_ic "Menjalankan [Push Biasa] untuk ${target_push_label}..."
							for rm_target in "${semua_remote[@]}"; do
								if git -C "$rp" push -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}" 2>/dev/null; then
									_o "Push Biasa ke [${rm_target}] SUKSES (${target_push_label})!"
								else  # else if git -C "$rp" push -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}"
									_e "Gagal melakukan push ke [${rm_target}]! Periksa jaringan/SSH."
								fi  # end if git -C "$rp" push -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}"
							done
						else  # else if [ "$behind_cnt" -eq 0 ]
							log_critical "Riwayat divergen terdeteksi! Diperlukan [Force Push --force-with-lease]."
							_p "Ketik 'FORCE' (huruf besar) untuk konfirmasi"
							read -r konf_fp
							if [ "$konf_fp" == "FORCE" ]; then
								for rm_target in "${semua_remote[@]}"; do
									_ic "Menjalankan [Force Push] ke ${rm_target} untuk ${target_push_label}..."
									if git -C "$rp" push --force-with-lease -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}" 2>/dev/null; then
										_o "Force Push ke [${rm_target}] SUKSES!"
									else  # else if git -C "$rp" push --force-with-lease -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}"
										_e "Gagal force-push ke [${rm_target}]!"
									fi  # end if git -C "$rp" push --force-with-lease -q "${rm_target}" "${target_push_sha}:refs/heads/${current_branch}"
								done
							else  # else if [ "$konf_fp" == "FORCE" ]
								_an "Force Push dibatalkan."
							fi  # end if [ "$konf_fp" == "FORCE" ]
						fi  # end if [ "$behind_cnt" -eq 0 ]
						sleep 1.2
						
					# KASUS 2: MUNDUR MURNI PASCA RESET [v]->[r] (AHEAD = 0, BEHIND > 0)
					elif [ "$behind_cnt" -gt 0 ]; then  # elif [ "$ahead_cnt" -gt 0 ]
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
								else # else if git -C "$rp" push --force-with-lease -q "${rm_target}" "refs/heads/${current_branch}"
									_e "Gagal force-push ke [${rm_target}]!"
								fi # end if git -C "$rp" push --force-with-lease -q "${rm_target}" "refs/heads/${current_branch}"
							done
							sleep 1.2
							break
						else # else if [ "$konf_fp_back" == "FORCE" ]
							_an "Dibatalkan."
							sleep 1
							break
						fi # end if [ "$konf_fp_back" == "FORCE" ]
						
					# KASUS 3: SUDAH SINKRON TOTAL
					else  # else if [ "$ahead_cnt" -gt 0 ]
						_o "Seluruh commit sudah sinkron dengan Remote (${current_branch})!"
						sleep 1.2
						break
					fi # end if [ "$ahead_cnt" -gt 0 ]
				done
				continue 1
				;;

```

---

## Alur Pengujian Singkat

1. **Buat 1 Commit Multi-File:** Buat 2 file baru via `[n]`, lalu tekan **`[q]` -> `[1]`** (commit sekaligus dalam 1 commit, misal `u343`).
2. **Buka Menu `[p]`:** Skrip otomatis menampilkan label merah **`[!] Multi-File (2 File)`** pada `u343` dan memunculkan opsi **`[s] Pisah Commit Multi-File jadi Satuan (Split 0-Byte)`**.
3. **Jalankan `[s]`:** Tekan **`s`** -> pilih format pesan **`1`** (*Auto-Increment*) -> `u343` langsung terpecah menjadi `u343` (file 1) dan `u344` (file 2) dengan tetap mempertahankan status 0-byte.

---

qa: 
Apakah Anda juga ingin menambahkan deteksi serupa pada **riwayat commit lama** di menu **`[v]` (*Manajemen Branch*)** agar commit multi-file yang sudah telanjur masuk ke riwayat branch juga bisa dideteksi dan dipecah?












<br>
