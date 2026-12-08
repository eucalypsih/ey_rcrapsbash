# 

qc: 
mengecek bagian `[dD]` (Hapus File/Folder) untuk memastikan saat file baru (*untracked*) atau file lokal dihapus, entri barisnya di `.git/info/sparse-checkout` juga ikut dibersihkan secara otomatis

---

aa: 
Pada blok `[dD])` (*Hapus File atau Sub-Direktori*) di kode Anda saat ini, pembersihan entri baris di `.git/info/sparse-checkout` dan `$virtual_manifest_file` masih memiliki **3 celah** yang membuat jejak file/folder baru (*untracked* atau file spesifik yang didaftarkan lewat `_register_sparse_path`) tertinggal:

1. **Pada Opsi 1) Susutkan ke 0-Byte saja:**
   * Jika Anda menghapus sub-file atau sub-folder (mengandung `/`, misal `micro/README.md`), blok `if [[ "$target_hapus" != */* ]]` dilewati. Akibatnya:
     * Baris `/micro/README.md` tetap tertinggal di `.git/info/sparse-checkout`.
     * Jika folder induk `micro` menjadi kosong di disk setelah file di dalamnya dihapus, `micro` tetap tercatat di `$virtual_manifest_file` sebagai `[ sudah aktif ]` padahal fisiknya sudah hilang.

2. **Pada Opsi 2) Hapus Permanen dari Git (`git rm` atau `rm -rf untracked`):**
   * Tidak ada pembersihan entri di `.git/info/sparse-checkout` maupun `$virtual_manifest_file`.
   * Jika Anda menghapus file *untracked* baru (misal `micro/README.md`), entri `/micro/README.md` tetap ada di `.git/info/sparse-checkout` dan `micro` tetap tercatat di `$virtual_manifest_file` serta daftar `targets` menu utama.

---

## 1. Tambahkan Fungsi Helper `_unregister_sparse_path`

Tambahkan fungsi helper ini tepat di bawah `_register_sparse_path()` di bagian atas skrip agar pembersihan jalur berjalan rapi dan konsisten:

```bash
# =====================================================================
# FUNGSI HELPER GLOBAL: PEMBERSIHAN SPARSE PASIF (0-BYTE AMAN)
# Menghapus entri file/folder dari .git/info/sparse-checkout & manifest
# tanpa memicu checkout ulang massal.
# =====================================================================
_unregister_sparse_path() {
	local repo_dir="$1"
	local rel_target="$2"
	local manifest_file="${repo_dir}/.git/virtual_sparse_manifest"
	local sparse_info_file="${repo_dir}/.git/info/sparse-checkout"
	
	[ -z "$repo_dir" ] || [ -z "$rel_target" ] && return 1
	
	# 1. Hapus baris file spesifik maupun sub-path di bawah folder target dari sparse-checkout
	if [ -f "$sparse_info_file" ]; then
		awk -v p="/${rel_target}" '$0 != p && index($0, p "/") != 1' "$sparse_info_file" > "${sparse_info_file}.tmp" && \
			mv "${sparse_info_file}.tmp" "$sparse_info_file"
	fi
	
	# 2. Bersihkan folder induk yang kosong di disk (jika bukan root)
	local parent_rel
	parent_rel=$(dirname "$rel_target")
	while [ "$parent_rel" != "." ] && [ "$parent_rel" != "/" ] && [ -n "$parent_rel" ]; do
		rmdir "${repo_dir}/${parent_rel}" 2>/dev/null || break
		parent_rel=$(dirname "$parent_rel")
	done
	
	# 3. Jika item tingkat pertama sudah tidak ada di disk maupun di HEAD,
	#    hapus juga dari virtual_sparse_manifest
	local top_item="${rel_target%%/*}"
	if [ -n "$top_item" ] && [ -f "$manifest_file" ]; then
		if [ ! -e "${repo_dir}/${top_item}" ]; then
			awk -v t="$top_item" '$0 != t' "$manifest_file" > "${manifest_file}.tmp" && \
				mv "${manifest_file}.tmp" "$manifest_file"
		fi
	fi
}

```

---

## 2. Perbaikan pada Blok `[dD])` (Opsi 1 dan Opsi 2)

Ganti bagian `case "$mode_hapus" in ... esac` di dalam blok `[dD])` (sekitar baris 1680–1735) dengan kode berikut:

