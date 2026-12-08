# 

qa: 
Apakah Anda juga ingin pembersihan `_unregister_sparse_path` ini diterapkan saat Anda **menonaktifkan folder lewat angka menu utama (`[0-9]*`)** agar file spesifik di dalam folder tersebut yang sempat didaftarkan lewat `[nN]` atau `[aA]` ikut dibersihkan dari `.git/info/sparse-checkout`?

---

qc: 
ingin pembersihan `_unregister_sparse_path` ini diterapkan saat Anda **menonaktifkan folder lewat angka menu utama (`[0-9]*`)** agar file spesifik di dalam folder tersebut yang sempat didaftarkan lewat `[aA]` ikut dibersihkan dari `.git/info/sparse-checkout`

---

aa: 
Pada blok `[0-9]*)` di menu utama, Anda juga bisa mengganti pemanggilan `git sparse-checkout set` yang lambat dengan `_unregister_sparse_path` yang jauh lebih cepat dan bersih (karena langsung menyapu bersih baik entri `/folder` maupun sub-file `/folder/file.ext` yang sempat didaftarkan lewat `[aA]` atau `[nN]`).

### Kode Perbaikan pada Blok `[0-9]*)` (Saat Menonaktifkan Folder)

Ganti isi blok `if [[ "$konfirmasi_nonaktif" =~ ^[yY]$ ]]; then ... fi` di dalam `[0-9]*)` (sekitar baris 1938–2008) dengan kode berikut:

```bash
					if [[ "$konfirmasi_nonaktif" =~ ^[yY]$ ]]; then
						_ic "Memproses penonaktifkan /${selected_folder} ke status 0-byte..."
						
						# 1. Kembalikan bit skip-worktree untuk seluruh file di dalam item ini
						#    agar Git tidak menganggapnya terhapus (' D') setelah rm -rf
						git -C "$rp" ls-files -z -- "$selected_folder" 2>/dev/null | \
							xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
						
						# 2. Hapus wujud fisik lokal jika ada
						if [ -e "$target_folder_fisik" ]; then
							rm -rf "$target_folder_fisik"
						fi
						
						# 3. Hapus dari virtual_manifest_file & bersihkan seluruh sub-path
						#    (termasuk file dari [aA] dan [nN]) di .git/info/sparse-checkout
						awk -v t="$selected_folder" '$0 != t' "$virtual_manifest_file" > "${virtual_manifest_file}.tmp" && \
							mv "${virtual_manifest_file}.tmp" "$virtual_manifest_file"
						_unregister_sparse_path "$rp" "$selected_folder"
						
						# 4. Segarkan daftar targets (menghapus item dari menu jika item tsb untracked)
						_refresh_targets "$rp"
						
						_o "Item /${selected_folder} berhasil dinonaktifkan & dibersihkan dari sparse-checkout!"
						sleep 1
					else
						_c "Tindakan dibatalkan. Folder tetap aktif aman."
						sleep 0.5
					fi

```

- sebelum diubah
```bash
					_pd "Apakah Anda ingin MENONAKTIFKAN & HAPUS FISIK folder ini dari penyimpanan?"
					fi
					
					read -r konfirmasi_nonaktif
					
					if [[ "$konfirmasi_nonaktif" =~ ^[yY]$ ]]; then
						_ic "Memproses penonaktifkan folder /${selected_folder}..."
						
						# Menghapus folder dari file manifest virtual
						# Menggunakan grep -v untuk membuang baris yang sama persis
						# tampung_manifest=$(grep -vX "${selected_folder}" "$virtual_manifest_file" 2>/dev/null)
						# echo "$tampung_manifest" > "$virtual_manifest_file"
						
						# Hapus nama folder dari database manifest teks internal skrip
						# Hapus dari manifest virtual teks skrip
						sed -i "/^${selected_folder}$/d" "$virtual_manifest_file"
						
						# Membuat daftar baru yang mengecualikan folder terpilih
						# Menyusun daftar sparse checkout baru dengan mengecualikan folder terpilih
						# Menyusun kembali aturan sparse checkout git asli berdasarkan manifes yang tersisa
						new_sparse_list=()
						# Pastikan README.md atau rules default dasar tetap ada
						new_sparse_list+=("!/*") # Aturan pengaman dasar default
						
						while IFS= read -r line || [[ -n "$line" ]]; do
							[ -n "$line" ] && new_sparse_list+=("/${line}")
						done < "$virtual_manifest_file"
						
						# Terapkan ulang daftar sparse-checkout yang baru
						if git -C "$rp" sparse-checkout set --no-cone "${new_sparse_list[@]}"; then
							_o "Folder /${selected_folder} BERHASIL dinonaktifkan dari Git!"
						else
							_e "Gagal memperbarui sparse-checkout list."
							sleep 1.5
							continue 1
						fi
						
						# Seketika hapus folder fisik lokal jika ada
						# 3. Musnahkan wujud fisik sisa download di disk lokal (kembali ke 0-byte sejati)
						# if [ -d "$target_folder_fisik" ]; then
						#   _ic "Memusnahkan direktori fisik lokal secara otomatis..."
						#   rm -rf "$target_folder_fisik"
						#   _o "Folder fisik '${selected_folder}' berhasil dihapus sepenuhnya."
						# fi
						
						# =================================================================
						# KOREKSI & OPTIMASI PARALEL KILAT UNTUK PEMBERSIHAN DISK
						# =================================================================
						_ic "Membersihkan metadata indeks dan wujud fisik sisa secara aman..."
						
						# =================================================================
						# KOREKSI & OPTIMASI PARALEL KILAT UNTUK PEMBERSIHAN DISK & INDEKS
						# =================================================================
						_ic "Mengembalikan flag skip-worktree dan membersihkan fisik sisa secara aman..."
						
						# A. Kembalikan bit skip-worktree untuk seluruh file di dalam folder ini
						#    agar Git tidak menganggapnya terhapus (' D') setelah rm -rf
						git -C "$rp" ls-files -z -- "$selected_folder" 2>/dev/null | \
							xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
						
						# C. Gunakan pembacaan internal pohon kerja instan (Sangat Ringan dibanding read-tree -mu)
						# C. Segarkan indeks biner secara ringan
						git -C "$rp" update-index --refresh &>/dev/null
						
						# D. Hapus folder fisik lokal jika tersisa untuk mengembalikan status 0-byte sejati
						if [ -d "$target_folder_fisik" ]; then
							rm -rf "$target_folder_fisik"
						fi
						
						# C. ELIMINASI: Menghapus perintah 'git gc --prune=now' yang memicu hang/freeze berat di Termux
						# Basis data Git dibiarkan dikompresi berkala secara alami saja.
						
						_o "Item /${selected_folder} berhasil disusutkan kembali ke status 0-byte sejati!"
						sleep 1
						
					else
						_c "Tindakan dibatalkan. Folder tetap aktif aman."
						sleep 0.5
					fi
				else
					# Jika belum aktif, lakukan proses ADD seperti semula
					# JIKA FOLDER BELUM AKTIF (AKAN MELAKUKAN PROSES AKTIVASI / ADD FOLDER)
					# PERBAIKAN: Jika belum ada, cukup daftarkan polanya secara virtual (TANPA git checkout penuh)
					# PROSEDUR AKTIVASI VIRTUAL (0-BYTE DISK SEJATI)
					_ic "Mendaftarkan /${selected_folder} ke manifest virtual memori..."

```

