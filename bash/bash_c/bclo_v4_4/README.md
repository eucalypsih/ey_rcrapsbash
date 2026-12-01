# 

qs: 
apakah bisa dimenu spase checkout (Ada perubahan) diganti sama seperti di opsi [rR] [2] bash/bash_c/bclo_v3_9/README.md [Baru/A] (+7116 -0) untuk memperjelas perubahan ataukah ada yang lebih baik

---

aa: 
Bisa sekali, dan tampilan gabungan **indikator jumlah file berubah + statistik baris (`+X -Y`) + preview file teratas** jauh lebih informatif daripada sekadar tulisan `(Ada Perubahan Lokal)` — tanpa membuat menu utama menjadi penuh sesak jika ada puluhan file yang diubah sekaligus.

## Perbandingan Tampilan di Menu Utama

| Opsi | Contoh Tampilan di Menu Sparse-Checkout | Kelebihan & Kekurangan |
| :--- | :--- | :--- |
| **Opsi 1: Ringkasan Cerdas (Rekomendasi)** | `[2] /bash [ sudah aktif ] (2 File: +45 -12)`<br>`└─ main.sh [Ubah/M] (+45 -12)` | Cepat dibaca, langsung tahu jumlah file & baris yang berubah, dan tetap rapi jika file banyak. |
| **Opsi 2: Daftar File Langsung** | `[2] /bash [ sudah aktif ]`<br>`└─ bash/bash_c/bclo_v3_9/README.md [Baru/A] (+7116 -0)` | Sangat detail seperti menu `[i]`, tetapi bisa memanjangkan menu utama jika ada >10 file berubah. |

---

## Kode Penerapan di Menu Sparse-Checkout (`main.sh`)

Ganti blok pengecekan `status_commit` dan blok cetak `case "$tipe_item"` di loop `for i in "${!targets[@]}"; do` (sekitar baris 474–518 pada `main.sh`) dengan kode berikut:

```bash
      # 2. VALIDASI STATUS COMMIT & STATISTIK PERUBAHAN REAL-TIME (+X -Y)
      status_commit=""
      detail_perubahan_lines=()
      target_jalur_fisik="${rp}/${item}"

      if [ "$is_aktif" -eq 1 ]; then
        perubahan_lokal=""
        if [ -e "$target_jalur_fisik" ]; then
          # Membaca manifes biner Git status secara kilat untuk file/folder spesifik ini
          # --porcelain menghasilkan output kosong jika file/folder 100% sinkron dan bersih
          perubahan_lokal=$(git -C "$rp" status --porcelain=v1 --untracked-files=all "$item" 2>/dev/null | grep -v '^ D')
        fi

        if [ -n "$perubahan_lokal" ]; then
          # Hitung jumlah file & total baris (+add -del) khusus untuk item/folder ini
          jml_ubah=0
          tot_add=0
          tot_del=0

          while IFS= read -r p_line; do
            [ -z "$p_line" ] && continue
            ((jml_ubah++))
            st_xy="${p_line:0:2}"
            f_rel="${p_line:3}"
            # Bersihkan tanda kutip jika nama file mengandung spasi
            f_rel="${f_rel%\"}"
            f_rel="${f_rel#\"}"

            if [[ "$st_xy" == "??" ]]; then
              tag_st="${FG_GREEN}[Baru/A]${NC}"
              add_c=$(wc -l < "${rp}/${f_rel}" 2>/dev/null | tr -d '[:space:]')
              add_c=${add_c:-0}
              del_c=0
            elif [[ "$st_xy" =~ D ]]; then
              tag_st="${RED}[Hapus/D]${NC}"
              add_c=0
              del_c=$(git -C "$rp" show "HEAD:${f_rel}" 2>/dev/null | wc -l | tr -d '[:space:]')
              del_c=${del_c:-0}
            else
              tag_st="${FG_YELLOW}[Ubah/M]${NC}"
              num_stat=$(git -C "$rp" diff --numstat HEAD -- "$f_rel" 2>/dev/null | head -n 1)
              add_c=$(echo "$num_stat" | awk '{print $1}')
              del_c=$(echo "$num_stat" | awk '{print $2}')
              [[ ! "$add_c" =~ ^[0-9]+$ ]] && add_c=0
              [[ ! "$del_c" =~ ^[0-9]+$ ]] && del_c=0
            fi

            tot_add=$((tot_add + add_c))
            tot_del=$((tot_del + del_c))

            # Simpan rincian maksimal 3 file pertama agar menu tidak meluber
            if [ "${#detail_perubahan_lines[@]}" -lt 3 ]; then
              detail_perubahan_lines+=("      ${FG_REDUP}└─ ${LIGHT_GRAY}${f_rel} ${tag_st} ${FG_CYAN}(+${add_c} -${del_c})${NC}")
            fi
          done <<< "$perubahan_lokal"

          if [ "$jml_ubah" -gt 3 ]; then
            sisa_f=$((jml_ubah - 3))
            detail_perubahan_lines+=("      ${FG_REDUP}└─ ... dan ${sisa_f} file lainnya${NC}")
          fi

          status_commit="${FG_YELLOW} (${jml_ubah} File: ${FG_GREEN}+${tot_add} ${RED}-${tot_del}${FG_YELLOW})"
        else
          # Cek selisih maju (lokal ahead) maupun mundur (hasil reset [v]->[r]) terhadap origin
          ahead_check=$(git -C "$rp" rev-list --count "origin/${current_branch}..HEAD" -- "$item" 2>/dev/null)
          behind_check=$(git -C "$rp" rev-list --count "HEAD..origin/${current_branch}" -- "$item" 2>/dev/null)

          if [ "${ahead_check:-0}" -gt 0 ] || [ "${behind_check:-0}" -gt 0 ]; then
            status_commit="${BLUE} (Butuh Sinkronisasi)"
          else
            status_commit="${FG_REDUP} (Sinkron)"
          fi
        fi
      fi

      # 3. CETAK MENU INTERAKTIF BERDASARKAN SPESIFIKASI TIPE OBJEK GIT
      case "$tipe_item" in
        "tree")
          printf "%b [%d] /%-12s%b%b%b\n" "$FG_REDUP" $((i+1)) "$item" "$status_aktif" "$status_commit" "$NC"
          ;;
        "blob")
          printf "%b [%d]  %-12s%b%b%b\n" "$FG_REDUP" $((i+1)) "$item" "$status_aktif" "$status_commit" "$NC"
          ;;
        "commit")
          printf "%b [%d] @%-12s%b%b ${MAGENTA}[Submodule]${NC}\n" "$FG_REDUP" $((i+1)) "$item" "$status_aktif" "$status_commit" "$NC"
          ;;
        *)
          printf "%b [%d] ?%-12s%b%b (%s)%b\n" "$FG_REDUP" $((i+1)) "$item" "$status_aktif" "$status_commit" "$tipe_item" "$NC"
          ;;
      esac

      # Cetak rincian file yang berubah tepat di bawah baris folder/item terkait
      for sub_line in "${detail_perubahan_lines[@]}"; do
        echo -e "$sub_line"
      done

```

