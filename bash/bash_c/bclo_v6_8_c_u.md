# 

qa: 
Apakah Anda ingin saya tambahkan opsi khusus "Revert / Batalkan Perubahan File Lokal (Restore ke HEAD)" di dalam menu [c] atau menu baru agar ke depannya bisa langsung undo editan per file tanpa harus keluar atau menyusutkannya ke 0-Byte?

---

qc: 
tambahkan opsi khusus **"Revert / Batalkan Perubahan File Lokal (Restore ke HEAD)"** di dalam menu `[c]`

---

aa: 
Berikut pembaruan pada blok `[cC]` (**Commit File Lokal Satuan**) untuk menambahkan opsi `[r] Revert / Batalkan Perubahan File (Restore ke HEAD)` yang aman bagi mode 0-Byte.

Opsi ini menangani ketiga kondisi file secara otomatis:

* **File Diubah (`[Ubah/M]`):** Mengembalikan isi file langsung dari `HEAD` menggunakan `git show HEAD:<file> > <file>` tanpa mengganggu status *skip-worktree* file lain.
* **File Dihapus Staged (`[Hapus/D]`):** Mengembalikan file dari `HEAD` ke disk dan mendaftarkannya ulang ke indeks (`--no-skip-worktree`).
* **File Baru Belum Di-commit (`[Baru/A]`):** Menghapus file fisik baru tersebut, membersihkan folder kosongnya, dan menghapus jejaknya dari *sparse-checkout*.

### Kode Perbaikan pada Blok `[cC])`

Ganti bagian navigasi dan logika input di dalam `while true; do` milik `[cC])` (mulai dari baris `_line "-" 50 "$FG_CYAN"` hingga sebelum `if [[ "$c_pilihan" =~ ^[0-9]+$ ]]`) dengan kode berikut:

