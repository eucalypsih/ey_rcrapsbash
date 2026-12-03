# 

qs: 
```bash
 [2] /bash         [ sudah aktif ] (Butuh Sinkronisasi: +1 Commit | +83 -0)
      └─ bash/bash_c/bclo_v5_1_fix_p_if_reorder_ok/README.md [Baru/A] (+83 -0) [Commit: 606cfd4 u342] [Push Biasa]

menambahkan fitur ubah pesan

```

---

aa: 
Untuk mengubah pesan commit yang sudah dibuat secara lokal (seperti `[Commit: 606cfd4 u342]`) tanpa merusak status virtual 0-byte, kita dapat menambahkan opsi **`[m]` (Ubah Pesan Commit / Reword)** langsung di dalam sub-menu `[p]` *(Push Bertahap)* maupun di menu `[v]` *(Manajemen Branch)*—namun meletakkannya di dalam sub-menu `[p]` adalah tempat paling strategis karena di sana daftar seluruh commit lokal yang belum di-push sudah ditampilkan lengkap dengan nomor urutnya.

## Cara Kerja Ubah Pesan Commit 0-Byte (`commit-tree` + `merge-tree`)

* **Jika Commit Teratas (`HEAD`):** Langsung mengambil `tree` dari commit tersebut dan membungkusnya dengan pesan baru via `git commit-tree "$tree_sha" -S -p "$parent_sha"`, lalu menggeser `refs/heads/$current_branch` (0-byte instan).
* **Jika Commit di Tengah Antrean (Bukan `HEAD`):** Mengubah pesan pada commit target lalu menyusun ulang commit-commit di atasnya menggunakan `git merge-tree --write-tree` dan menandatangani ulang semuanya (`-S`) di memori biner tanpa menyentuh file disk.

---

## Kode Penerapan di dalam Sub-Menu `[pP])` (`main.sh`)

**1. Tambahkan baris opsi `[m]` pada tampilan menu di dalam `[pP])` (tepat di bawah `echo -e "  [a] ${FG_GREEN}Push Semua Sekaligus..."`):**

```bash
						echo -e " [a] ${FG_GREEN}Push Semua Sekaligus (${ahead_cnt} Commit)${NC}"
						echo -e " [m] ${FG_YELLOW}Ubah Pesan Commit (Reword 0-Byte)${NC}"
						echo -e " [b] ${FG_YELLOW}Kembali ke Menu Sparse-Checkout${NC}"

```

**2. Tambahkan blok `elif [[ "$p_pilih" =~ ^[mM]$ ]]; then` tepat setelah `[[ "$p_pilih" =~ ^[bB]$ ]] && break` di dalam `[pP])`:**

```bash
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
						fi

```

- sebelum diubah
```bash
						[[ "$p_pilih" =~ ^[bB]$ ]] && break
						
						target_push_sha=""
						target_push_label=""
						
						if [[ "$p_pilih" =~ ^[aA]$ ]]; then
							target_push_sha="refs/heads/${current_branch}"
							target_push_label="SEMUA (${ahead_cnt} Commit)"
							
						elif [[ "$p_pilih" =~ ^[0-9]+$ ]] && [ "$p_pilih" -ge 1 ] && [ "$p_pilih" -le "${#pending_commits[@]}" ]; then

```

- sesudah diubah
```bash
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

```

## Cara Menggunakan Fitur Ubah Pesan

1. Dari menu utama, tekan `[p]` *(Push Bertahap / Pilih Urutan)*.
2. Ketik `m` *(Ubah Pesan Commit)*, lalu masukkan nomor commit (misalnya `1` untuk `606cfd4 u342`).
3. Ketik pesan baru yang diinginkan dan tekan `[Enter]`.
4. Hash dan pesan commit langsung berubah di antrean maupun saat Anda kembali ke menu utama, tanpa menyentuh file disk maupun merusak tanda tangan SSH.

---

qa: 
Apakah Anda juga ingin menambahkan opsi **gabung commit (`squash`)** di dalam menu `[p]` agar jika ada dua commit kecil (misal `u341` dan `u342`), Anda bisa menyatukannya menjadi satu commit sebelum di-push?






















<br>