- sebelum perubahan
```bash
      # 2. VALIDASI STATUS COMMIT REAL-TIME (HANYA JIKA ITEM AKTIF DI DISK)
      status_commit=""
      target_jalur_fisik="${rp}/${item}"

      if [ "$is_aktif" -eq 1 ]; then
        perubahan_lokal=""
        if [ -e "$target_jalur_fisik" ]; then
          # Membaca manifes biner Git status secara kilat untuk file/folder spesifik ini
          # --porcelain menghasilkan output kosong jika file/folder 100% sinkron dan bersih
          perubahan_lokal=$(git -C "$rp" status --porcelain=v1 --untracked-files=all "$item" 2>/dev/null | grep -v '^ D')
        fi
        
        
        if [ -n "$perubahan_lokal" ]; then
          # Jika ada modifikasi yang belum di-commit di lokal
          status_commit="${FG_YELLOW} (Ada Perubahan Lokal)"
        else
          # Cek selisih maju (lokal ahead) maupun mundur (hasil reset [v]->[r]) terhadap origin
          ahead_check=$(git -C "$rp" rev-list --count "origin/${current_branch}..HEAD" -- "$item" 2>/dev/null)
          behind_check=$(git -C "$rp" rev-list --count "HEAD..origin/${current_branch}" -- "$item" 2>/dev/null)

          if [ "${ahead_check:-0}" -gt 0 ] || [ "${behind_check:-0}" -gt 0 ]; then
            status_commit="${BLUE} (Butuh Sinkronisasi)"
          else
            status_commit="${FG_REDUP} (Sinkron)"
          fi
        fi
      fi

      # 3. CETAK MENU INTERAKTIF BERDASARKAN SPESIFIKASI TIPE OBJEK GIT
      case "$tipe_item" in
        "tree")
          # Jika folder, cetak dengan tanda kurung / di depannya
          # Format untuk Folder (Garis miring di depan)
          printf "%b [%d] /%-12s%b%b%b\n" "$FG_REDUP" $((i+1)) "$item" "$status_aktif" "$status_commit" "$NC"
          ;;
        "blob")
          # Jika file di root (blob), cetak nama filenya saja secara bersih
          # Format untuk Berkas Reguler (Bersih tanpa tanda tambahan)
          printf "%b [%d]  %-12s%b%b%b\n" "$FG_REDUP" $((i+1)) "$item" "$status_aktif" "$status_commit" "$NC"
          ;;
        "commit")
          # Format khusus untuk Git Submodule / Nested Commit Object
          printf "%b [%d] @%-12s%b%b ${MAGENTA}[Submodule]${NC}\n" "$FG_REDUP" $((i+1)) "$item" "$status_aktif" "$status_commit"
          ;;
        *)
          # Cadangan untuk tipe data asing lainnya
          printf "%b [%d] ?%-12s%b%b (%s)%b\n" "$FG_REDUP" $((i+1)) "$item" "$status_aktif" "$status_commit" "$tipe_item" "$NC"
          ;;
      esac
    done # end for targets

    _line "-" 50 "$FG_CYAN"
    _menu_opt "a" "$FG_CYAN"  "Aktifkan File Massal" "(Unduh ke Lokal Ready)"

```

## Hasil Visual di Layar Anda Nanti

Saat ada file baru atau file yang diedit di dalam `/bash`, tampilan menu utama akan langsung terlihat seperti ini:

```text
[2] /bash        [ sudah aktif ] (1 File: +7116 -0)
     └─ bash/bash_c/bclo_v3_9/README.md [Baru/A] (+7116 -0)
```

* **Zero Overhead Saat Bersih:** Jika tidak ada perubahan lokal (`perubahan_lokal` kosong), skrip tidak menjalankan `wc -l` atau `git diff --numstat` sama sekali sehingga kecepatan buka menu tetap instan.
* **Otomatis Membatasi Tampilan:** Jika suatu saat Anda menyalin 20 file sekaligus ke dalam `/bash`, skrip otomatis menampilkan 3 file teratas + ringkasan `... dan 17 file lainnya` agar layar terminal tidak penuh.

---

qa: 
Apakah Anda ingin agar label `(Butuh Sinkronisasi)` (saat sudah di-commit lokal tapi belum di-push ke GitHub) juga menampilkan rincian commit/file yang belum di-push dengan format `└─ nama_file (+X -Y)` yang serupa?

---















<br>
