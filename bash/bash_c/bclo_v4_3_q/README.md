# 

qa: 
Apakah Anda juga ingin saya bantu merapikan kondisi yang sama pada **opsi `[qQ])`** (bagian pengecekan `status_konflik_terdeteksi` vs `status_divergen_terdeteksi`) agar alur Force Push setelah reset di `[v] -> [r]` berjalan mulus dalam satu kali pilih?

---

qc: 
bantu merapikan kondisi yang sama pada **opsi `[qQ])`** (bagian pengecekan `status_konflik_terdeteksi` vs `status_divergen_terdeteksi`) agar alur Force Push setelah reset di `[v] -> [r]` berjalan mulus dalam satu kali pilih

---

aa: 
Untuk membuat alur Force Push di opsi `[qQ])` berjalan mulus dan konsisten dalam satu kali pilih—baik setelah Anda memundurkan pointer branch murni (`behind > 0`, `ahead = 0`) maupun setelah Anda membuat commit baru pasca-reset (`behind > 0`, `ahead > 0`)—kita dapat menyatukan logika deteksi riwayat tidak selaras (tertinggal atau divergen) ke dalam satu alur **Sinkronisasi Non-Fast-Forward (`--force-with-lease`)**.

---

## Penyebab Alur Sebelumnya Terpecah Dua

1. **Variabel `status_divergen_terdeteksi` Tidak Pernah Bernilai `1`:** Pada skrip lama, blok `elif [ "${behind_commits:-0}" -gt 0 ] && [ "${ahead_check:-0}" -gt 0 ]` hanya mengisi `status_konflik_terdeteksi=1` tanpa menyalakan `status_divergen_terdeteksi=1`, sehingga Kasus B tidak pernah tereksekusi.
2. **Duplikasi Menu Force Push:** Kasus A dan Kasus B menampilkan menu yang berbeda untuk tujuan yang sama (inspeksi file berbeda atau menjalankan `--force-with-lease`).

---

### Kode Perbaikan Rapi pada Bagian Radar & Sinkronisasi di `[qQ])`

Ganti mulai dari komentar `# 5. RADAR PRE-EMPTION & EVALUASI SINKRONISASI PUSH` hingga akhir blok `if ... elif ... else` sebelum `_on "Selesai dengan sukses! Keluar dari skrip."` (sekitar baris 575–725 pada `main.sh`) dengan kode berikut:

