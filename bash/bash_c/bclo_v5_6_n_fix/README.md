



Penyebab utama seluruh isi folder `/bash` ikut terunduh adalah baris perintah ini di dalam blok pasca-edit `[nN])`:

```bash
git -C "$rp" sparse-checkout add "$top_level_item" >/dev/null 2>&1

```

### Mengapa Perintah Ini Mengunduh Semua File?

1. **Perilaku Bawaan `git sparse-checkout add`:** Perintah `sparse-checkout add` bukan sekadar mencatat nama pola ke file `.git/info/sparse-checkout`, melainkan langsung menjalankan *checkout* otomatis untuk menarik seluruh *blob* (isi file) dari remote yang cocok dengan pola tersebut.
2. **Dampak pada Folder Lama (`$top_level_item = "bash"`):**
   * Saat Anda membuat file baru di root (`micro/README.md`), `top_level_item` adalah `micro` (folder baru yang belum ada di remote), sehingga tidak ada yang diunduh.
   * Namun, saat Anda membuat file baru di folder lama seperti `/bash/tes.sh`, nilai `top_level_item` menjadi `bash`. Perintah `git sparse-checkout add "bash"` memerintahkan Git untuk **mengunduh semua file di dalam `/bash` dari GitHub sekaligus**, yang langsung membuat ukuran `du -sh` membengkak.

---

## Solusi Perbaikan pada Blok `[nN])`

Jangan pernah memanggil `git sparse-checkout add` pada folder induk (`$top_level_item`). Cukup daftarkan **file spesifik yang baru dibuat** (`$selected_virtual_file`) atau langsung tulis polanya secara manual ke `.git/info/sparse-checkout` tanpa memicu pengunduhan blob remote:

```bash
						# =================================================================
						# VALIDASI: PERTAHANKAN HANYA JIKA FILE BENAR-BENAR DISIMPAN
						# =================================================================
						if [ -s "$full_new_file_path" ] || [ "$mtime_sesudah" -gt "$mtime_sebelum" ]; then
							top_level_item="${selected_virtual_file%%/*}"
							
							# 1. Daftarkan ke virtual_manifest_file agar berstatus [ sudah aktif ]
							if [ -n "$top_level_item" ] && ! grep -qxF "$top_level_item" "$virtual_manifest_file" 2>/dev/null; then
								echo "$top_level_item" >> "$virtual_manifest_file"
							fi
							
							# 2. [PERBAIKAN] Daftarkan HANYA file baru spesifik ($selected_virtual_file),
							#    JANGAN pernah jalankan sparse-checkout add pada folder induk ($top_level_item)!
							sparse_info_file="${rp}/.git/info/sparse-checkout"
							if [ -f "$sparse_info_file" ] && ! grep -qxF "/${selected_virtual_file}" "$sparse_info_file" 2>/dev/null; then
								echo "/${selected_virtual_file}" >> "$sparse_info_file"
							fi
							
							# 3. Perbarui daftar targets menu sparse (gabungkan HEAD + item baru)
							mapfile -t targets < <(
								{
									git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null
									if [ -d "${rp}/${top_level_item}" ]; then
										printf "tree\t%s\n" "$top_level_item"
									elif [ -f "${rp}/${top_level_item}" ]; then
										printf "blob\t%s\n" "$top_level_item"
									fi
								} | awk -F'\t' '!seen[$2]++'
							)
							_o "File '${selected_virtual_file}' berhasil disimpan & aktif di menu (0-Byte Aman)!"
							sleep 0.8
						else
							rm -f "$full_new_file_path"
							rmdir -p "$new_parent_dir" 2>/dev/null
							_w "File tidak disimpan. Pembuatan '${selected_virtual_file}' dibatalkan."
							sleep 1.0
						fi

```

- sebelum diubah
```bash
						# =================================================================
						# [PERBAIKAN] SINKRONISASI MANIFEST & DAFTAR MENU SPARSE PASCA-EDIT
						# VALIDASI: PERTAHANKAN HANYA JIKA FILE BENAR-BENAR DISIMPAN
						# =================================================================
						if [ -s "$full_new_file_path" ] || [ "$mtime_sesudah" -gt "$mtime_sebelum" ]; then
							# Ambil nama folder/item tingkat pertama (misal: "micro" dari "micro/README.md")
							top_level_item="${selected_virtual_file%%/*}"
							
							# 1. Daftarkan ke virtual_manifest_file agar berstatus [ sudah aktif ]
							if [ -n "$top_level_item" ] && ! grep -qxF "$top_level_item" "$virtual_manifest_file" 2>/dev/null; then
								echo "$top_level_item" >> "$virtual_manifest_file"
							fi
							# 2. Daftarkan juga ke sparse-checkout agar terlacak utuh
							git -C "$rp" sparse-checkout add "$top_level_item" >/dev/null 2>&1
							
							# 3. Gabungkan daftar item dari HEAD dan folder/file baru di root
							#    agar langsung tampil di menu Sparse-Checkout sebelum di-commit
							# 3. Perbarui daftar targets menu sparse (gabungkan HEAD + item baru)
							mapfile -t targets < <(
								{
									git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null
									if [ -d "${rp}/${top_level_item}" ]; then
										printf "tree\t%s\n" "$top_level_item"
									elif [ -f "${rp}/${top_level_item}" ]; then
										printf "blob\t%s\n" "$top_level_item"
									fi
								} | awk -F'\t' '!seen[$2]++'
							)
							_o "File '${selected_virtual_file}' berhasil disimpan & aktif di menu!"
							sleep 0.8
						else
							# Jika keluar dari micro tanpa Ctrl+S (tidak disimpan):
							# Hapus file kosong tiruan dan folder kosong baru agar disk tetap bersih 0-byte
							rm -f "$full_new_file_path"
							rmdir -p "$new_parent_dir" 2>/dev/null
							_w "File tidak disimpan. Pembuatan '${selected_virtual_file}' dibatalkan."
							sleep 1.0
						fi
					fi # end if nama_file_murni kosong
				else
					_an "Pilihan tidak valid."
					sleep 1
				fi # end if folder_num_pilihan valid
				;; # Menutup opsi [nN] dengan benar
				
				

```