```bash
							case "$mode_hapus" in
								1)
									_ic "Menyusutkan '${target_hapus}' kembali ke mode virtual 0-byte..."
									# 1. Kembalikan flag skip-worktree agar git status bersih total tanpa ' D'
									git -C "$rp" ls-files -z -- "$target_hapus" 2>/dev/null | \
										xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
									
									# 2. Hapus wujud fisik di penyimpanan lokal
									rm -rf "$full_target_path"
									
									# 3. Bersihkan entri dari .git/info/sparse-checkout & folder kosong
									_unregister_sparse_path "$rp" "$target_hapus"
									
									# 4. Segarkan daftar targets menu utama (jika item untracked ikut hilang)
									_refresh_targets "$rp"
									
									_o "'${target_hapus}' berhasil disusutkan ke 0-byte & dibersihkan dari sparse-checkout."
									sleep 1
									;;
								2)
									_ic "Menghapus permanen '${target_hapus}' dari Git & penyimpanan..."
									if git -C "$rp" ls-files --error-unmatch "$target_hapus" &>/dev/null; then
										# Lepas skip-worktree dulu agar git rm berjalan mulus tanpa error
										git -C "$rp" ls-files -z -- "$target_hapus" 2>/dev/null | \
											xargs -0 -r git -C "$rp" update-index --no-skip-worktree -- 2>/dev/null
										
										git -C "$rp" rm -rf "$target_hapus" >/dev/null 2>&1
										_unregister_sparse_path "$rp" "$target_hapus"
										_refresh_targets "$rp"
										_o "'${target_hapus}' dihapus permanen dan dicatat di staging area Git."
									else
										# Jika file/folder baru (untracked) dan belum di-commit
										rm -rf "$full_target_path"
										_unregister_sparse_path "$rp" "$target_hapus"
										_refresh_targets "$rp"
										_o "Berkas untracked '${target_hapus}' dihapus & dibersihkan dari sparse-checkout."
									fi
									sleep 1
									;;
								*)
									_c "Penghapusan dibatalkan."
									sleep 0.8
									;;
							esac

```

- sebelum diubah
```bash
							_menu_opt "1" "$FG_CYAN" "Susutkan ke 0-Byte saja" "(Hapus fisik lokal, tetap ada di Git)"
							_menu_opt "2" "$RED"     "Hapus Permanen dari Git" "(git rm - akan terhapus di Remote)"
							_menu_opt "3" "$FG_REDUP" "Batal"
							_line "-" 50 "$FG_CYAN"
							_p "Pilih jenis penghapusan (1/2/3)"
							read -r mode_hapus
							
							case "$mode_hapus" in
								1)
									_ic "Menyusutkan '${target_hapus}' kembali ke mode virtual 0-byte..."
									# Kembalikan flag skip-worktree agar git status bersih total tanpa ' D'
									git -C "$rp" ls-files -z -- "$target_hapus" 2>/dev/null | xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
									
									# 2. Hapus wujud fisik di penyimpanan lokal
									rm -rf "$full_target_path"
									
									# 3. Jika target adalah folder/item induk tingkat pertama (tidak mengandung '/'),
									#    hapus juga dari virtual_manifest_file dan perbarui sparse-checkout
									if [[ "$target_hapus" != */* ]]; then
										sed -i "\|^${target_hapus}$|d" "$virtual_manifest_file"
										
										new_sparse_list=("!/*")
										while IFS= read -r line || [[ -n "$line" ]]; do
											[ -n "$line" ] && new_sparse_list+=("/${line}")
										done < "$virtual_manifest_file"
										
										git -C "$rp" sparse-checkout set --no-cone "${new_sparse_list[@]}" >/dev/null 2>&1
									fi
									
									# 4. Segarkan indeks biner secara ringan
									git -C "$rp" update-index --refresh &>/dev/null
									_o "'${target_hapus}' berhasil dihapus dari disk lokal tanpa jejak ' D'."
									sleep 1
									;;
								2)
									# Logika Git RM: Cek apakah file sudah pernah di-track oleh git sebelumnya
									_ic "Menghapus permanen '${target_hapus}' dari Git & penyimpanan..."
									if git -C "$rp" ls-files --error-unmatch "$target_hapus" &>/dev/null; then
										# Pastikan skip-worktree dilepas dulu agar git rm berjalan mulus tanpa error
										git -C "$rp" ls-files -z -- "$target_hapus" 2>/dev/null | xargs -0 -r git -C "$rp" update-index --no-skip-worktree -- 2>/dev/null
										
										# Jika sudah di-track, gunakan git rm secara rekursif untuk folder/file
										git -C "$rp" rm -rf "$target_hapus"
										_o "'${target_hapus}' dihapus permanen dan dicatat di staging area Git."
									else
										# Jika file baru (untracked) dan belum di-commit, hapus secara fisik langsung
										rm -rf "$full_target_path"
										_o "Berkas untracked '${target_hapus}' telah dihapus fisik."
									fi
									sleep 1
									;;
								*)
									_c "Penghapusan dibatalkan."
									sleep 0.8
									;;
							esac
						else
							_an "Pilihan tidak valid."
							sleep 1

```