```bash
        # 5. RADAR PRE-EMPTION & EVALUASI SINKRONISASI PUSH (TERPADU)
        mapfile -t semua_remote < <(git -C "$rp" remote 2>/dev/null)
        status_non_ff=0
        total_ahead=0
        total_behind=0
        _ic "Menjalankan radar Pre-Emption pada ${#semua_remote[@]} remote server..."

        for rm_name in "${semua_remote[@]}"; do
          behind_commits=$(git -C "$rp" rev-list --count "refs/heads/${current_branch}..refs/remotes/${rm_name}/${current_branch}" 2>/dev/null)
          ahead_check=$(git -C "$rp" rev-list --count "refs/remotes/${rm_name}/${current_branch}..refs/heads/${current_branch}" 2>/dev/null)

          behind_commits=${behind_commits:-0}
          ahead_check=${ahead_check:-0}

          if [ "${behind_commits:-0}" -gt 0 ] && [ "${ahead_check:-0}" -gt 0 ]; then
            _w "RIWAYAT DIVERGEN pada [${rm_name}]: Lokal maju ${ahead_check} commit, Remote tertinggal/berbeda ${behind_commits} commit."
            status_non_ff=1
            total_ahead=$ahead_check
            total_behind=$behind_commits
          elif [ "$behind_commits" -gt 0 ]; then
            _w "RIWAYAT MUNDUR / TERTINGGAL pada [${rm_name}]: Remote lebih maju ${behind_commits} commit dari Lokal."
            status_non_ff=1
            total_behind=$behind_commits
          elif [ "$ahead_check" -gt 0 ]; then
            total_ahead=$ahead_check
          fi
        done

        # KASUS 1: RIWAYAT NON-FAST-FORWARD (HASIL RESET [v]->[r] ATAU DIVERGEN)
        if [ "$status_non_ff" -eq 1 ]; then
          _line "-" 50 "$FG_YELLOW"
          if [ "$total_ahead" -gt 0 ]; then
            echo -e "Status: Lokal ${FG_GREEN}+${total_ahead}${NC} & Remote ${RED}-${total_behind}${NC} (Divergen pasca-reset)."
          else
            echo -e "Status: Lokal mundur ${RED}${total_behind} commit${NC} dari Remote (Pasca-reset [v]->[r])."
          fi

          _menu_opt "1" "$FG_YELLOW" "Force Push Aman (--force-with-lease)" "(Selaraskan Remote ke Lokal)"
          _menu_opt "2" "$FG_CYAN"   "Intip Daftar File yang Berbeda" "(Local vs Remote)"
          _menu_opt "3" "$FG_REDUP"  "Batalkan & Kembali ke Menu"
          _line "-" 50 "$FG_YELLOW"
          _p "Pilih tindakan Anda (1/2/3)"
          read -r aksi_non_ff

          if [ "$aksi_non_ff" == "1" ]; then
            log_critical "PERINGATAN: Riwayat remote [${current_branch}] akan ditulis ulang mengikuti posisi Lokal!"
            _p "Ketik 'FORCE' (huruf besar) untuk konfirmasi push --force-with-lease"
            read -r konf_force

            if [ "$konf_force" == "FORCE" ]; then
              for rm_target in "${semua_remote[@]}"; do
                _ic "Menjalankan git push --force-with-lease ${rm_target} ${current_branch}..."
                if git -C "$rp" push --force-with-lease -q "${rm_target}" "${current_branch}" 2>/dev/null; then
                  _o "Force-Push Aman ke [${rm_target}] SUKSES! Remote kini selaras dengan Lokal."
                else
                  _e "Gagal melakukan force-push ke [${rm_target}]! Periksa lease/jaringan/SSH Anda."
                fi
              done
              sleep 1.2
            else
              _an "Konfirmasi dibatalkan. Force-push tidak dijalankan."
              sleep 1
              continue
            fi

          elif [ "$aksi_non_ff" == "2" ]; then
            _cc "=== DAFTAR PERBEDAAN BERKAS (LOCAL VS REMOTE) ==="
            for rm_name in "${semua_remote[@]}"; do
              _ic "Remote [${rm_name}] (Branch: ${current_branch}):"
              git -C "$rp" diff-tree -r --no-commit-id --name-status "refs/heads/${current_branch}" "refs/remotes/${rm_name}/${current_branch}" 2>/dev/null | while read -r st_f f_name; do
                case "$st_f" in
                  A) echo -e "  ${FG_GREEN}[Ada di Remote / Dihapus Lokal]${NC} -> $f_name" ;;
                  M) echo -e "  ${FG_YELLOW}[Berbeda Isi]${NC}                  -> $f_name" ;;
                  D) echo -e "  ${RED}[Baru di Lokal / Belum di Remote]${NC} -> $f_name" ;;
                  *) echo -e "  [$st_f] -> $f_name" ;;
                esac
              done
            done
            _line "=" 50 "$FG_CYAN"
            _p "Tekan [Enter] untuk kembali ke menu"
            read -r _
            continue

          else
            _r "Proses dibatalkan. Kembali ke menu..."
            sleep 0.8
            continue
          fi

        # KASUS 2: FAST-FORWARD NORMAL (AHEAD > 0, BEHIND = 0)
        elif [ "$total_ahead" -gt 0 ]; then
          _r "Status: Local Anda lebih maju ${total_ahead} commit dari Remote."
          _p "Apakah Anda yakin ingin melakukan MULTI-PUSH ke semua remote sekarang? (y/n)"
          read -r konfirmasi_push

          if [[ "$konfirmasi_push" =~ ^[yY]$ ]]; then
            for rm_target in "${semua_remote[@]}"; do
              _ic "Melakukan git push ${rm_target} ${current_branch}..."
              if git -C "$rp" push -q "${rm_target}" "${current_branch}" 2>/dev/null; then
                _o "Push ke [${rm_target}] SUKSES!"
              else
                _a "Gagal melakukan push ke [${rm_target}]! Periksa koneksi atau kredensial SSH Anda."
              fi
            done
            sleep 1
          else
            _r "Push massal dibatalkan. Perubahan Anda tetap aman tersimpan di lokal."
            sleep 1
            continue
          fi

        # KASUS 3: SUDAH SINKRON 100% (AHEAD = 0, BEHIND = 0)
        else
          _o "Status: Sinkron! Seluruh Remote server sama dengan Log Local Anda."
          sleep 0.8
          continue 1
        fi

```