- sesudah diubah
```bash
						# =================================================================
						# [PERBAIKAN] SINKRONISASI MANIFEST & DAFTAR MENU SPARSE PASCA-EDIT
						# VALIDASI: PERTAHANKAN HANYA JIKA FILE BENAR-BENAR DISIMPAN
						# =================================================================
						if [ -s "$full_new_file_path" ] || [ "$mtime_sesudah" -gt "$mtime_sebelum" ]; then
							# Ambil nama folder/item tingkat pertama (misal: "micro" dari "micro/README.md")
							top_level_item="${selected_virtual_file%%/*}"
							
							# 1. Daftarkan ke virtual_manifest_file agar berstatus [ sudah aktif ]
							if [ -n "$top_level_item" ] && ! grep -qxF "$top_level_item" "$virtual_manifest_file" 2>/dev/null; then
								echo "$top_level_item" >> "$virtual_manifest_file"
							fi
							
							# 2. [PERBAIKAN] Daftarkan HANYA file baru spesifik ($selected_virtual_file),
							#    JANGAN pernah jalankan sparse-checkout add pada folder induk ($top_level_item)!
							sparse_info_file="${rp}/.git/info/sparse-checkout"
							if [ -f "$sparse_info_file" ] && ! grep -qxF "/${selected_virtual_file}" "$sparse_info_file" 2>/dev/null; then
								echo "/${selected_virtual_file}" >> "$sparse_info_file"
							fi
							
							# 3. Gabungkan daftar item dari HEAD dan folder/file baru di root
							#    agar langsung tampil di menu Sparse-Checkout sebelum di-commit
							# 3. Perbarui daftar targets menu sparse (gabungkan HEAD + item baru)
							mapfile -t targets < <(
								{
									git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null
									if [ -d "${rp}/${top_level_item}" ]; then
										printf "tree\t%s\n" "$top_level_item"
									elif [ -f "${rp}/${top_level_item}" ]; then
										printf "blob\t%s\n" "$top_level_item"
									fi
								} | awk -F'\t' '!seen[$2]++'
							)
							_o "File '${selected_virtual_file}' berhasil disimpan & aktif di menu (0-Byte Aman)!"
							sleep 0.8
						else
							# Jika keluar dari micro tanpa Ctrl+S (tidak disimpan):
							# Hapus file kosong tiruan dan folder kosong baru agar disk tetap bersih 0-byte
							rm -f "$full_new_file_path"
							rmdir -p "$new_parent_dir" 2>/dev/null
							_w "File tidak disimpan. Pembuatan '${selected_virtual_file}' dibatalkan."
							sleep 1.0
						fi
					fi # end if nama_file_murni kosong
				else
					_an "Pilihan tidak valid."
					sleep 1
				fi # end if folder_num_pilihan valid
				;; # Menutup opsi [nN] dengan benar
				
				

```

## Cara Mengembalikan Folder `/bash` yang Terlanjur Terunduh ke 0-Byte

Untuk menyusutkan kembali file-file di `/bash` yang sudah terlanjur terunduh agar `du -sh` kembali kecil tanpa menghapus file baru Anda:

1. Di menu utama Sparse-Checkout, pilih nomor folder `/bash` untuk menonaktifkannya (atau pilih menu `[d]` -> **opsi 1 Susutkan ke 0-Byte saja** pada file/subfolder yang tidak sedang diedit).
2. Jalankan menu `[g]` (**Rampungkan Cache `.git`**) agar objek blob sisa unduhan tadi dibersihkan dari `.git/objects`.

---

qa: 
Apakah Anda ingin saya memeriksa baris lain di skrip yang juga memanggil `sparse-checkout add` atau `sparse-checkout set` agar dipastikan 100% bebas dari pengunduhan otomatis folder induk?























<br>