```bash
          _line "-" 50 "$FG_CYAN"
          echo -e " [d] ${FG_CYAN}Lihat Diff Baris Perubahan File${NC}"
          echo -e " [r] ${RED}Revert / Batalkan Perubahan File (Restore ke HEAD)${NC}"
          echo -e " [q] ${FG_GREEN}Selesai & Langsung Sinkron Push ke Remote${NC}"
          echo -e " [b] ${FG_YELLOW}Kembali ke Menu Sparse-Checkout${NC}"
          _line "=" 50 "$FG_CYAN"
          _p "Pilih nomor file untuk di-commit satuan, atau opsi [d/r/q/b]"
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
          
          # =================================================================
          # OPSI [r]: REVERT / BATALKAN PERUBAHAN FILE LOKAL (0-BYTE AMAN)
          # =================================================================
          if [[ "$c_pilihan" =~ ^[rR]$ ]]; then
            _p "Masukkan nomor file yang ingin dibatalkan perubahannya (1-${#local_change_items[@]})"
            read -r cr_num
            
            if [[ "$cr_num" =~ ^[0-9]+$ ]] && [ "$cr_num" -ge 1 ] && [ "$cr_num" -le "${#local_change_items[@]}" ]; then
              r_idx=$((cr_num - 1))
              r_st="${local_change_items[$r_idx]%%|*}"
              r_file="${local_change_items[$r_idx]#*|}"
              
              if [ -n "${c_done_log[$r_file]}" ]; then
                _w "File '${r_file}' sudah di-commit (${c_done_log[$r_file]}). Gunakan menu [v]->[r] untuk reset commit."
                sleep 1.5
                continue
              fi
              
              _line "-" 50 "$FG_YELLOW"
              if [[ "$r_st" == "??" ]]; then
                echo -e "File baru '${FG_YELLOW}${r_file}${NC}' akan ${RED}DIHAPUS PERMANEN${NC} dari lokal."
              else
                echo -e "Perubahan pada '${FG_YELLOW}${r_file}${NC}' akan ${RED}DIBATALKAN${NC} (kembali ke isi HEAD)."
              fi
              _pd "Yakin ingin membatalkan perubahan file ini?"
              read -r konf_rev
              
              if [[ "$konf_rev" =~ ^[yY]$ ]]; then
                if [[ "$r_st" == "??" ]]; then
                  # File baru (untracked): hapus fisik & bersihkan sparse path
                  rm -f "${rp}/${r_file}"
                  _unregister_sparse_path "$rp" "$r_file"
                  _refresh_targets "$rp"
                  c_done_log["$r_file"]="DIBATALKAN (Dihapus)"
                  _o "File baru '${r_file}' berhasil dihapus."
                elif [[ "$r_st" =~ D ]]; then
                  # File terhapus (git rm): kembalikan dari HEAD ke disk & indeks
                  mkdir -p "$(dirname "${rp}/${r_file}")"
                  git -C "$rp" show "HEAD:${r_file}" > "${rp}/${r_file}" 2>/dev/null
                  obj_info=$(git -C "$rp" ls-tree HEAD -- "$r_file" 2>/dev/null)
                  obj_m=$(echo "$obj_info" | awk '{print $1}')
                  obj_h=$(echo "$obj_info" | awk '{print $3}')
                  git -C "$rp" update-index --add --no-skip-worktree --cacheinfo "${obj_m},${obj_h},${r_file}" 2>/dev/null
                  _register_sparse_path "$rp" "$r_file"
                  c_done_log["$r_file"]="DIPULIHKAN (HEAD)"
                  _o "File '${r_file}' berhasil dipulihkan dari HEAD."
                else
                  # File dimodifikasi (M): timpa kembali dari HEAD tanpa ganggu indeks 0-Byte
                  git -C "$rp" show "HEAD:${r_file}" > "${rp}/${r_file}" 2>/dev/null
                  git -C "$rp" update-index --no-skip-worktree -- "$r_file" 2>/dev/null
                  git -C "$rp" update-index --refresh &>/dev/null
                  c_done_log["$r_file"]="DIREVERT (HEAD)"
                  _o "Perubahan pada '${r_file}' berhasil dibatalkan (kembali ke HEAD)."
                fi
                sleep 1.2
              else
                _c "Revert dibatalkan."
                sleep 0.8
              fi
            else
              _an "Nomor file tidak valid."
              sleep 1
            fi
            continue
          fi

```

- sebelum diubah
```bash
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

```

