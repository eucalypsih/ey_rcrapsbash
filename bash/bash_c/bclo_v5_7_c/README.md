# 

qc: 
ada bagian lain di menu `[c]` (Commit Satuan) yang perlu disesuaikan agar tetap sinkron dengan item *untracked* tersebut

---

aa: 
Di blok `[cC])` (*Commit File Lokal Satuan*) pada file terbaru Anda, ada **2 hal penting** yang perlu disesuaikan agar sinkron dengan item *untracked* sekaligus aman 0-byte (tidak ikut mengunduh seluruh isi folder induk saat di-commit):

1. **Refresh `targets` setelah commit satuan berhasil:** Di kode Anda saat ini (sekitar baris 1152), setelah `new_commit_id` dibuat, skrip menjalankan:

```bash
mapfile -t targets < <(git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null)

```

   Jika ada 2 file baru (*untracked*) lalu Anda men-commit 1 file saja, baris ini akan menghapus file kedua dari daftar menu utama karena `ls-tree HEAD` hanya membaca yang sudah di-commit.

2. **Pendaftaran `sparse-checkout` untuk file baru (`??`):** File baru yang dibuat di `[nN])` perlu dicatat ke `.git/info/sparse-checkout` **secara pasif** (menulis barisnya saja) tanpa memanggil `git sparse-checkout add` (yang memicu unduhan blob folder), dan induk foldernya dicatat ke `$virtual_manifest_file`.

---

## Kode Perbaikan pada Blok `[cC])`

Ganti bagian penyuntikan blob dan pembaruan `targets` di dalam blok `[cC])` (sekitar baris 1106–1155) dengan kode berikut:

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
							
							# [PERBAIKAN] Daftarkan HANYA file spesifik ini secara pasif (tanpa trigger download folder)
							sparse_info_file="${rp}/.git/info/sparse-checkout"
							if [ -f "$sparse_info_file" ] && ! grep -qxF "/${sel_file}" "$sparse_info_file" 2>/dev/null; then
								echo "/${sel_file}" >> "$sparse_info_file"
							fi
							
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
								
								# [PERBAIKAN] Gabungkan HEAD + item fisik untracked agar item baru lain tetap tampil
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

---

## Peringatan Tambahan pada Baris `sparse-checkout add` Awal di `[nN])`

Di dalam blok `[nN])` Anda (sekitar baris 1330), terdapat baris ini sebelum `mkdir -p`:

```bash
git -C "$rp" sparse-checkout add "$selected_virtual_file" >/dev/null 2>&1

```

Sebaiknya **hapus/ganti** baris tersebut juga dengan penulisan langsung ke `.git/info/sparse-checkout` (atau pindahkan ke blok validasi setelah file disimpan) karena jika file baru belum ada di remote, `sparse-checkout add` tetap memicu pemindaian indeks dan membuat file kosong di `.git/info/sparse-checkout` meski Anda batal menyimpan di `micro`.

---

qa: 
Apakah Anda ingin saya merangkum seluruh perubahan di `[nN])` dan `[cC])` ke dalam fungsi helper terpusat (misal `_refresh_targets` dan `_register_sparse_path`) agar kode utama tetap ringkas dan tidak mengulang blok logika yang sama?







<br>
