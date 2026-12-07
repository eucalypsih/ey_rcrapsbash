# 

qa: 


---

qc: 
ada bagian lain di menu `[c]` (Commit Satuan) yang perlu disesuaikan agar tetap sinkron dengan item *untracked* tersebut

---

aa: 
Pada blok `[cC])` (*Commit File Lokal Satuan*), ada **3 bagian krusial** yang perlu disesuaikan agar pembaruan `targets` tidak menghapus item *untracked* lain yang belum di-commit, sekaligus memastikan tanda kutip pada path file yang memiliki spasi tetap terbaca bersih oleh `hash-object`:

1. **Refresh `targets` setelah commit satuan berhasil:** Saat ini di dalam `[cC])` tertulis:

```bash
mapfile -t targets < <(git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null)

```

   Jika Anda punya 2 file baru (*untracked*), lalu men-commit 1 file di `[cC])`, baris di atas akan menimpa `targets` hanya dengan isi `HEAD`, sehingga file kedua yang belum di-commit hilang dari menu utama!

2. **Penanganan `status --porcelain` pada folder baru (`?? micro/`):** Jika `git status --porcelain=v1 --untracked-files=all` mengembalikan entri dengan *escape sequence* atau spasi, `printf '%b'` memastikan path diekstrak utuh tanpa rusak.

3. **Sinkronisasi `sparse-checkout` untuk file baru (`??`):** Setelah file baru berhasil di-commit secara biner (`commit-tree` + `update-ref`), mendaftarkan `sel_file` ke `sparse-checkout add` memastikan Git tidak menyembunyikan file tersebut jika suatu saat sparse-checkout disegarkan.

---

## Kode Perbaikan pada Blok `[cC])`

Ganti bagian eksekusi commit di dalam blok `[cC])` (mulai dari baris `# Pastikan index bersih sejajar HEAD sebelum menyuntikkan 1 file ini` hingga penutup `if [ -n "$new_commit_id" ]; then ... fi`) dengan kode berikut:

```bash
						_ic "Menyuntikkan '${sel_file}' ke objek commit biner..."
						
						# Pastikan index bersih sejajar HEAD sebelum menyuntikkan 1 file ini
						parent_id=$(git -C "$rp" rev-parse HEAD 2>/dev/null)
						[ -n "$parent_id" ] && git -C "$rp" read-tree "$parent_id" 2>/dev/null
						
						if [[ "$sel_st" =~ D ]]; then
							git -C "$rp" update-index --force-remove -- "$sel_file" 2>/dev/null
						else
							new_blob_sha=$(git -C "$rp" hash-object -w -- "${rp}/${sel_file}" 2>/dev/null)
							if [ -z "$new_blob_sha" ]; then
								_e "Gagal membuat objek blob untuk '${sel_file}'."
								sleep 1.5
								continue
							fi
							f_mode="100644"
							[ -x "${rp}/${sel_file}" ] && f_mode="100755"
							git -C "$rp" update-index --add --cacheinfo "${f_mode},${new_blob_sha},${sel_file}" 2>/dev/null
							git -C "$rp" update-index --no-skip-worktree -- "$sel_file" 2>/dev/null
							
							# Pastikan item baru terdaftar di sparse-checkout & virtual manifest
							git -C "$rp" sparse-checkout add "$sel_file" >/dev/null 2>&1
							top_c_item="${sel_file%%/*}"
							if [ -n "$top_c_item" ] && ! grep -qxF "$top_c_item" "$virtual_manifest_file" 2>/dev/null; then
								echo "$top_c_item" >> "$virtual_manifest_file"
							fi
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
								
								# [PERBAIKAN] Gabungkan HEAD + item fisik untracked agar file baru lain tetap tampil di menu
								mapfile -t targets < <(
									{
										git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null
										if [ -d "$rp" ]; then
											find "$rp" -mindepth 1 -maxdepth 1 ! -name '.git' 2>/dev/null | sort | while IFS= read -r local_path; do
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

```

## Hasil Sinkronisasi Setelah Commit di `[c]`

* **File yang sudah di-commit** (misal `micro/README.md`) langsung berpindah status di menu utama dari `(1 File: +1 -0)` menjadi `(Butuh Sinkronisasi: +1 Commit | +1 -0)` dengan badge commit-nya.
* **File *untracked* lain yang belum di-commit** tetap aman terjaga di daftar menu utama (`targets`) tanpa terhapus saat refresh.

---

qa: 
Apakah Anda ingin menerapkan helper fungsi terpusat (misal `_refresh_targets`) agar pembaruan daftar `targets` di awal repositori, menu `[n]`, menu `[c]`, menu `[i]`, dan menu `[v]` semuanya otomatis menyertakan item *untracked* secara konsisten?


---











<br>