- sesudah diubah
```bash
							_menu_opt "1" "$FG_CYAN" "Susutkan ke 0-Byte saja" "(Hapus fisik lokal, tetap ada di Git)"
							_menu_opt "2" "$RED"     "Hapus Permanen dari Git" "(git rm - akan terhapus di Remote)"
							_menu_opt "3" "$FG_REDUP" "Batal"
							_line "-" 50 "$FG_CYAN"
							_p "Pilih jenis penghapusan (1/2/3)"
							read -r mode_hapus
							
							case "$mode_hapus" in
								1)
									_ic "Menyusutkan '${target_hapus}' kembali ke mode virtual 0-byte..."
									# Kembalikan flag skip-worktree agar git status bersih total tanpa ' D'
									git -C "$rp" ls-files -z -- "$target_hapus" 2>/dev/null | xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
									
									# 2. Hapus wujud fisik di penyimpanan lokal
									rm -rf "$full_target_path"
									
									# 3. Bersihkan entri dari .git/info/sparse-checkout & folder kosong
									_unregister_sparse_path "$rp" "$target_hapus"
									
									# 4. Segarkan daftar targets menu utama (jika item untracked ikut hilang)
									_refresh_targets "$rp"
									
									_o "'${target_hapus}' berhasil disusutkan ke 0-byte & dibersihkan dari sparse-checkout."
									sleep 1
									;;
								2)
									# Logika Git RM: Cek apakah file sudah pernah di-track oleh git sebelumnya
									_ic "Menghapus permanen '${target_hapus}' dari Git & penyimpanan..."
									if git -C "$rp" ls-files --error-unmatch "$target_hapus" &>/dev/null; then
										# Pastikan skip-worktree dilepas dulu agar git rm berjalan mulus tanpa error
										git -C "$rp" ls-files -z -- "$target_hapus" 2>/dev/null | xargs -0 -r git -C "$rp" update-index --no-skip-worktree -- 2>/dev/null
										
										# Jika sudah di-track, gunakan git rm secara rekursif untuk folder/file
										git -C "$rp" rm -rf "$target_hapus"
										_o "'${target_hapus}' dihapus permanen dan dicatat di staging area Git."
									else
										# Jika file baru (untracked) dan belum di-commit, hapus secara fisik langsung
										rm -rf "$full_target_path"
										_o "Berkas untracked '${target_hapus}' telah dihapus fisik."
									fi
									sleep 1
									;;
								*)
									_c "Penghapusan dibatalkan."
									sleep 0.8
									;;
							esac
						else
							_an "Pilihan tidak valid."
							sleep 1

```

## Apa yang Otomatis Terjadi Sekarang Saat Menghapus File/Folder?

* **Menghapus file baru (*untracked*):** File fisik dihapus, entri `/folder/file` otomatis terhapus dari `.git/info/sparse-checkout`, folder induk kosong dihapus otomatis (`rmdir`), dan menu utama Sparse-Checkout langsung diperbarui (`_refresh_targets`).
* **Menyusutkan file/folder lama (Opsi 1):** Tidak lagi memanggil `git sparse-checkout set` ulang (yang lambat), melainkan langsung menghapus barisnya secara pasif di `.git/info/sparse-checkout` sambil mengunci bit `skip-worktree`.

---

qa: 
Apakah Anda juga ingin pembersihan `_unregister_sparse_path` ini diterapkan saat Anda **menonaktifkan folder lewat angka menu utama (`[0-9]*`)** agar file spesifik di dalam folder tersebut yang sempat didaftarkan lewat `[nN]` atau `[aA]` ikut dibersihkan dari `.git/info/sparse-checkout`?
























<br>