- sebelum diubah
```bash
        # 5. RADAR PRE-EMPTION & EVALUASI SINKRONISASI PUSH (DENGAN DETEKSI DIVERGEN)
        mapfile -t semua_remote < <(git -C "$rp" remote 2>/dev/null)
        status_konflik_terdeteksi=0
        status_divergen_terdeteksi=0
        _ic "Menjalankan radar Pre-Emption pada ${#semua_remote[@]} remote server..."

        for rm_name in "${semua_remote[@]}"; do
          behind_commits=$(git -C "$rp" rev-list --count "refs/heads/${current_branch}..refs/remotes/${rm_name}/${current_branch}" 2>/dev/null)
          ahead_check=$(git -C "$rp" rev-list --count "refs/remotes/${rm_name}/${current_branch}..refs/heads/${current_branch}" 2>/dev/null)

          if [ "${behind_commits:-0}" -gt 0 ] && [ "${ahead_check:-0}" -gt 0 ]; then
            # Kondisi Divergen (Terjadi pasca Reset Pointer [v]->[r] & Injeksi ulang)
            # Kondisi Divergen: Lokal di-reset mundur lalu ditambah commit baru
            _w "RIWAYAT DIVERGEN pada [${rm_name}]: Lokal maju ${ahead_check} commit, Remote tertinggal/berbeda ${behind_commits} commit."
            status_konflik_terdeteksi=1
            status_divergen_terdeteksi=1
          elif [ "${behind_commits:-0}" -gt 0 ]; then
            # Kondisi Tertinggal Murni (Remote punya commit baru yang belum ada di lokal)
            # Kondisi Tertinggal Murni: Bisa karena remote lebih baru ATAU lokal baru di-reset mundur tanpa commit baru
            _e "KONFLIK TERDETEKSI: Remote [${rm_name}] lebih maju ${behind_commits} commit!"
            _e "PERBEDAAN RIWAYAT: Remote [${rm_name}] memiliki ${behind_commits} commit yang tidak ada di Lokal!"
            status_konflik_terdeteksi=1
          fi
        done

        # KASUS A: REMOTE LEBIH MAJU MURNI (BLOKIR PUSH NORMAL, TAWARKAN INSPEKSI)
        # KASUS A: REMOTE MEMILIKI COMMIT LEBIH BANYAK (BEHIND > 0, AHEAD = 0)
        if [ "$status_konflik_terdeteksi" -eq 1 ] && [ "$status_divergen_terdeteksi" -eq 0 ]; then
          log_critical "Riwayat Lokal tertinggal/lebih mundur dari Remote!"
          _menu_opt "1" "$FG_CYAN"   "Intip Daftar File yang Berbeda di Remote"
          _menu_opt "2" "$FG_YELLOW" "Force Push Mundur (--force-with-lease)" "(Jika sengaja reset via [v]->[r])"
          _menu_opt "3" "$FG_REDUP"  "Batalkan & Kembali ke Menu"
          _line "-" 50 "$FG_REDUP"
          _p "Pilih tindakan Anda (1/2/3)"
          read -r aksi_behind
          
          if [ "$aksi_behind" == "1" ]; then
            _cc "=== DAFTAR PERUBAHAN BERKAS DI SERVER REMOTE ==="
            for rm_name in "${semua_remote[@]}"; do
              behind_check=$(git -C "$rp" rev-list --count "refs/heads/${current_branch}..refs/remotes/${rm_name}/${current_branch}" 2>/dev/null)
              if [ "${behind_check:-0}" -gt 0 ]; then
                _ic "Berkas berbeda pada Remote [${rm_name}] (Branch: ${current_branch}):"
                git -C "$rp" diff-tree -r --no-commit-id --name-status "refs/heads/${current_branch}" "refs/remotes/${rm_name}/${current_branch}" | while read -r status file; do
                  case "$status" in
                    A) echo -e "  ${FG_GREEN}[Ditambahkan di Server]${NC} -> $file" ;;
                    M) echo -e "  ${FG_YELLOW}[Dimodifikasi di Server]${NC} -> $file" ;;
                    D) echo -e "  ${RED}[Dihapus di Server]${NC} -> $file" ;;
                    *) echo -e "  [Perubahan: $status] -> $file" ;;
                  esac
                done
              fi
            done
            _line "=" 50 "$FG_CYAN"
            _p "Tekan [Enter] untuk kembali ke menu utama"
            read -r _
          elif [ "$aksi_behind" == "2" ]; then
            log_critical "PERINGATAN: Commit teratas di Remote [${current_branch}] akan dihapus mengikuti Lokal!"
            _p "Ketik 'FORCE' (huruf besar) untuk konfirmasi push --force-with-lease"
            read -r konf_force_behind
            if [ "$konf_force_behind" == "FORCE" ]; then
              for rm_target in "${semua_remote[@]}"; do
                _ic "Menjalankan git push --force-with-lease ${rm_target} ${current_branch}..."
                if git -C "$rp" push --force-with-lease -q "${rm_target}" "${current_branch}" 2>/dev/null; then
                  _o "Force-Push Aman ke [${rm_target}] SUKSES!"
                else
                  _e "Gagal melakukan force-push ke [${rm_target}]! Periksa lease/jaringan/SSH Anda."
                fi
              done
            else
              _an "Konfirmasi dibatalkan. Force-push tidak dijalankan."
            fi
          else
            _r "Proses dibatalkan. Kembali ke menu..."
          fi
          sleep 1

        # KASUS B: RIWAYAT DIVERGEN (AHEAD > 0 DAN BEHIND > 0)
        elif [ "$status_divergen_terdeteksi" -eq 1 ]; then
          _line "-" 50 "$FG_YELLOW"
          _w "Terdeteksi perubahan riwayat commit (hasil Reset Pointer [v]->[r] & injeksi ulang)."
          _menu_opt "1" "$FG_YELLOW" "Force Push Aman (--force-with-lease)" "(Timpa riwayat remote dengan lokal)"
          _menu_opt "2" "$FG_CYAN"   "Intip Perbedaan File (Local vs Remote)"
          _menu_opt "3" "$FG_REDUP"  "Batal & Simpan Lokal Saja"
          _line "-" 50 "$FG_YELLOW"
          _p "Pilih tindakan sinkronisasi (1/2/3)"
          read -r aksi_divergen

          if [ "$aksi_divergen" == "1" ]; then
            log_critical "PERINGATAN: Riwayat remote [${current_branch}] akan ditulis ulang sesuai lokal!"
            _p "Ketik 'FORCE' (huruf besar) untuk konfirmasi push --force-with-lease"
            read -r konf_force

            if [ "$konf_force" == "FORCE" ]; then
              for rm_target in "${semua_remote[@]}"; do
                _ic "Menjalankan git push --force-with-lease ${rm_target} ${current_branch}..."
                if git -C "$rp" push --force-with-lease -q "${rm_target}" "${current_branch}" 2>/dev/null; then
                  _o "Force-Push Aman ke [${rm_target}] SUKSES!"
                else
                  _e "Gagal melakukan force-push ke [${rm_target}]! Periksa lease/jaringan/SSH Anda."
                fi
              done
            else
              _an "Konfirmasi dibatalkan. Force-push tidak dijalankan."
            fi
          elif [ "$aksi_divergen" == "2" ]; then
            _cc "=== PERBANDINGAN FILE LOCAL VS REMOTE ==="
            for rm_name in "${semua_remote[@]}"; do
              _ic "Remote [${rm_name}]:"
              git -C "$rp" diff --stat --color=always "refs/remotes/${rm_name}/${current_branch}" "refs/heads/${current_branch}"
            done
            _line "=" 50 "$FG_CYAN"
            _p "Tekan [Enter] untuk kembali"
            read -r _
          else
            _r "Force-push dibatalkan. Perubahan tetap tersimpan di lokal."
          fi

        # KASUS C: FAST-FORWARD NORMAL (AHEAD > 0, BEHIND = 0)
        else
          # Hitung kemajuan riwayat komit lokal sejati terhadap remote origin
        # ahead_commits=$(git -C "$rp" rev-list --count "refs/remotes/origin/${current_branch}..refs/heads/${current_branch}" 2>/dev/null)

          # HITUNG SELISIH JARAK ANTARA REFS HEADS LOKAL AKTIF DENGAN POINTER BINARI SERVER REMOTE
          ahead_commits=$(git -C "$rp" rev-list --count "refs/remotes/origin/${current_branch}..refs/heads/${current_branch}" 2>/dev/null)

          if [ "${ahead_commits:-0}" -gt 0 ]; then
            _r "Status: Local Anda lebih maju ${ahead_commits} commit dari Remote."
            _p "Apakah Anda yakin ingin melakukan MULTI-PUSH ke semua remote sekarang? (y/n)"
            read -r konfirmasi_push

            if [[ "$konfirmasi_push" =~ ^[yY]$ ]]; then
              for rm_target in "${semua_remote[@]}"; do
                _ic "Melakukan git push ${rm_target} ${current_branch}..."
                if git -C "$rp" push -q "${rm_target}" "${current_branch}" 2>/dev/null; then
                  _o "Push ke [${rm_target}] SUKSES!"
                else
                  _a "Gagal melakukan push ke [${rm_target}]! Periksa koneksi atau kredensial SSH Anda."
                fi
              done
            else
              _r "Push massal dibatalkan. Perubahan Anda tetap aman tersimpan di lokal."
            fi
          else
            _o "Status: Sinkron! Seluruh Remote server sama dengan Log Local Anda."
            continue 1
          fi
        fi

        _on "Selesai dengan sukses! Keluar dari skrip."
        continue 1
        ;;

```

---

## Ringkasan Keunggulan Alur Baru Ini

* **Satu Menu Terpadu:** Baik Anda baru saja memundurkan commit di `[v] -> [r]` lalu langsung menekan `[q]`, maupun membuat commit baru setelah reset, keduanya otomatis masuk ke **Kasus 1** dengan opsi nomor `1` **(Force Push Aman)** di urutan teratas.
* **Kembali ke Menu Saat Batal (`continue`):** Jika Anda memilih opsi `2` (Intip File) atau `3` (Batal), skrip langsung mengembalikan Anda ke menu sparse-checkout tanpa keluar dari repositori secara paksa.
* **Status Otomatis Bersih:** Segera setelah `git push --force-with-lease` sukses, referensi `refs/remotes/origin/$current_branch` ikut terbarui secara otomatis oleh Git, sehingga status di menu utama langsung kembali menjadi `(Sinkron)`.











<br>