- sesudah diubah
```bash
					_pd "Apakah Anda ingin MENONAKTIFKAN & HAPUS FISIK folder ini dari penyimpanan?"
					fi
					
					read -r konfirmasi_nonaktif
					
					if [[ "$konfirmasi_nonaktif" =~ ^[yY]$ ]]; then
						_ic "Memproses penonaktifkan /${selected_folder} ke status 0-byte..."
						
						# 1. Kembalikan bit skip-worktree untuk seluruh file di dalam item ini
						#    agar Git tidak menganggapnya terhapus (' D') setelah rm -rf
						git -C "$rp" ls-files -z -- "$selected_folder" 2>/dev/null | \
							xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
						
						# 2. Hapus wujud fisik lokal jika ada
						if [ -e "$target_folder_fisik" ]; then
							rm -rf "$target_folder_fisik"
						fi
						
						# 3. Hapus dari virtual_manifest_file & bersihkan seluruh sub-path
						#    (termasuk file dari [aA] dan [nN]) di .git/info/sparse-checkout
						awk -v t="$selected_folder" '$0 != t' "$virtual_manifest_file" > "${virtual_manifest_file}.tmp" && \
							mv "${virtual_manifest_file}.tmp" "$virtual_manifest_file"
						_unregister_sparse_path "$rp" "$selected_folder"
						
						# 4. Segarkan daftar targets (menghapus item dari menu jika item tsb untracked)
						_refresh_targets "$rp"
						
						_o "Item /${selected_folder} berhasil dinonaktifkan & dibersihkan dari sparse-checkout!"
						sleep 1
					else
						_c "Tindakan dibatalkan. Folder tetap aktif aman."
						sleep 0.5
					fi
				else
					# Jika belum aktif, lakukan proses ADD seperti semula
					# JIKA FOLDER BELUM AKTIF (AKAN MELAKUKAN PROSES AKTIVASI / ADD FOLDER)
					# PERBAIKAN: Jika belum ada, cukup daftarkan polanya secara virtual (TANPA git checkout penuh)
					# PROSEDUR AKTIVASI VIRTUAL (0-BYTE DISK SEJATI)
					_ic "Mendaftarkan /${selected_folder} ke manifest virtual memori..."

```

## Keuntungan Perubahan Ini pada `[0-9]*)`

* **Sapu Bersih File dari `[aA]` dan `[nN]`:** Karena `_unregister_sparse_path` memakai filter `index($0, p "/") != 1`, menonaktifkan folder `/bash` langsung menghapus semua baris `/bash/...` di `.git/info/sparse-checkout` sekaligus.
* **Jauh Lebih Cepat:** Menghilangkan pemanggilan `git sparse-checkout set --no-cone`, sehingga penonaktifan folder berjalan dalam hitungan milidetik tanpa memicu pemeriksaan ulang seluruh *worktree*.
* **Auto-Clean Item *Untracked*:** Jika item yang dinonaktifkan adalah folder baru yang belum di-commit (seperti `/micro`), pemanggilan `_refresh_targets "$rp"` langsung menghapusnya dari daftar menu utama setelah wujud fisiknya dihapus.

---

qa: 
Apakah Anda ingin saya mengecek bagian `[aA]` (Aktivasi File Massal) juga agar pendaftarannya menggunakan cara pasif yang selaras dan tidak memicu pengunduhan folder yang tidak diinginkan?

































<br>