- sesudah diubah
```bash
          _line "-" 50 "$FG_CYAN"
          echo -e " [d] ${FG_CYAN}Lihat Diff Baris Perubahan File${NC}"
          echo -e " [r] ${RED}Revert / Batalkan Perubahan File (Restore ke HEAD)${NC}"
          echo -e " [q] ${FG_GREEN}Selesai & Langsung Sinkron Push ke Remote${NC}"
          echo -e " [b] ${FG_YELLOW}Kembali ke Menu Sparse-Checkout${NC}"
          _line "=" 50 "$FG_CYAN"
          _p "Pilih nomor file untuk di-commit satuan, atau opsi [d/r/q/b]"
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
          
          # =================================================================
          # OPSI [r]: REVERT / BATALKAN PERUBAHAN FILE LOKAL (0-BYTE AMAN)
          # =================================================================
          if [[ "$c_pilihan" =~ ^[rR]$ ]]; then
            _p "Masukkan nomor file yang ingin dibatalkan perubahannya (1-${#local_change_items[@]})"
            read -r cr_num
            
            if [[ "$cr_num" =~ ^[0-9]+$ ]] && [ "$cr_num" -ge 1 ] && [ "$cr_num" -le "${#local_change_items[@]}" ]; then
              r_idx=$((cr_num - 1))
              r_st="${local_change_items[$r_idx]%%|*}"
              r_file="${local_change_items[$r_idx]#*|}"
              
              if [ -n "${c_done_log[$r_file]}" ]; then
                _w "File '${r_file}' sudah di-commit (${c_done_log[$r_file]}). Gunakan menu [v]->[r] untuk reset commit."
                sleep 1.5
                continue
              fi
              
              _line "-" 50 "$FG_YELLOW"
              if [[ "$r_st" == "??" ]]; then
                echo -e "File baru '${FG_YELLOW}${r_file}${NC}' akan ${RED}DIHAPUS PERMANEN${NC} dari lokal."
              else
                echo -e "Perubahan pada '${FG_YELLOW}${r_file}${NC}' akan ${RED}DIBATALKAN${NC} (kembali ke isi HEAD)."
              fi
              _pd "Yakin ingin membatalkan perubahan file ini?"
              read -r konf_rev
              
              if [[ "$konf_rev" =~ ^[yY]$ ]]; then
                if [[ "$r_st" == "??" ]]; then
                  # File baru (untracked): hapus fisik & bersihkan sparse path
                  rm -f "${rp}/${r_file}"
                  _unregister_sparse_path "$rp" "$r_file"
                  _refresh_targets "$rp"
                  c_done_log["$r_file"]="DIBATALKAN (Dihapus)"
                  _o "File baru '${r_file}' berhasil dihapus."
                elif [[ "$r_st" =~ D ]]; then
                  # File terhapus (git rm): kembalikan dari HEAD ke disk & indeks
                  mkdir -p "$(dirname "${rp}/${r_file}")"
                  git -C "$rp" show "HEAD:${r_file}" > "${rp}/${r_file}" 2>/dev/null
                  obj_info=$(git -C "$rp" ls-tree HEAD -- "$r_file" 2>/dev/null)
                  obj_m=$(echo "$obj_info" | awk '{print $1}')
                  obj_h=$(echo "$obj_info" | awk '{print $3}')
                  git -C "$rp" update-index --add --no-skip-worktree --cacheinfo "${obj_m},${obj_h},${r_file}" 2>/dev/null
                  _register_sparse_path "$rp" "$r_file"
                  c_done_log["$r_file"]="DIPULIHKAN (HEAD)"
                  _o "File '${r_file}' berhasil dipulihkan dari HEAD."
                else
                  # File dimodifikasi (M): timpa kembali dari HEAD tanpa ganggu indeks 0-Byte
                  git -C "$rp" show "HEAD:${r_file}" > "${rp}/${r_file}" 2>/dev/null
                  git -C "$rp" update-index --no-skip-worktree -- "$r_file" 2>/dev/null
                  git -C "$rp" update-index --refresh &>/dev/null
                  c_done_log["$r_file"]="DIREVERT (HEAD)"
                  _o "Perubahan pada '${r_file}' berhasil dibatalkan (kembali ke HEAD)."
                fi
                sleep 1.2
              else
                _c "Revert dibatalkan."
                sleep 0.8
              fi
            else
              _an "Nomor file tidak valid."
              sleep 1
            fi
            continue
          fi
          
          if [[ "$c_pilihan" =~ ^[0-9]+$ ]] && [ "$c_pilihan" -ge 1 ] && [ "$c_pilihan" -le "${#local_change_items[@]}" ]; then

```

### Cara Penggunaan

1. Masuk ke menu `[c]` dari layar utama *sparse-checkout*.
2. Tekan `r`, lalu masukkan nomor urut milik `README.md`.
3. Konfirmasi dengan `y`, dan isi `README.md` langsung kembali bersih sesuai *commit* terakhir (`HEAD`) dengan status baris `✓ [1] README.md ... [ SELESAI: DIREVERT (HEAD) ]`.

---

qa: 
Apakah Anda juga ingin menambahkan penanda `/nama_file [root]` pada daftar file di dalam menu `[c]` ini agar tampilannya ikut seragam dengan menu `[a]`, `[e]`, dan `[d]`?


























<br>
