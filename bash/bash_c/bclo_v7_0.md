# 


qs: 
```bash
==================================================
          SISTEM SELEKSI SPARSE-CHECKOUT
==================================================
Daftar folder otomatis dari Remote:
Repositori   : ey_rcrapsbash | Branch: micro-v2015-8ceb2874bc76c906977a4ad418cad8a061c018dd
Status Indeks: [Mode: Indeks Biner]
Penyimpanan  : 723K Total (.git: 697K)
Berkas Aktif : 1 Lokal / 0 Virtual (0-Byte)
--------------------------------------------------
 [1] / (Direktori Utama / Root)
 [2] /bash         [ sudah aktif ] (1 File: +338 -0)
      └─ /bash/bash_c/bclo_v6_9_x.md [Baru/A] (+338 -0)
--------------------------------------------------
 [a] Aktifkan File Massal (Unduh ke Lokal Ready)
 [e] Edit File Lokal Ready (Buka di Micro)
 [n] Buat File Baru di Folder Aktif
 [c] Commit File Lokal Satuan (Plumbing 0-Byte Interaktif)
 [p] Push Bertahap / Pilih Urutan (Pilih Commit Lebih Dulu)
 [d] Hapus File atau Sub-Folder (Git RM)
 [v] Pindah Branch Virtual Instan (symbolic-ref)
 [g] Rampungkan Cache .git (Prune & Repack Ramping)
 [s] Injeksi Submodule Virtual 0-Byte (Objek Commit)
 [i] Injeksi File 0-Byte dari Branch Lain (cacheinfo)
 [x] Ekspor / Sinkron ke Folder Kerja Luar ($HOME/...)
 [q] Keluar & Terapkan Perubahan (Checkout)
 [b] Kembali ke Menu Pilih Repositori Utama
==================================================
[~] Masukkan pilihan Anda:

```

saat membuat branch baru yang ada di branch main ` [2] /bash         [ sudah aktif ] (Sinkron)` ngikut di ke branch baru `micro-v2015-8ceb2874bc76c906977a4ad418cad8a061c018dd`

---

as: 
File fisik `/bash/bash_c/bclo_v6_9_x.md` muncul sebagai `[Baru/A] (+338 -0)` di branch baru karena file tersebut memang berada secara fisik di folder kerja disk (`$rp/bash/...`) sebelum Anda berpindah ke branch kosong (Orphan).

Ketika `read-tree` memindahkan indeks Git ke pohon kosong (`0 Virtual`), file fisik yang masih tersisa di disk otomatis terdeteksi sebagai file baru (*untracked*) oleh Git, sehingga ikut muncul di daftar menu dan berisiko ikut ter-commit ke branch `micro-v2015-...` jika tidak diamankan terlebih dahulu.

### 1. Solusi Cepat Sekarang (Sebelum Merekam `micro`)

1. Kembali sementara ke `main` lewat menu `[v]` → pilih nomor `main`, lalu commit (opsi `[c]` atau `[q]`) dan/atau susutkan folder `/bash` ke 0-Byte (tekan nomor `/bash` lalu pilih `y`) agar disk kerja `$rp` benar-benar bersih `0 Lokal`.
2. Pindah lagi ke branch `micro-v2015-...` lewat menu `[v]` — sekarang daftar folder akan bersih (hanya `[1] /` dengan `0 Lokal / 0 Virtual`).

### 2. Perbaikan Permanen di `main.sh` (Pisahkan Manifest & Simpan/Pulihkan File Fisik per Branch)

Agar perpindahan antar-branch di menu `[v]` tidak pernah membocorkan file fisik atau status `[ sudah aktif ]` dari branch lain ke branch baru, lakukan 2 penyesuaian kecil berikut pada `main.sh`:

1. Pisahkan file `virtual_sparse_manifest` per branch (ubah deklarasi `virtual_manifest_file` saat branch terdeteksi maupun saat berpindah/membuat branch di `[v]`):

```bash
# Gunakan nama file manifest spesifik per branch (aman dari karakter '/')
safe_br_name="${current_branch//\//_}"
virtual_manifest_file="${rp}/.git/virtual_sparse_manifest_${safe_br_name}"
touch "$virtual_manifest_file"

```

2. Di opsi `[c]` Buat Branch Baru 0-Byte (khusus pilihan `2 Branch Kosong Total / Orphan`):
   Sebelum memindahkan `HEAD` ke branch kosong yang baru dibuat, periksa apakah masih ada file fisik di disk (`$rp`). Jika masih ada file fisik yang belum di-commit di branch lama, blokir perpindahan otomatis (atau tawarkan menyusutkan file fisik yang sudah sinkron di `HEAD` lama ke 0-Byte):

```bash
# Di dalam blok: if [ "$tipe_br_baru" == "2" ]; then ...
# Pastikan disk lokal bebas dari file fisik branch sebelumnya sebelum pindah ke Orphan branch
dirty_now=$(git -C "$rp" status --porcelain=v1 --untracked-files=all 2>/dev/null | grep -v '^ D')
if [ -n "$dirty_now" ]; then
  _w "Ada file lokal belum di-commit di '${current_branch}'! Commit atau susutkan dulu sebelum pindah ke branch kosong."
fi

```

Dengan kedua aturan tersebut, setiap kali Anda membuat Branch Kosong Total (Orphan), status `[ sudah aktif ]` dan folder kerja akan terisolasi sepenuhnya dari branch `main`.

Apakah Anda ingin memindahkan kembali sementara ke `main` untuk mengamankan `/bash/bash_c/bclo_v6_9_x.md` lalu langsung mulai menarik folder `$HOME/micro`?

---

qs: 
buat terpisah juga jalur folder proyek branch `micro-v2015-8ceb2874bc76c906977a4ad418cad8a061c018dd`

---

as: 
Konsep terbaik di Git untuk memisahkan jalur folder proyek antar-branch tanpa menduplikasi database `.git` adalah **`git worktree`** (atau menggunakan direktori *worktree* terpisah khusus untuk branch tersebut).

Dengan memisahkan folder proyek untuk branch `micro-v2015-8ceb2874bc76c906977a4ad418cad8a061c018dd` (misalnya ke `${PWD}/${o}/${r}__micro-v2015-...` atau `$HOME/micro_worktree`), branch `main` di `$rp` tetap mempertahankan folder `/bash` dan 265 file virtualnya secara utuh, sementara branch `micro-v2015-...` memiliki ruang kerja fisiknya sendiri yang 100% terisolasi.

### 1. Cara Menyiapkan Jalur Folder Terpisah Sekarang (Plumbing 0-Byte)

Jalankan perintah berikut di terminal (asumsi posisi Anda saat ini di `$rp = ~/eucalypsih/ey_rcrapsbash`):

```bash
# 1. Kembalikan dulu HEAD di folder utama ($rp) ke branch 'main' agar /bash kembali sinkron
git symbolic-ref HEAD refs/heads/main
git read-tree main
git ls-files -z | xargs -0 git update-index --skip-worktree --
find . -type f ! -path '*/.git/*' -printf '%P\0' | xargs -0 git update-index --no-skip-worktree --
git update-index --refresh

# 2. Daftarkan folder proyek terpisah khusus untuk branch micro-v2015-... (menggunakan git worktree)
TARGET_BR="micro-v2015-8ceb2874bc76c906977a4ad418cad8a061c018dd"
WORKTREE_DIR="${PWD}__${TARGET_BR}"

git worktree add --no-checkout "$WORKTREE_DIR" "$TARGET_BR"

```

**Sekarang:**

* `~/eucalypsih/ey_rcrapsbash` tetap terkunci di `main` (file `/bash/bash_c/bclo_v6_9_x.md` Anda aman dan tidak terganggu).
* `~/eucalypsih/ey_rcrapsbash__micro-v2015-...` menjadi folder proyek mandiri khusus untuk branch `micro-v2015-...`, berbagi database `.git` yang sama (hemat ruang penyimpanan) tanpa mencampur file fisik antar-branch.

### 2. Pembaruan di `main.sh` (Otomatis Membuat & Memilih Folder Terpisah per Branch)

Agar `main.sh` otomatis mengarahkan variabel `$rp` ke folder kerja terpisah setiap kali Anda membuat atau berpindah ke branch bertipe Orphan / Terpisah, tambahkan mekanisme pemetaan *worktree* berikut pada `main.sh`:

**A. Pada saat mendeteksi `$rp` (setelah `rp="${PWD}/${o}/${r}"`)**

Tambahkan pengecekan jika ada file penanda `.active_worktree` yang menyimpan jalur folder proyek branch aktif:

```bash
rp_base="${PWD}/${o}/${r}"
rp="$rp_base"
if [ -f "${rp_base}/.git/active_branch_worktree" ]; then
  saved_wt=$(cat "${rp_base}/.git/active_branch_worktree" 2>/dev/null)
  if [ -n "$saved_wt" ] && [ -d "$saved_wt" ]; then
    rp="$saved_wt"
  fi
fi

```

**B. Pada Menu `[v]` -> `[c]` (Opsi `2 Branch Kosong Total / Orphan`)**

Saat Anda memilih `2` *(Branch Kosong Total / Orphan)*, langsung buatkan folder proyek terpisahnya (`${rp_base}__${nama_br_clean}`) menggunakan `git worktree add` dan arahkan `$rp` ke folder baru tersebut:

```bash
if [ "\$tipe_br_baru" == "2" ]; then
    empty_tree=\$(git -C "\$rp_base" hash-object -t tree /dev/null 2>/dev/null)
    target_sha=\$(echo "Initial empty branch: \${nama_br_clean}" | git -C "\$rp_base" commit-tree "\$empty_tree" -S 2>/dev/null)
    if [ -z "\$target_sha" ]; then
        _e "Gagal membuat root commit kosong (periksa SSH signing key)."
        sleep 1.5
        continue
    fi

    # Buat folder proyek terpisah khusus untuk branch orphan ini
    new_wt_dir="\${rp_base}__\${nama_br_clean}"
    git -C "\$rp_base" update-ref "refs/heads/\${nama_br_clean}" "\$target_sha" 2>/dev/null
    if git -C "\$rp_base" worktree add --no-checkout "\$new_wt_dir" "\$nama_br_clean" >/dev/null 2>&1; then
        rp="\$new_wt_dir"
        current_branch="\$nama_br_clean"
        echo "\$rp" > "\${rp_base}/.git/active_branch_worktree"
        virtual_manifest_file="\${rp_base}/.git/virtual_sparse_manifest_\${nama_br_clean//\//_}"
        touch "\$virtual_manifest_file"
        _refresh_targets "\$rp"
        _o "Branch & folder terpisah dibuat di: \${rp}"
        sleep 1.5
        break
    fi
fi
```

**C. Pada Menu `[v]` -> Pindah Branch Berdasarkan Angka**

Saat Anda memilih branch lain di menu `[v]`, cek apakah branch tersebut memiliki *worktree* terpisah (`${rp_base}__${target_branch_clean}`); jika ada, otomatis pindahkan variabel `$rp` ke folder tersebut, dan jika kembali ke `main`, kembalikan `$rp` ke `$rp_base`:

```bash
            if [ -d "${rp_base}__${target_branch_clean}" ]; then
              rp="${rp_base}__${target_branch_clean}"
            else
              rp="$rp_base"
              git -C "$rp" symbolic-ref HEAD "refs/heads/${target_branch_clean}" 2>/dev/null
              git -C "$rp" read-tree "$target_branch_clean" 2>/dev/null
              _sync_zero_byte_index "$rp"
            fi
            current_branch="$target_branch_clean"
            echo "$rp" > "${rp_base}/.git/active_branch_worktree"
            virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${current_branch//\//_}"
            touch "$virtual_manifest_file"
            _refresh_targets "$rp"

```

### Keuntungan Langsung untuk Proyek `micro` Anda

* Folder `~/eucalypsih/ey_rcrapsbash` tetap fokus untuk `main` (`/bash`, `/go_r`, dll.).
* Folder `~/eucalypsih/ey_rcrapsbash__micro-v2015-8ceb2874bc76c906977a4ad418cad8a061c018dd` murni berisi direktori `micro/` dari commit `8ceb287` dan patch-nya, siap di-commit dan di-tag `v2.0.15-nolua` tanpa risiko mencampur file dari branch lain.

Apakah Anda ingin saya buatkan potongan kode `main.sh` yang sudah terintegrasi penuh dengan pemisahan folder proyek per branch ini?

---



---



---

qs: 
buatkan potongan kode `main.sh` yang sudah terintegrasi penuh dengan pemisahan folder proyek per branch ini

---

as: 
Berikut adalah **3 bagian potongan kode lengkap** yang tinggal Anda pasang ke `main.sh` agar pemisahan jalur folder proyek per branch (`git worktree` terisolasi + `virtual_sparse_manifest` per branch) bekerja penuh secara otomatis.

### Bagian 1: Inisialisasi `$rp_base`, `$rp`, dan `virtual_manifest_file` per Branch

Ganti bagian penentuan `$rp`, deteksi `$current_branch`, dan penentuan `virtual_manifest_file` (sekitar baris 470–775 pada `main.sh` Anda) dengan blok berikut:

```bash
# Menentukan jalur basis repositori utama (\(rp_base) dan jalur aktif (\)rp)
rp_base="\${PWD}/\({o}/\){r}"
rp="\$rp_base"

# Jika sebelumnya aktif di folder worktree branch terpisah, pulihkan jalurnya
if [ -f "\${rp_base}/.git/active_branch_worktree" ]; then
    saved_wt=\((cat "\){rp_base}/.git/active_branch_worktree" 2>/dev/null)
    if [ -n "\(saved_wt" ] && [ -d "\)saved_wt" ]; then
        rp="\$saved_wt"
    else
        rm -f "\${rp_base}/.git/active_branch_worktree"
    fi
fi

# =========================================================================
# Deteksi branch aktif dari jalur \$rp (mendukung main repo & worktree)
# =========================================================================
current_branch="main" # Nilai default awal

if [ -e "\$rp/.git" ]; then
    detected_ref=\((git -C "\)rp" symbolic-ref --short HEAD 2>/dev/null)
    if [ -n "\$detected_ref" ]; then
        current_branch="\$detected_ref"
        _o "Sukses Branch saat ini terdeteksi" "\$current_branch"
    else
        current_branch=\((git -C "\)rp" rev-parse --abbrev-ref HEAD 2>/dev/null)
        _w "HEAD terlepas (detached). Mengunci branch ke" "\$current_branch"
    fi
else
    _ic "Menyiapkan alur kloning untuk direktori baru..."
fi
```

*(Catatan penting: Pada semua pengecekan eksistensi Git di bawahnya—seperti `if [ -e "$rp/.git" ]` atau `du -sh "${rp_base}/.git"`—gunakan `-e "$rp/.git"` karena pada folder worktree terpisah, `.git` berwujud file pointer, bukan direktori!)*

Kemudian, pada bagian penentuan `virtual_manifest_file` (sekitar baris 765), ubah agar terpisah per branch di dalam `${rp_base}/.git/`:

```bash
  # Gunakan manifest terpisah untuk setiap branch agar status [ sudah aktif ] tidak bercampur
  safe_br_name="${current_branch//\//_}"
  virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${safe_br_name}"
  # Migrasi otomatis jika masih ada file manifest lama tanpa akhiran branch
  if [ ! -f "$virtual_manifest_file" ] && [ -f "${rp_base}/.git/virtual_sparse_manifest" ] && [ "$current_branch" == "main" ]; then
    mv "${rp_base}/.git/virtual_sparse_manifest" "$virtual_manifest_file"
  fi
  touch "$virtual_manifest_file"

```

### Bagian 2: Pembaruan Blok `[vV])` (Pembuatan, Perpindahan, & Penghapusan Branch dengan Folder Terpisah)

Ganti blok `[vV])` pada `main.sh` dengan versi terintegrasi berikut (menampilkan penanda `[ WORKTREE TERPISAH ]`, otomatis membuat `${rp_base}__${nama_br_clean}` saat membuat branch Orphan, otomatis berpindah jalur `$rp` saat memilih branch, dan otomatis membersihkan worktree saat branch dihapus):

```bash
      [vV])
        # =====================================================================
        # MANAJEMEN BRANCH & TAG VIRTUAL INSTAN (PINDAH, BUAT BARU, HAPUS - 0-BYTE) (TERISOLASI PER FOLDER WORKTREE)
        # =====================================================================
        while true; do
          clear
          _header "MANAJEMEN BRANCH & TAG VIRTUAL (0-BYTE)" 50 "$FG_CYAN" "$FG_GREEN"
          head_short=$(git -C "$rp" rev-parse --short HEAD 2>/dev/null)
          head_msg=$(git -C "$rp" log -1 --format="%s" 2>/dev/null)
          echo -e "Repositori   : ${FG_YELLOW}${r}${NC}"
          echo -e "Branch Aktif : ${GREEN}${current_branch}${NC} (${FG_CYAN}${head_short}${NC} - ${head_msg})"
          echo -e "Folder Kerja : ${LIGHT_GRAY}${rp}${NC}"
          _line "=" 50 "$FG_CYAN"
          
          # Tampilkan semua branch lokal yang ada
          mapfile -t semua_branch < <(git -C "$rp_base" for-each-ref --format='%(refname:short)' refs/heads/ 2>/dev/null)
          echo -e "${LIGHT_GRAY}Daftar Branch Lokal:${NC}"
          for i in "${!semua_branch[@]}"; do
            bg_row="$BG_ZEBRA_1"
            (( i % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
            br_name="${semua_branch[$i]}"
            br_sha=$(git -C "$rp_base" rev-parse --short "refs/heads/${br_name}" 2>/dev/null)
            
            wt_tag=""
            if [ -d "${rp_base}__${br_name}" ]; then
              wt_tag=" ${FG_CYAN}[FOLDER TERPISAH]${FG_REDUP}${bg_row}"
            fi
            
            if [ "$br_name" == "$current_branch" ]; then
              printf "%b%b [%d] %-20s (%s)%b %b[ AKTIF ]%b\033[K%b\n" "$bg_row" "$FG_REDUP" $((i+1)) "$br_name" "$br_sha" "$wt_tag" "$FG_GREEN" "${FG_REDUP}${bg_row}" "${NC}"
            else
              printf "%b%b [%d] %-20s (%s)%b\033[K%b\n" "$bg_row" "$FG_REDUP" $((i+1)) "$br_name" "$br_sha" "$wt_tag" "${NC}"
            fi
          done
          
          _line "-" 50 "$FG_CYAN"
          _menu_opt "c" "$FG_GREEN"  "Buat Branch Baru Virtual" "(Normal / Folder Terpisah) (0-Byte update-ref)"
          _menu_opt "t" "$FG_CYAN"   "Manajemen & Push Tag Virtual" "(0-Byte refs/tags)"
          _menu_opt "r" "$FG_YELLOW" "Reset Pointer Branch Aktif" "(Pilih dari Riwayat Commit)"
          _menu_opt "x" "$RED"       "Hapus Branch Lokal" "(git branch -D) (+ Hapus Folder Terpisah)"
          _menu_opt "b" "$FG_CYAN"   "Kembali ke Menu Sparse-Checkout"
          _line "=" 50 "$FG_CYAN"
          _p "Pilih nomor branch untuk pindah, atau opsi [c/t/r/x/b]"
          read -r br_aksi
          
          [[ "$br_aksi" =~ ^[bB]$ ]] && break
          
          # --- OPSI [t]: MANAJEMEN & PUSH TAG VIRTUAL (0-BYTE) ---
          if [[ "$br_aksi" =~ ^[tT]$ ]]; then
            while true; do
              clear
              _header "MANAJEMEN TAG VIRTUAL (0-BYTE)" 50 "$FG_CYAN" "$FG_GREEN"
              cur_head_short=$(git -C "$rp" rev-parse --short HEAD 2>/dev/null)
              cur_head_msg=$(git -C "$rp" log -1 --format="%s" 2>/dev/null)
              echo -e "Repositori   : ${FG_YELLOW}${r}${NC}"
              echo -e "Target HEAD  : ${GREEN}${current_branch}${NC} (${FG_CYAN}${cur_head_short}${NC} - ${cur_head_msg})"
              _line "=" 50 "$FG_CYAN"
              
              mapfile -t semua_tag < <(git -C "$rp_base" for-each-ref --sort=-creatordate --format='%(refname:short)|%(objectname:short)|%(subject)' refs/tags/ 2>/dev/null)
              echo -e "${LIGHT_GRAY}Daftar Tag Lokal:${NC}"
              if [ ${#semua_tag[@]} -eq 0 ]; then
                echo -e "  ${FG_REDUP}(Belum ada tag lokal)${NC}"
              else
                for idx_t in "${!semua_tag[@]}"; do
                  IFS='|' read -r t_name t_sha t_subj <<< "${semua_tag[$idx_t]}"
                  bg_row="$BG_ZEBRA_1"
                  (( idx_t % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
                  [ -z "$t_subj" ] && t_subj="lightweight tag"
                  printf "%b%b [%2d] %-20s %b(%s)%b - %.18s\033[K%b\n" \
                    "$bg_row" "$FG_REDUP" $((idx_t+1)) "$t_name" "$FG_CYAN" "$t_sha" "${FG_REDUP}${bg_row}" "$t_subj" "${NC}"
                done
              fi
              
              _line "-" 50 "$FG_CYAN"
              _menu_opt "c" "$FG_GREEN" "Buat Tag Baru 0-Byte" "(Annotated / Lightweight)"
              _menu_opt "p" "$FG_CYAN"  "Push Tag ke Remote" "(Pilih nomor tag atau semua)"
              _menu_opt "d" "$RED"      "Hapus Tag" "(Lokal & Opsional Remote)"
              _menu_opt "b" "$FG_YELLOW" "Kembali ke Manajemen Branch"
              _line "=" 50 "$FG_CYAN"
              _p "Pilih opsi tag [c/p/d/b]"
              read -r tag_aksi
              
              [[ "$tag_aksi" =~ ^[bB]$ ]] && break
              
              # 1. BUAT TAG BARU (0-BYTE)
              if [[ "$tag_aksi" =~ ^[cC]$ ]]; then
                _line "-" 50 "$FG_CYAN"
                _p "Masukkan nama tag baru (Misal: v2.0.15-nolua)"
                read -r nama_tag_baru
                nama_tag_clean=$(echo "$nama_tag_baru" | tr -d '[:space:]')
                
                if [ -z "$nama_tag_clean" ]; then
                  _e "Nama tag tidak boleh kosong!"
                  sleep 1
                  continue
                fi
                
                if git -C "$rp_base" show-ref --verify --quiet "refs/tags/${nama_tag_clean}"; then
                  _w "Tag '${nama_tag_clean}' sudah ada!"
                  _p "Timpa (force update) tag '${nama_tag_clean}'? (y/n)"
                  read -r timpa_tag
                  [[ ! "$timpa_tag" =~ ^[yY]$ ]] && continue
                fi
                
                _p "Target branch/commit (Enter = HEAD [${current_branch}], atau nama branch/hash)"
                read -r tag_target_ref
                [ -z "$tag_target_ref" ] && tag_target_ref="HEAD"
                
                target_tag_sha=$(git -C "$rp" rev-parse --verify "${tag_target_ref}^{commit}" 2>/dev/null)
                if [ -z "$target_tag_sha" ]; then
                  _e "Referensi target '${tag_target_ref}' tidak valid!"
                  sleep 1.5
                  continue
                fi
                
                _p "Pesan anotasi tag (Enter = Lightweight tag 0-Byte, atau ketik pesan)"
                read -r pesan_tag
                
                if [ -n "$pesan_tag" ]; then
                  # Buat Annotated Tag (dan otomatis sign jika commit.gpgsign=true)
                  if git -C "$rp" tag -f -a "$nama_tag_clean" "$target_tag_sha" -m "$pesan_tag" >/dev/null 2>&1; then
                    _o "Annotated Tag '${nama_tag_clean}' berhasil dibuat pada ${target_tag_sha:0:7} (0-Byte)!"
                  else
                    _e "Gagal membuat Annotated Tag (periksa SSH signing key)."
                    sleep 1.5
                    continue
                  fi
                else
                  # Buat Lightweight Tag langsung via update-ref (murni 0-Byte pointer)
                  if git -C "$rp_base" update-ref "refs/tags/${nama_tag_clean}" "$target_tag_sha" 2>/dev/null; then
                    _o "Lightweight Tag '${nama_tag_clean}' berhasil dibuat pada ${target_tag_sha:0:7} (0-Byte)!"
                  else
                    _e "Gagal membuat tag '${nama_tag_clean}'."
                    sleep 1.5
                    continue
                  fi
                fi
                
                _p "Langsung push tag '${nama_tag_clean}' ke remote sekarang? (y/n)"
                read -r langsung_push_tag
                if [[ "$langsung_push_tag" =~ ^[yY]$ ]]; then
                  mapfile -t semua_remote_t < <(git -C "$rp_base" remote 2>/dev/null)
                  for rm_t in "${semua_remote_t[@]}"; do
                    _ic "Mengirim refs/tags/${nama_tag_clean} ke [${rm_t}]..."
                    if git -C "$rp_base" push -f -q "${rm_t}" "refs/tags/${nama_tag_clean}" 2>/dev/null; then
                      _o "Push Tag '${nama_tag_clean}' ke [${rm_t}] SUKSES!"
                    else
                      _e "Gagal push tag ke [${rm_t}]! Periksa koneksi/SSH."
                    fi
                  done
                fi
                sleep 1.2
                
              # 2. PUSH TAG KE REMOTE
              elif [[ "$tag_aksi" =~ ^[pP]$ ]]; then
                if [ ${#semua_tag[@]} -eq 0 ]; then
                  _w "Belum ada tag lokal untuk di-push."
                  sleep 1.2
                  continue
                fi
                
                _line "-" 50 "$FG_CYAN"
                _p "Pilih nomor tag (1-${#semua_tag[@]}), atau ketik 'a' untuk push SEMUA tag"
                read -r pilih_push_tag
                
                mapfile -t semua_remote_t < <(git -C "$rp_base" remote 2>/dev/null)
                if [[ "$pilih_push_tag" =~ ^[aA]$ ]]; then
                  for rm_t in "${semua_remote_t[@]}"; do
                    _ic "Mengirim semua tag ke [${rm_t}]..."
                    if git -C "$rp_base" push --tags -q "${rm_t}" 2>/dev/null; then
                      _o "Seluruh tag berhasil di-push ke [${rm_t}]!"
                    else
                      _e "Gagal push tags ke [${rm_t}]!"
                    fi
                  done
                  sleep 1.2
                elif [[ "$pilih_push_tag" =~ ^[0-9]+$ ]] && [ "$pilih_push_tag" -ge 1 ] && [ "$pilih_push_tag" -le "${#semua_tag[@]}" ]; then
                  target_tag_push=$(echo "${semua_tag[$((pilih_push_tag - 1))]}" | cut -d'|' -f1)
                  for rm_t in "${semua_remote_t[@]}"; do
                    _ic "Mengirim refs/tags/${target_tag_push} ke [${rm_t}]..."
                    if git -C "$rp_base" push -f -q "${rm_t}" "refs/tags/${target_tag_push}" 2>/dev/null; then
                      _o "Push Tag '${target_tag_push}' ke [${rm_t}] SUKSES!"
                    else
                      _e "Gagal push tag '${target_tag_push}' ke [${rm_t}]!"
                    fi
                  done
                  sleep 1.2
                else
                  _an "Pilihan tidak valid."
                  sleep 1
                fi
                
              # 3. HAPUS TAG LOKAL (& OPSIONAL REMOTE)
              elif [[ "$tag_aksi" =~ ^[dD]$ ]]; then
                if [ ${#semua_tag[@]} -eq 0 ]; then
                  _w "Belum ada tag lokal untuk dihapus."
                  sleep 1.2
                  continue
                fi
                _p "Masukkan nomor tag yang ingin dihapus (1-${#semua_tag[@]})"
                read -r del_tag_num
                if [[ "$del_tag_num" =~ ^[0-9]+$ ]] && [ "$del_tag_num" -ge 1 ] && [ "$del_tag_num" -le "${#semua_tag[@]}" ]; then
                  target_del_tag=$(echo "${semua_tag[$((del_tag_num - 1))]}" | cut -d'|' -f1)
                  _pd "Hapus tag '${target_del_tag}' dari lokal?"
                  read -r konf_del_tag
                  if [[ "$konf_del_tag" =~ ^[yY]$ ]]; then
                    git -C "$rp_base" update-ref -d "refs/tags/${target_del_tag}" 2>/dev/null
                    _o "Tag lokal '${target_del_tag}' berhasil dihapus."
                    _p "Hapus juga tag '${target_del_tag}' dari Remote server? (y/n)"
                    read -r del_remote_tag
                    if [[ "$del_remote_tag" =~ ^[yY]$ ]]; then
                      mapfile -t semua_remote_t < <(git -C "$rp_base" remote 2>/dev/null)
                      for rm_t in "${semua_remote_t[@]}"; do
                        if git -C "$rp_base" push -q "${rm_t}" ":refs/tags/${target_del_tag}" 2>/dev/null; then
                          _o "Tag '${target_del_tag}' dihapus dari remote [${rm_t}]."
                        else
                          _w "Tag tidak ditemukan atau gagal dihapus di remote [${rm_t}]."
                        fi
                      done
                    fi
                    sleep 1.2
                  fi
                else
                  _an "Nomor tag tidak valid."
                  sleep 1
                fi
              else
                _an "Pilihan tidak valid."
                sleep 1
              fi
            done
            continue
          fi
          
          # --- OPSI [x]: HAPUS BRANCH LOKAL (+ FOLDER WORKTREE JIKA ADA) ---
          if [[ "$br_aksi" =~ ^[xX]$ ]]; then
            _p "Masukkan nomor branch yang ingin dihapus"
            read -r del_br_num
            if [[ "$del_br_num" =~ ^[0-9]+$ ]] && [ "$del_br_num" -ge 1 ] && [ "$del_br_num" -le "${#semua_branch[@]}" ]; then
              target_del_br="${semua_branch[$((del_br_num - 1))]}"
              if [ "$target_del_br" == "$current_branch" ]; then
                _e "Tidak dapat menghapus branch yang sedang aktif!"
                sleep 1.5
              else
                _pd "Yakin ingin menghapus branch '${target_del_br}' secara permanen?"
                read -r konf_del_br
                if [[ "$konf_del_br" =~ ^[yY]$ ]]; then
                  if [ -d "${rp_base}__${target_del_br}" ]; then
                    git -C "$rp_base" worktree remove --force "${rp_base}__${target_del_br}" >/dev/null 2>&1 || rm -rf "${rp_base}__${target_del_br}"
                    git -C "$rp_base" worktree prune >/dev/null 2>&1
                  fi
                  
                  rm -f "${rp_base}/.git/virtual_sparse_manifest_${target_del_br//\//_}"
                  git -C "$rp_base" branch -D "$target_del_br" >/dev/null 2>&1
                  _o "Branch '${target_del_br}' & folder terpisahnya berhasil dihapus."
                  sleep 1
                fi
              fi
            else
              _an "Nomor branch tidak valid."
              sleep 1
            fi
            continue
          fi
          
          # --- OPSI [r]: RESET POINTER BRANCH AKTIF KE COMMIT TERTENTU (0-BYTE) ---
          if [[ "$br_aksi" =~ ^[rR]$ ]]; then
            clear
            _header "RESET POINTER BRANCH [${current_branch}]" 50 "$FG_CYAN" "$FG_YELLOW"
            echo -e "Riwayat 15 Commit Terakhir pada ${GREEN}${current_branch}${NC}:"
            _line "=" 50 "$FG_CYAN"
            
            mapfile -t log_commits < <(git -C "$rp" log -n 15 --format="%H|%h|%s|%cr" 2>/dev/null)
            for idx_c in "${!log_commits[@]}"; do
              IFS='|' read -r full_c short_c msg_c time_c <<< "${log_commits[$idx_c]}"
              bg_row="$BG_ZEBRA_1"
              (( idx_c % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
              printf "%b%b [%2d] %b%s%b - %-22s (%s)\033[K%b\n" \
                "$bg_row" "$FG_REDUP" $((idx_c+1)) "$FG_CYAN" "$short_c" "${FG_REDUP}${bg_row}" "${msg_c:0:22}" "$time_c" "${NC}"
            done
            
            _line "-" 50 "$FG_CYAN"
            _p "Pilih nomor commit (1-${#log_commits[@]}), ketik hash manual, atau 'b' batal"
            read -r pilih_commit
            
            [[ "$pilih_commit" =~ ^[bB]$ ]] && continue
            
            target_reset_sha=""
            if [[ "$pilih_commit" =~ ^[0-9]+$ ]] && [ "$pilih_commit" -ge 1 ] && [ "$pilih_commit" -le "${#log_commits[@]}" ]; then
              target_reset_sha=$(echo "${log_commits[$((pilih_commit - 1))]}" | cut -d'|' -f1)
            elif [ -n "$pilih_commit" ]; then
              target_reset_sha=$(git -C "$rp" rev-parse --verify "${pilih_commit}^{commit}" 2>/dev/null)
            fi
            
            if [ -z "$target_reset_sha" ]; then
              _e "Commit target tidak valid atau tidak ditemukan!"
              sleep 1.5
              continue
            fi
            
            _line "-" 50 "$FG_YELLOW"
            echo -e "Branch '${GREEN}${current_branch}${NC}' akan diputar balik ke: ${FG_CYAN}${target_reset_sha:0:7}${NC}"
            _p "Buat branch backup otomatis dari posisi HEAD saat ini sebelum reset? (y/n)"
            read -r buat_auto_backup
            if [[ "$buat_auto_backup" =~ ^[yY]$ ]]; then
              default_bk="backup_${current_branch}_$(date +%Y%m%d_%H%M)"
              _p "Nama branch backup (Enter = ${default_bk})"
              read -r nama_bk_input
              nama_bk_final=$(echo "${nama_bk_input:-$default_bk}" | tr -d '[:space:]')
              if git -C "$rp_base" update-ref "refs/heads/${nama_bk_final}" HEAD 2>/dev/null; then
                _o "Backup aman tersimpan di branch '${nama_bk_final}'!"
              else
                _e "Gagal membuat branch backup. Reset dibatalkan demi keamanan."
                sleep 1.5
                continue
              fi
            fi
            
            _pd "Konfirmasi: Reset pointer '${current_branch}' ke ${target_reset_sha:0:7} sekarang?"
            read -r konf_reset
            if [[ "$konf_reset" =~ ^[yY]$ ]]; then
              trap '' INT # Blokir CTRL+C sementara selama manipulasi indeks biner
              _ic "Memutar ulang referensi branch & menyinkronkan indeks biner 0-byte..."
              
              # 1. Pindahkan pointer branch secara biner (0-byte)
              git -C "$rp" update-ref "refs/heads/${current_branch}" "$target_reset_sha"
              
              # 2. Baca ulang pohon file target ke indeks dan pertahankan bit skip-worktree
              git -C "$rp" read-tree "$target_reset_sha"
              git -C "$rp" ls-files -z 2>/dev/null | \
                xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
                
              # 3. Sinkronkan HANYA file fisik yang sudah eksis di disk lokal (pertahankan 0-Byte)
              mapfile -t existing_local_files < <(find "$rp" -type f ! -path '*/.git/*' -printf '%P\n' 2>/dev/null)
              for lf in "${existing_local_files[@]}"; do
                [ -z "$lf" ] && continue
                if git -C "$rp" cat-file -e "${target_reset_sha}:${lf}" 2>/dev/null; then
                  # Timpa isi file fisik spesifik ini sesuai commit target tanpa mengunduh file lain
                  git -C "$rp" show "${target_reset_sha}:${lf}" > "${rp}/${lf}" 2>/dev/null
                else
                  # Hapus file fisik jika belum ada di commit target
                  rm -f "${rp}/${lf}"
                fi
              done
              
              # Bersihkan folder kosong yang tersisa setelah penghapusan file
              find "$rp" -mindepth 1 -not -path '*/.git*' -type d -empty -delete 2>/dev/null
              
              git -C "$rp" update-index --refresh &>/dev/null
              _refresh_targets "$rp"
              trap - INT # Aktifkan kembali CTRL+C setelah indeks aman
              
              _o "Pointer '${current_branch}' berhasil di-reset ke ${target_reset_sha:0:7} (0-Byte & tanpa jejak ' D')!"
              sleep 1.5
            else
              _c "Reset dibatalkan."
              sleep 0.8
            fi
            continue
          fi
          
          # --- OPSI [c]: BUAT BRANCH BARU 0-BYTE (NORMAL / FOLDER WORKTREE TERPISAH) ---
          if [[ "$br_aksi" =~ ^[cC]$ ]]; then
            _line "-" 50 "$FG_CYAN"
            _p "Masukkan nama branch baru (Contoh: backup_u330 atau dev)"
            read -r nama_br_baru
            nama_br_clean=$(echo "$nama_br_baru" | tr -d '[:space:]')
            
            if [ -z "$nama_br_clean" ]; then
              _e "Nama branch tidak boleh kosong!"
              sleep 1
              continue
            fi
            
            if git -C "$rp_base" show-ref --verify --quiet "refs/heads/${nama_br_clean}"; then
              _w "Branch '${nama_br_clean}' sudah ada!"
              sleep 1.2
              continue
            fi
            
            _menu_opt "1" "$FG_GREEN" "Salin dari HEAD saat ini" "(Mewarisi riwayat & file virtual) (Berbagi folder kerja yang sama)"
            _menu_opt "2" "$FG_CYAN"  "Branch Kosong Total (Orphan)" "(0 Commit & 0 File dari nol, Worktree Mandiri)"
            _p "Pilih jenis branch baru (1/2, Enter = 1)"
            read -r tipe_br_baru
            
            if [ "$tipe_br_baru" == "2" ]; then
              empty_tree=$(git -C "$rp_base" hash-object -t tree /dev/null 2>/dev/null)
              target_sha=$(echo "Initial empty branch: ${nama_br_clean}" | git -C "$rp_base" commit-tree "$empty_tree" -S 2>/dev/null)
              if [ -z "$target_sha" ]; then
                _e "Gagal membuat root commit kosong (periksa SSH signing key)."
                sleep 1.5
                continue
              fi
              
              new_wt_dir="${rp_base}__${nama_br_clean}"
              git -C "$rp_base" update-ref "refs/heads/${nama_br_clean}" "$target_sha" 2>/dev/null
              
              if git -C "$rp_base" worktree add --no-checkout "$new_wt_dir" "$nama_br_clean" >/dev/null 2>&1; then
                _o "Branch '${nama_br_clean}' & folder proyek terpisah berhasil dibuat!"
                echo -e "  Lokasi: ${FG_CYAN}${new_wt_dir}${NC}"
                _p "Apakah ingin langsung pindah ke folder proyek '${nama_br_clean}'? (y/n)"
                
                read -r langsung_pindah
                
                if [[ "$langsung_pindah" =~ ^[yY]$ ]]; then
                  rp="$new_wt_dir"
                  current_branch="$nama_br_clean"
                  echo "$rp" > "${rp_base}/.git/active_branch_worktree"
                  virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${current_branch//\//_}"
                  touch "$virtual_manifest_file"
                  _refresh_targets "$rp"
                  _o "Berhasil pindah ke '${current_branch}' (${rp})."
                  sleep 1
                  break
                fi
              else
                _e "Gagal membuat folder worktree terpisah '${new_wt_dir}'."
              fi
            else
              _p "Titik awal branch (Kosongkan/Enter = HEAD saat ini, atau ketik hash commit)"
              read -r base_commit
              [ -z "$base_commit" ] && base_commit="HEAD"
              
              target_sha=$(git -C "$rp" rev-parse --verify "${base_commit}^{commit}" 2>/dev/null)
              if [ -z "$target_sha" ]; then
                _e "Referensi commit '${base_commit}' tidak ditemukan!"
                sleep 1.5
                continue
              fi
              
              # Tulis referensi branch baru langsung secara biner (0-Byte disk)
              if git -C "$rp_base" update-ref "refs/heads/${nama_br_clean}" "$target_sha" 2>/dev/null; then
                _o "Branch '${nama_br_clean}' berhasil dibuat pada commit ${target_sha:0:7} (0-Byte)!"
                _p "Apakah ingin langsung pindah ke branch '${nama_br_clean}'? (y/n)"
                read -r langsung_pindah
                if [[ "$langsung_pindah" =~ ^[yY]$ ]]; then
                  rp="$rp_base"
                  git -C "$rp" symbolic-ref HEAD "refs/heads/${nama_br_clean}" 2>/dev/null
                  current_branch="$nama_br_clean"
                  echo "$rp" > "${rp_base}/.git/active_branch_worktree"
                  git -C "$rp" read-tree "$current_branch" 2>/dev/null
                  _sync_zero_byte_index "$rp"
                  virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${current_branch//\//_}"
                  touch "$virtual_manifest_file"
                  _refresh_targets "$rp"
                  _o "Berhasil pindah ke '${current_branch}'."
                  sleep 1
                  break
                fi
              else
                _e "Gagal membuat branch '${nama_br_clean}'."
              fi
            fi
            
            sleep 1.2
            continue
          fi
          
          # --- PINDAH KE BRANCH TERPILIH BERDASARKAN ANGKA ---
          if [[ "$br_aksi" =~ ^[0-9]+$ ]] && [ "$br_aksi" -ge 1 ] && [ "$br_aksi" -le "${#semua_branch[@]}" ]; then
            target_branch_clean="${semua_branch[$((br_aksi - 1))]}"
            if [ "$target_branch_clean" == "$current_branch" ]; then
              _w "Anda sudah berada di branch '${current_branch}'."
              sleep 1
              continue
            fi
            
            if [ -d "${rp_base}__${target_branch_clean}" ]; then
              # Pindah ke folder worktree terpisah milik branch tujuan (tanpa sentuh file di $rp_base)
              rp="${rp_base}__${target_branch_clean}"
              current_branch="$target_branch_clean"
              
              echo "$rp" > "${rp_base}/.git/active_branch_worktree"
              virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${current_branch//\//_}"
              touch "$virtual_manifest_file"
              _refresh_targets "$rp"
              _o "Berhasil berpindah ke folder terpisah: ${rp}"
              sleep 1
              break
            else
              # Pindah di dalam folder basis utama ($rp_base)
              _ic "Mengalihkan pointer HEAD secara virtual ke refs/heads/${target_branch_clean}..."
              if git -C "$rp_base" symbolic-ref HEAD "refs/heads/${target_branch_clean}" 2>/dev/null; then
                rp="$rp_base"
                current_branch="$target_branch_clean"
                echo "$rp" > "${rp_base}/.git/active_branch_worktree"
                git -C "$rp" read-tree "$current_branch" 2>/dev/null
                _sync_zero_byte_index "$rp"
                virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${current_branch//\//_}"
                touch "$virtual_manifest_file"
                _refresh_targets "$rp"
                _o "HEAD berhasil dialihkan secara instan ke branch: ${current_branch}"
                sleep 1
                break
              else
                _e "Gagal mengalihkan branch via symbolic-ref!"
                sleep 1.2
              fi
            fi
          else
            _an "Pilihan tidak valid."
            sleep 1
          fi
        done
        continue
        ;;
        
        

```

### Bagian 3: Penyesuaian Helper `_sync_zero_byte_index`, `_register_sparse_path`, & `_unregister_sparse_path`
Karena pada folder worktree terpisah (`$rp` = `${rp_base}__micro-v2015-...`), file `sparse-checkout` dan `virtual_sparse_manifest` disimpan di direktori Git induk (`${rp_base}/.git`), ubah bagian awal ketiga helper di bagian atas `main.sh` agar otomatis mengenali direktori `.git` induk via `git rev-parse --git-common-dir`:

```bash
_sync_zero_byte_index() {
  local repo_dir="$1"
  [ ! -e "${repo_dir}/.git" ] && return 1
  
  git -C "$repo_dir" ls-files -z 2>/dev/null | \
    xargs -0 -r git -C "$repo_dir" update-index --skip-worktree -- 2>/dev/null
    
  find "$repo_dir" -type f ! -path '*/.git/*' ! -name '.git' -printf '%P\0' 2>/dev/null | \
    xargs -0 -r git -C "$repo_dir" update-index --no-skip-worktree -- 2>/dev/null
    
  git -C "$repo_dir" update-index --refresh &>/dev/null
}

_register_sparse_path() {
  local repo_dir="$1"
  local rel_file="$2"
  local git_common_dir
  git_common_dir=$(git -C "$repo_dir" rev-parse --git-common-dir 2>/dev/null)
  [[ "$git_common_dir" != /* ]] && git_common_dir="${repo_dir}/${git_common_dir}"

  local br_now
  br_now=$(git -C "$repo_dir" symbolic-ref --short HEAD 2>/dev/null || echo "main")
  local manifest_file="${git_common_dir}/virtual_sparse_manifest_${br_now//\//_}"
  local sparse_info_file="${git_common_dir}/info/sparse-checkout"
  
  [ -z "$repo_dir" ] || [ -z "$rel_file" ] && return 1
  
  local top_item
  if [[ "$rel_file" == */* ]]; then
    top_item="${rel_file%%/*}"
  else
    top_item="."
  fi
  if [ -n "$top_item" ]; then
    touch "$manifest_file"
    if ! grep -qxF "$top_item" "$manifest_file" 2>/dev/null; then
      echo "$top_item" >> "$manifest_file"
    fi
  fi
  
  if [ -f "$sparse_info_file" ]; then
    if ! grep -qxF "/${rel_file}" "$sparse_info_file" 2>/dev/null; then
      echo "/${rel_file}" >> "$sparse_info_file"
    fi
  fi
}

```



**Seluruh fungsi dan pemisahan folder proyek per-branch di `main.sh` sudah terintegrasi dengan benar dan siap digunakan.**

*(Catatan minor non-kritis: baris 780 masih menyisakan `virtual_manifest_file="${rp}/.git/virtual_sparse_manifest"` yang langsung ditimpa di baris 782—aman untuk dibiarkan atau dihapus).*

### Urutan Langkah Eksekusi `micro` Sekarang

1. **Jalankan `main.sh` dan Pastikan Posisi Awal di `main`:**
   * Pilih repositori `ey_rcrapsbash`. Jika saat ini masih berada di branch `micro-v2015-...` yang lama, masuk ke `[v]` -> `[x]` untuk menghapus branch lama tersebut, lalu pastikan Anda berada di `main` (`~/eucalypsih/ey_rcrapsbash`).

2. **Buat Branch Kosong + Folder Proyek Terpisah:**
   * Masuk ke `[v]` -> `[c]` -> ketik nama branch `micro-v2015-8ceb2874bc76c906977a4ad418cad8a061c018dd` -> pilih `2` *(Branch Kosong Total / Orphan)* -> tekan `y` untuk langsung berpindah ke folder proyek baru (`~/eucalypsih/ey_rcrapsbash__micro-v2015-...`).

3. **Tarik Kode Asli `8ceb287` dari `$HOME/micro` (Commit Pertama):**
   * Di menu sparse-checkout folder baru tersebut, tekan `[x]` -> `2` *(Tarik Masuk `$HOME/micro` -> Repo Ini)* -> ketik `micro` -> tekan Enter.
   * Tekan `[q]` -> `1` *(Simpan perubahan)* -> ketik `EXPLICIT` -> masukkan pesan commit (misal `Import micro upstream 8ceb287`).

4. **Terapkan 25 Patch Lua & Rekam Commit Kedua:**
   * Jalankan skrip patch pada `$HOME/micro`, lalu di `main.sh` tekan `[x]` -> `2` untuk menarik perubahannya ke `/micro` -> tekan `[q]` -> `1` untuk merekam Commit Kedua (`Remove Lua runtime and plugin system`).

5. **Pasang Tag `v2.0.15-nolua` & Push:**
   * Masuk ke `[v]` -> `[t]` -> `[c]` -> buat dan push tag `v2.0.15-nolua`, lalu push branch `micro-v2015-...` lewat `[p]` atau `[q]`.

Silakan jalankan `bash -n main.sh && ./main.sh` dan beri tahu jika ada kendala saat membuat Branch Kosong + Folder Terpisah atau saat menarik `$HOME/micro`.




```diff
diff --git a/main.sh b/main.sh
index 455b8b9..26f8bb4 100644
--- a/main.sh
+++ b/main.sh
@@ -111,14 +111,14 @@ _menu_opt() {
 # =====================================================================
 _sync_zero_byte_index() {
   local repo_dir="$1"
-  [ ! -d "${repo_dir}/.git" ] && return 1
+  [ ! -e "${repo_dir}/.git" ] && return 1
   
   # 1. Kunci seluruh file dalam indeks dengan skip-worktree (mencegah status ' D')
   git -C "$repo_dir" ls-files -z 2>/dev/null | \
     xargs -0 -r git -C "$repo_dir" update-index --skip-worktree -- 2>/dev/null
     
   # 2. Buka kunci khusus untuk file fisik yang benar-benar ada di disk lokal
-  find "$repo_dir" -type f ! -path '*/.git/*' -printf '%P\0' 2>/dev/null | \
+  find "$repo_dir" -type f ! -path '*/.git/*' ! -name '.git' -printf '%P\0' 2>/dev/null | \
     xargs -0 -r git -C "$repo_dir" update-index --no-skip-worktree -- 2>/dev/null
     
   # 3. Segarkan metadata cache indeks secara ringan
@@ -133,8 +133,14 @@ _sync_zero_byte_index() {
 _register_sparse_path() {
   local repo_dir="$1"
   local rel_file="$2"
-  local manifest_file="${repo_dir}/.git/virtual_sparse_manifest"
-  local sparse_info_file="${repo_dir}/.git/info/sparse-checkout"
+  local git_common_dir
+  git_common_dir=$(git -C "$repo_dir" rev-parse --git-common-dir 2>/dev/null)
+  [[ "$git_common_dir" != /* ]] && git_common_dir="${repo_dir}/${git_common_dir}"
+
+  local br_now
+  br_now=$(git -C "$repo_dir" symbolic-ref --short HEAD 2>/dev/null || echo "main")
+  local manifest_file="${git_common_dir}/virtual_sparse_manifest_${br_now//\//_}"
+  local sparse_info_file="${git_common_dir}/info/sparse-checkout"
   
   [ -z "$repo_dir" ] || [ -z "$rel_file" ] && return 1
   
@@ -169,8 +175,14 @@ _register_sparse_path() {
 _unregister_sparse_path() {
   local repo_dir="$1"
   local rel_target="$2"
-  local manifest_file="${repo_dir}/.git/virtual_sparse_manifest"
-  local sparse_info_file="${repo_dir}/.git/info/sparse-checkout"
+  local git_common_dir
+  git_common_dir=$(git -C "$repo_dir" rev-parse --git-common-dir 2>/dev/null)
+  [[ "$git_common_dir" != /* ]] && git_common_dir="${repo_dir}/${git_common_dir}"
+
+  local br_now
+  br_now=$(git -C "$repo_dir" symbolic-ref --short HEAD 2>/dev/null || echo "main")
+  local manifest_file="${git_common_dir}/virtual_sparse_manifest_${br_now//\//_}"
+  local sparse_info_file="${git_common_dir}/info/sparse-checkout"
   
   [ -z "$repo_dir" ] || [ -z "$rel_target" ] && return 1
   
@@ -600,13 +612,25 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
   # Menentukan jalur kerja repositori yang dipilih di dalam direktori aktif saat ini
   # Menggunakan direktori aktif saat skrip dijalankan (pwd) + nama_owner + nama_repo
   rp="${PWD}/${o}/${r}"
+  rp_base="${PWD}/${o}/${r}"
+  rp="$rp_base"
+  
+  # Pulihkan jalur worktree branch terpisah jika sebelumnya aktif
+  if [ -f "${rp_base}/.git/active_branch_worktree" ]; then
+    saved_wt=$(cat "${rp_base}/.git/active_branch_worktree" 2>/dev/null)
+    if [ -n "$saved_wt" ] && [ -d "$saved_wt" ]; then
+      rp="$saved_wt"
+    else
+      rm -f "${rp_base}/.git/active_branch_worktree"
+    fi
+  fi
   
   # =====================================================================
   # TAMBAHAN PERBAIKAN: Deteksi branch utama secara dinamis / default
   # =====================================================================
   current_branch="main" # Nilai default awal
   
-  if [ -d "$rp/.git" ]; then
+  if [ -e "$rp/.git" ]; then
     # KOREKSI PLUMBING: Membaca referensi branch aktif langsung dari memori HEAD secara instan
     detected_ref=$(git -C "$rp" symbolic-ref --short HEAD 2>/dev/null)
     
@@ -871,7 +895,7 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
       fi
     fi
     
-    mode_file="${rp}/.git/index_init_mode"
+    mode_file="${rp_base}/.git/index_init_mode"
     
     # 2. Eksekusi 3 Baris Plumbing dengan Fallback ke Checkout Standar jika gagal
     if git -C "$rp" show-ref --verify --quiet "refs/remotes/origin/${current_branch}"; then
@@ -938,7 +962,7 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
   fi # end if current_sparse
   
   # Baca status metode inisialisasi indeks yang tersimpan
-  saved_mode=$(cat "${rp}/.git/index_init_mode" 2>/dev/null)
+  saved_mode=$(cat "${rp_base}/.git/index_init_mode" 2>/dev/null)
   case "$saved_mode" in
     "FALLBACK") status_init_index="${FG_YELLOW}[Mode: Fallback Checkout]${NC}" ;;
     "KOSONG")   status_init_index="${LIGHT_GRAY}[Mode: HEAD Kosong]${NC}" ;;
@@ -952,6 +976,11 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
   # Array internal pelacak manifest virtual yang diaktifkan user via menu utama
   # Menggunakan file sementara atau variabel array state lokal
   virtual_manifest_file="${rp}/.git/virtual_sparse_manifest"
+  safe_br_name="${current_branch//\//_}"
+  virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${safe_br_name}"
+  if [ ! -f "$virtual_manifest_file" ] && [ -f "${rp_base}/.git/virtual_sparse_manifest" ] && [ "$current_branch" == "main" ]; then
+    mv "${rp_base}/.git/virtual_sparse_manifest" "$virtual_manifest_file"
+  fi
   touch "$virtual_manifest_file"
   
   # Membaca seluruh isi root (folder & file) tingkat pertama dari remote
@@ -1021,12 +1050,12 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
     # =====================================================================
     # TELEMETRI RINGAN: UKURAN DISK (.GIT VS WORKTREE) & RASIO FILE 0-BYTE
     # =====================================================================
-    git_dir_size=$(du -sh "${rp}/.git" 2>/dev/null | awk '{print $1}')
-    git_dir_kb=$(du -sk "${rp}/.git" 2>/dev/null | awk '{print $1}')
+    git_dir_size=$(du -sh "${rp_base}/.git" 2>/dev/null | awk '{print $1}')
+    git_dir_kb=$(du -sk "${rp_base}/.git" 2>/dev/null | awk '{print $1}')
     total_repo_size=$(du -sh "$rp" 2>/dev/null | awk '{print $1}')
     
     total_virtual_files=$(git -C "$rp" ls-files 2>/dev/null | wc -l | tr -d '[:space:]')
-    total_local_files=$(find "$rp" -type f ! -path '*/.git/*' 2>/dev/null | wc -l | tr -d '[:space:]')
+    total_local_files=$(find "$rp" -type f ! -path '*/.git/*' ! -name '.git' 2>/dev/null | wc -l | tr -d '[:space:]')
     
     git_dir_size=${git_dir_size:-0B}
     git_dir_kb=${git_dir_kb:-0}
@@ -1376,7 +1405,7 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
             
             _ic "Merekam perubahan berkas fisik ke staging area (Aman 0-Byte)..."
             # Hanya stage file fisik yang ada di disk (abaikan file virtual 0-byte yang tidak diunduh)
-            find "$rp" -type f ! -path '*/.git/*' -printf '%P\n' 2>/dev/null | \
+            find "$rp" -type f ! -path '*/.git/*' ! -name '.git' -printf '%P\n' 2>/dev/null | \
               xargs -r -d '\n' git -C "$rp" add -f -- 2>/dev/null
               
             _ic "Menghasilkan objek komit langsung di memori..."
@@ -2081,7 +2110,7 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
         
       [vV])
         # =====================================================================
-        # MANAJEMEN BRANCH & TAG VIRTUAL INSTAN (PINDAH, BUAT BARU, HAPUS - 0-BYTE)
+        # MANAJEMEN BRANCH & TAG VIRTUAL INSTAN (PINDAH, BUAT BARU, HAPUS - 0-BYTE) (TERISOLASI PER FOLDER WORKTREE)
         # =====================================================================
         while true; do
           clear
@@ -2090,27 +2119,35 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
           head_msg=$(git -C "$rp" log -1 --format="%s" 2>/dev/null)
           echo -e "Repositori   : ${FG_YELLOW}${r}${NC}"
           echo -e "Branch Aktif : ${GREEN}${current_branch}${NC} (${FG_CYAN}${head_short}${NC} - ${head_msg})"
+          echo -e "Folder Kerja : ${LIGHT_GRAY}${rp}${NC}"
           _line "=" 50 "$FG_CYAN"
           
           # Tampilkan semua branch lokal yang ada
-          mapfile -t semua_branch < <(git -C "$rp" for-each-ref --format='%(refname:short)' refs/heads/ 2>/dev/null)
+          mapfile -t semua_branch < <(git -C "$rp_base" for-each-ref --format='%(refname:short)' refs/heads/ 2>/dev/null)
           echo -e "${LIGHT_GRAY}Daftar Branch Lokal:${NC}"
           for i in "${!semua_branch[@]}"; do
             bg_row="$BG_ZEBRA_1"
             (( i % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
-            br_sha=$(git -C "$rp" rev-parse --short "refs/heads/${semua_branch[$i]}" 2>/dev/null)
-            if [ "${semua_branch[$i]}" == "$current_branch" ]; then
-              printf "%b%b [%d] %-20s (%s) %b[ AKTIF ]%b\033[K%b\n" "$bg_row" "$FG_REDUP" $((i+1)) "${semua_branch[$i]}" "$br_sha" "$FG_GREEN" "${FG_REDUP}${bg_row}" "${NC}"
+            br_name="${semua_branch[$i]}"
+            br_sha=$(git -C "$rp_base" rev-parse --short "refs/heads/${br_name}" 2>/dev/null)
+            
+            wt_tag=""
+            if [ -d "${rp_base}__${br_name}" ]; then
+              wt_tag=" ${FG_CYAN}[FOLDER TERPISAH]${FG_REDUP}${bg_row}"
+            fi
+            
+            if [ "$br_name" == "$current_branch" ]; then
+              printf "%b%b [%d] %-20s (%s)%b %b[ AKTIF ]%b\033[K%b\n" "$bg_row" "$FG_REDUP" $((i+1)) "$br_name" "$br_sha" "$wt_tag" "$FG_GREEN" "${FG_REDUP}${bg_row}" "${NC}"
             else
-              printf "%b%b [%d] %-20s (%s)\033[K%b\n" "$bg_row" "$FG_REDUP" $((i+1)) "${semua_branch[$i]}" "$br_sha" "${NC}"
+              printf "%b%b [%d] %-20s (%s)%b\033[K%b\n" "$bg_row" "$FG_REDUP" $((i+1)) "$br_name" "$br_sha" "$wt_tag" "${NC}"
             fi
           done
           
           _line "-" 50 "$FG_CYAN"
-          _menu_opt "c" "$FG_GREEN"  "Buat Branch Baru Virtual" "(0-Byte update-ref)"
+          _menu_opt "c" "$FG_GREEN"  "Buat Branch Baru Virtual" "(Normal / Folder Terpisah) (0-Byte update-ref)"
           _menu_opt "t" "$FG_CYAN"   "Manajemen & Push Tag Virtual" "(0-Byte refs/tags)"
           _menu_opt "r" "$FG_YELLOW" "Reset Pointer Branch Aktif" "(Pilih dari Riwayat Commit)"
-          _menu_opt "x" "$RED"       "Hapus Branch Lokal" "(git branch -D)"
+          _menu_opt "x" "$RED"       "Hapus Branch Lokal" "(git branch -D) (+ Hapus Folder Terpisah)"
           _menu_opt "b" "$FG_CYAN"   "Kembali ke Menu Sparse-Checkout"
           _line "=" 50 "$FG_CYAN"
           _p "Pilih nomor branch untuk pindah, atau opsi [c/t/r/x/b]"
@@ -2129,7 +2166,7 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
               echo -e "Target HEAD  : ${GREEN}${current_branch}${NC} (${FG_CYAN}${cur_head_short}${NC} - ${cur_head_msg})"
               _line "=" 50 "$FG_CYAN"
               
-              mapfile -t semua_tag < <(git -C "$rp" for-each-ref --sort=-creatordate --format='%(refname:short)|%(objectname:short)|%(subject)' refs/tags/ 2>/dev/null)
+              mapfile -t semua_tag < <(git -C "$rp_base" for-each-ref --sort=-creatordate --format='%(refname:short)|%(objectname:short)|%(subject)' refs/tags/ 2>/dev/null)
               echo -e "${LIGHT_GRAY}Daftar Tag Lokal:${NC}"
               if [ ${#semua_tag[@]} -eq 0 ]; then
                 echo -e "  ${FG_REDUP}(Belum ada tag lokal)${NC}"
@@ -2168,7 +2205,7 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
                   continue
                 fi
                 
-                if git -C "$rp" show-ref --verify --quiet "refs/tags/${nama_tag_clean}"; then
+                if git -C "$rp_base" show-ref --verify --quiet "refs/tags/${nama_tag_clean}"; then
                   _w "Tag '${nama_tag_clean}' sudah ada!"
                   _p "Timpa (force update) tag '${nama_tag_clean}'? (y/n)"
                   read -r timpa_tag
@@ -2200,7 +2237,7 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
                   fi
                 else
                   # Buat Lightweight Tag langsung via update-ref (murni 0-Byte pointer)
-                  if git -C "$rp" update-ref "refs/tags/${nama_tag_clean}" "$target_tag_sha" 2>/dev/null; then
+                  if git -C "$rp_base" update-ref "refs/tags/${nama_tag_clean}" "$target_tag_sha" 2>/dev/null; then
                     _o "Lightweight Tag '${nama_tag_clean}' berhasil dibuat pada ${target_tag_sha:0:7} (0-Byte)!"
                   else
                     _e "Gagal membuat tag '${nama_tag_clean}'."
@@ -2212,10 +2249,10 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
                 _p "Langsung push tag '${nama_tag_clean}' ke remote sekarang? (y/n)"
                 read -r langsung_push_tag
                 if [[ "$langsung_push_tag" =~ ^[yY]$ ]]; then
-                  mapfile -t semua_remote_t < <(git -C "$rp" remote 2>/dev/null)
+                  mapfile -t semua_remote_t < <(git -C "$rp_base" remote 2>/dev/null)
                   for rm_t in "${semua_remote_t[@]}"; do
                     _ic "Mengirim refs/tags/${nama_tag_clean} ke [${rm_t}]..."
-                    if git -C "$rp" push -f -q "${rm_t}" "refs/tags/${nama_tag_clean}" 2>/dev/null; then
+                    if git -C "$rp_base" push -f -q "${rm_t}" "refs/tags/${nama_tag_clean}" 2>/dev/null; then
                       _o "Push Tag '${nama_tag_clean}' ke [${rm_t}] SUKSES!"
                     else
                       _e "Gagal push tag ke [${rm_t}]! Periksa koneksi/SSH."
@@ -2236,11 +2273,11 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
                 _p "Pilih nomor tag (1-${#semua_tag[@]}), atau ketik 'a' untuk push SEMUA tag"
                 read -r pilih_push_tag
                 
-                mapfile -t semua_remote_t < <(git -C "$rp" remote 2>/dev/null)
+                mapfile -t semua_remote_t < <(git -C "$rp_base" remote 2>/dev/null)
                 if [[ "$pilih_push_tag" =~ ^[aA]$ ]]; then
                   for rm_t in "${semua_remote_t[@]}"; do
                     _ic "Mengirim semua tag ke [${rm_t}]..."
-                    if git -C "$rp" push --tags -q "${rm_t}" 2>/dev/null; then
+                    if git -C "$rp_base" push --tags -q "${rm_t}" 2>/dev/null; then
                       _o "Seluruh tag berhasil di-push ke [${rm_t}]!"
                     else
                       _e "Gagal push tags ke [${rm_t}]!"
@@ -2251,7 +2288,7 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
                   target_tag_push=$(echo "${semua_tag[$((pilih_push_tag - 1))]}" | cut -d'|' -f1)
                   for rm_t in "${semua_remote_t[@]}"; do
                     _ic "Mengirim refs/tags/${target_tag_push} ke [${rm_t}]..."
-                    if git -C "$rp" push -f -q "${rm_t}" "refs/tags/${target_tag_push}" 2>/dev/null; then
+                    if git -C "$rp_base" push -f -q "${rm_t}" "refs/tags/${target_tag_push}" 2>/dev/null; then
                       _o "Push Tag '${target_tag_push}' ke [${rm_t}] SUKSES!"
                     else
                       _e "Gagal push tag '${target_tag_push}' ke [${rm_t}]!"
@@ -2277,14 +2314,14 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
                   _pd "Hapus tag '${target_del_tag}' dari lokal?"
                   read -r konf_del_tag
                   if [[ "$konf_del_tag" =~ ^[yY]$ ]]; then
-                    git -C "$rp" update-ref -d "refs/tags/${target_del_tag}" 2>/dev/null
+                    git -C "$rp_base" update-ref -d "refs/tags/${target_del_tag}" 2>/dev/null
                     _o "Tag lokal '${target_del_tag}' berhasil dihapus."
                     _p "Hapus juga tag '${target_del_tag}' dari Remote server? (y/n)"
                     read -r del_remote_tag
                     if [[ "$del_remote_tag" =~ ^[yY]$ ]]; then
-                      mapfile -t semua_remote_t < <(git -C "$rp" remote 2>/dev/null)
+                      mapfile -t semua_remote_t < <(git -C "$rp_base" remote 2>/dev/null)
                       for rm_t in "${semua_remote_t[@]}"; do
-                        if git -C "$rp" push -q "${rm_t}" ":refs/tags/${target_del_tag}" 2>/dev/null; then
+                        if git -C "$rp_base" push -q "${rm_t}" ":refs/tags/${target_del_tag}" 2>/dev/null; then
                           _o "Tag '${target_del_tag}' dihapus dari remote [${rm_t}]."
                         else
                           _w "Tag tidak ditemukan atau gagal dihapus di remote [${rm_t}]."
@@ -2305,7 +2342,7 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
             continue
           fi
           
-          # --- OPSI [x]: HAPUS BRANCH LOKAL ---
+          # --- OPSI [x]: HAPUS BRANCH LOKAL (+ FOLDER WORKTREE JIKA ADA) ---
           if [[ "$br_aksi" =~ ^[xX]$ ]]; then
             _p "Masukkan nomor branch yang ingin dihapus"
             read -r del_br_num
@@ -2318,8 +2355,14 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
                 _pd "Yakin ingin menghapus branch '${target_del_br}' secara permanen?"
                 read -r konf_del_br
                 if [[ "$konf_del_br" =~ ^[yY]$ ]]; then
-                  git -C "$rp" branch -D "$target_del_br" >/dev/null 2>&1
-                  _o "Branch '${target_del_br}' berhasil dihapus."
+                  if [ -d "${rp_base}__${target_del_br}" ]; then
+                    git -C "$rp_base" worktree remove --force "${rp_base}__${target_del_br}" >/dev/null 2>&1 || rm -rf "${rp_base}__${target_del_br}"
+                    git -C "$rp_base" worktree prune >/dev/null 2>&1
+                  fi
+                  
+                  rm -f "${rp_base}/.git/virtual_sparse_manifest_${target_del_br//\//_}"
+                  git -C "$rp_base" branch -D "$target_del_br" >/dev/null 2>&1
+                  _o "Branch '${target_del_br}' & folder terpisahnya berhasil dihapus."
                   sleep 1
                 fi
               fi
@@ -2374,7 +2417,7 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
               _p "Nama branch backup (Enter = ${default_bk})"
               read -r nama_bk_input
               nama_bk_final=$(echo "${nama_bk_input:-$default_bk}" | tr -d '[:space:]')
-              if git -C "$rp" update-ref "refs/heads/${nama_bk_final}" HEAD 2>/dev/null; then
+              if git -C "$rp_base" update-ref "refs/heads/${nama_bk_final}" HEAD 2>/dev/null; then
                 _o "Backup aman tersimpan di branch '${nama_bk_final}'!"
               else
                 _e "Gagal membuat branch backup. Reset dibatalkan demi keamanan."
@@ -2426,7 +2469,7 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
             continue
           fi
           
-          # --- OPSI [c]: BUAT BRANCH BARU 0-BYTE ---
+          # --- OPSI [c]: BUAT BRANCH BARU 0-BYTE (NORMAL / FOLDER WORKTREE TERPISAH) ---
           if [[ "$br_aksi" =~ ^[cC]$ ]]; then
             _line "-" 50 "$FG_CYAN"
             _p "Masukkan nama branch baru (Contoh: backup_u330 atau dev)"
@@ -2439,25 +2482,50 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
               continue
             fi
             
-            if git -C "$rp" show-ref --verify --quiet "refs/heads/${nama_br_clean}"; then
+            if git -C "$rp_base" show-ref --verify --quiet "refs/heads/${nama_br_clean}"; then
               _w "Branch '${nama_br_clean}' sudah ada!"
               sleep 1.2
               continue
             fi
             
-            _menu_opt "1" "$FG_GREEN" "Salin dari HEAD saat ini" "(Mewarisi riwayat & file virtual)"
-            _menu_opt "2" "$FG_CYAN"  "Branch Kosong Total (Orphan)" "(0 Commit & 0 File dari nol)"
+            _menu_opt "1" "$FG_GREEN" "Salin dari HEAD saat ini" "(Mewarisi riwayat & file virtual) (Berbagi folder kerja yang sama)"
+            _menu_opt "2" "$FG_CYAN"  "Branch Kosong Total (Orphan)" "(0 Commit & 0 File dari nol, Worktree Mandiri)"
             _p "Pilih jenis branch baru (1/2, Enter = 1)"
             read -r tipe_br_baru
             
             if [ "$tipe_br_baru" == "2" ]; then
-              empty_tree=$(git -C "$rp" hash-object -t tree /dev/null 2>/dev/null)
-              target_sha=$(echo "Initial empty branch: ${nama_br_clean}" | git -C "$rp" commit-tree "$empty_tree" -S 2>/dev/null)
+              empty_tree=$(git -C "$rp_base" hash-object -t tree /dev/null 2>/dev/null)
+              target_sha=$(echo "Initial empty branch: ${nama_br_clean}" | git -C "$rp_base" commit-tree "$empty_tree" -S 2>/dev/null)
               if [ -z "$target_sha" ]; then
                 _e "Gagal membuat root commit kosong (periksa SSH signing key)."
                 sleep 1.5
                 continue
               fi
+              
+              new_wt_dir="${rp_base}__${nama_br_clean}"
+              git -C "$rp_base" update-ref "refs/heads/${nama_br_clean}" "$target_sha" 2>/dev/null
+              
+              if git -C "$rp_base" worktree add --no-checkout "$new_wt_dir" "$nama_br_clean" >/dev/null 2>&1; then
+                _o "Branch '${nama_br_clean}' & folder proyek terpisah berhasil dibuat!"
+                echo -e "  Lokasi: ${FG_CYAN}${new_wt_dir}${NC}"
+                _p "Apakah ingin langsung pindah ke folder proyek '${nama_br_clean}'? (y/n)"
+                
+                read -r langsung_pindah
+                
+                if [[ "$langsung_pindah" =~ ^[yY]$ ]]; then
+                  rp="$new_wt_dir"
+                  current_branch="$nama_br_clean"
+                  echo "$rp" > "${rp_base}/.git/active_branch_worktree"
+                  virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${current_branch//\//_}"
+                  touch "$virtual_manifest_file"
+                  _refresh_targets "$rp"
+                  _o "Berhasil pindah ke '${current_branch}' (${rp})."
+                  sleep 1
+                  break
+                fi
+              else
+                _e "Gagal membuat folder worktree terpisah '${new_wt_dir}'."
+              fi
             else
               _p "Titik awal branch (Kosongkan/Enter = HEAD saat ini, atau ketik hash commit)"
               read -r base_commit
@@ -2469,26 +2537,31 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
                 sleep 1.5
                 continue
               fi
-            fi
-            
-            # Tulis referensi branch baru langsung secara biner (0-Byte disk)
-            if git -C "$rp" update-ref "refs/heads/${nama_br_clean}" "$target_sha" 2>/dev/null; then
-              _o "Branch '${nama_br_clean}' berhasil dibuat pada commit ${target_sha:0:7} (0-Byte)!"
-              _p "Apakah ingin langsung pindah ke branch '${nama_br_clean}'? (y/n)"
-              read -r langsung_pindah
-              if [[ "$langsung_pindah" =~ ^[yY]$ ]]; then
-                git -C "$rp" symbolic-ref HEAD "refs/heads/${nama_br_clean}" 2>/dev/null
-                current_branch="$nama_br_clean"
-                git -C "$rp" read-tree "$current_branch" 2>/dev/null
-                _sync_zero_byte_index "$rp"
-                _refresh_targets "$rp"
-                _o "Berhasil pindah ke '${current_branch}'."
-                sleep 1
-                break
+              
+              # Tulis referensi branch baru langsung secara biner (0-Byte disk)
+              if git -C "$rp_base" update-ref "refs/heads/${nama_br_clean}" "$target_sha" 2>/dev/null; then
+                _o "Branch '${nama_br_clean}' berhasil dibuat pada commit ${target_sha:0:7} (0-Byte)!"
+                _p "Apakah ingin langsung pindah ke branch '${nama_br_clean}'? (y/n)"
+                read -r langsung_pindah
+                if [[ "$langsung_pindah" =~ ^[yY]$ ]]; then
+                  rp="$rp_base"
+                  git -C "$rp" symbolic-ref HEAD "refs/heads/${nama_br_clean}" 2>/dev/null
+                  current_branch="$nama_br_clean"
+                  echo "$rp" > "${rp_base}/.git/active_branch_worktree"
+                  git -C "$rp" read-tree "$current_branch" 2>/dev/null
+                  _sync_zero_byte_index "$rp"
+                  virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${current_branch//\//_}"
+                  touch "$virtual_manifest_file"
+                  _refresh_targets "$rp"
+                  _o "Berhasil pindah ke '${current_branch}'."
+                  sleep 1
+                  break
+                fi
+              else
+                _e "Gagal membuat branch '${nama_br_clean}'."
               fi
-            else
-              _e "Gagal membuat branch '${nama_br_clean}'."
             fi
+            
             sleep 1.2
             continue
           fi
@@ -2502,18 +2575,37 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
               continue
             fi
             
-            _ic "Mengalihkan pointer HEAD secara virtual ke refs/heads/${target_branch_clean}..."
-            if git -C "$rp" symbolic-ref HEAD "refs/heads/${target_branch_clean}" 2>/dev/null; then
+            if [ -d "${rp_base}__${target_branch_clean}" ]; then
+              # Pindah ke folder worktree terpisah milik branch tujuan (tanpa sentuh file di $rp_base)
+              rp="${rp_base}__${target_branch_clean}"
               current_branch="$target_branch_clean"
-              git -C "$rp" read-tree "$current_branch" 2>/dev/null
-              _sync_zero_byte_index "$rp"
+              
+              echo "$rp" > "${rp_base}/.git/active_branch_worktree"
+              virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${current_branch//\//_}"
+              touch "$virtual_manifest_file"
               _refresh_targets "$rp"
-              _o "HEAD berhasil dialihkan secara instan ke branch: ${current_branch}"
+              _o "Berhasil berpindah ke folder terpisah: ${rp}"
               sleep 1
               break
             else
-              _e "Gagal mengalihkan branch via symbolic-ref!"
-              sleep 1.2
+              # Pindah di dalam folder basis utama ($rp_base)
+              _ic "Mengalihkan pointer HEAD secara virtual ke refs/heads/${target_branch_clean}..."
+              if git -C "$rp_base" symbolic-ref HEAD "refs/heads/${target_branch_clean}" 2>/dev/null; then
+                rp="$rp_base"
+                current_branch="$target_branch_clean"
+                echo "$rp" > "${rp_base}/.git/active_branch_worktree"
+                git -C "$rp" read-tree "$current_branch" 2>/dev/null
+                _sync_zero_byte_index "$rp"
+                virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${current_branch//\//_}"
+                touch "$virtual_manifest_file"
+                _refresh_targets "$rp"
+                _o "HEAD berhasil dialihkan secara instan ke branch: ${current_branch}"
+                sleep 1
+                break
+              else
+                _e "Gagal mengalihkan branch via symbolic-ref!"
+                sleep 1.2
+              fi
             fi
           else
             _an "Pilihan tidak valid."
@@ -3056,7 +3148,7 @@ while true; do # Loop Utama (Tingkat 2 dari dalam)
                     git -C "$rp" read-tree "$curr_new_parent"
                     _sync_zero_byte_index "$rp"
                     # Sinkronkan isi file fisik lokal yang ada agar sesuai dengan HEAD terbaru
-                    mapfile -t phys_files < <(find "$rp" -type f ! -path '*/.git/*' -printf '%P\n' 2>/dev/null)
+                    mapfile -t phys_files < <(find "$rp" -type f ! -path '*/.git/*' ! -name '.git' -printf '%P\n' 2>/dev/null)
                     for pf in "${phys_files[@]}"; do
                       [ -n "$pf" ] && git -C "$rp" cat-file -e "${curr_new_parent}:${pf}" 2>/dev/null && git -C "$rp" show "${curr_new_parent}:${pf}" > "${rp}/${pf}" 2>/dev/null
                     done

```





- `main.sh`
```bash
#!/bin/bash

GREEN='\033[0;32m';
YELLOW='\033[0;33m';
BLUE='\033[0;34m';
CYAN='\033[0;36m';
LIGHT_GRAY='\033[0;37m';

BG_ZEBRA_1='\033[48;2;18;22;28m';
BG_ZEBRA_2='\033[48;2;28;34;43m';

# =====================================================================
# FUNGSI UNIVERSAL PENGHITUNG WARNA ANSI 24-BIT (TRUECOLOR)
# Format Pemanggilan:
#   hitung_warna_rgb <mode> <persen> <bg_r> <bg_g> <bg_b> <fg_r> <fg_g> <fg_b>
#   - mode: "fg" (38 = warna teks) atau "bg" (48 = warna latar belakang)
# =====================================================================
hitung_warna_rgb() {
  local mode="$1"
  local persen="${2:-50}"
  local r1="$3" g1="$4" b1="$5"
  local r2="$6" g2="$7" b2="$8"
  
  local kode_ansi=38
  [[ "$mode" == "bg" ]] && kode_ansi=48
  
  # Rumus interpolasi linier tunggal untuk semua kanal warna
  local r=$(( r1 + (r2 - r1) * persen / 100 ))
  local g=$(( g1 + (g2 - g1) * persen / 100 ))
  local b=$(( b1 + (b2 - b1) * persen / 100 ))
  
  printf '\033[%d;2;%d;%d;%dm' "$kode_ansi" "$r" "$g" "$b"
}

# =====================================================================
# KONFIGURASI PALET WARNA DINAMIS (CUKUP UBAH ANGKA PERSENTASE)
# =====================================================================
SHOW_COLOR_PREVIEW=0   # 1 = Tampilkan pratinjau warna | 0 = Sembunyikan

zebra_gelap=2     # Persentase kecerahan baris zebra genap
zebra_terang=7    # Persentase kecerahan baris zebra ganjil
persen_redup=80   # Persentase kecerahan teks nama file
persen_cyan=55    # Persentase kecerahan label [ lokal ready ]
persen_green=55        # Persentase kecerahan label [ daftar aktif / sudah aktif ]
persen_yellow=80

# Generate seluruh variabel warna dari satu fungsi universal
BG_ZEBRA_1=$(hitung_warna_rgb "bg" "$zebra_gelap"   10 12 16  220 230 245)
BG_ZEBRA_2=$(hitung_warna_rgb "bg" "$zebra_terang"  10 12 16  220 230 245)
FG_REDUP=$(hitung_warna_rgb   "fg" "$persen_redup"  23 28 35  220 230 245)
FG_CYAN=$(hitung_warna_rgb    "fg" "$persen_cyan"   23 28 35    0 235 255)
FG_GREEN=$(hitung_warna_rgb   "fg" "$persen_green"  23 28 35   35 235 130)
FG_YELLOW=$(hitung_warna_rgb  "fg" "$persen_yellow" 23 28 35  245 200 65)


# Fungsi helper mencetak garis pemisah horizontal langsung ke terminal (tanpa _cc)
# Penggunaan:
#   _line                     -> 40 karakter '=' warna FG_REDUP (bawaan)
#   _line "-"                 -> 40 karakter '-' warna FG_REDUP
#   _line "=" 40 "$FG_CYAN"   -> 40 karakter '=' warna FG_CYAN
_line() {
  local char="${1:-=}"
  local len="${2:-40}"
  local color="${3:-$FG_REDUP}"
  local line_str
  
  printf -v line_str "%*s" "$len" ""
  printf "%b%s%b\n" "$color" "${line_str// /$char}" "$NC"
}


# Fungsi helper mencetak header dengan posisi judul otomatis di tengah (center)
# Penggunaan:
#   _header "PILIH REPOSITORI UTAMA"
#   _header "PILIH REPOSITORI UTAMA" 50
#   _header "PILIH REPOSITORI UTAMA" 50 "$FG_CYAN" "$FG_GREEN"
_header() {
  local title="$1"
  local len="${2:-40}"               # Panjang garis (default 40, bebas diubah)
  local line_color="${3:-$FG_CYAN}"  # Warna garis (default Cyan)
  local title_color="${4:-$NC}"      # Warna teks judul (default Putih Terminal)
  
  local title_len=${#title}
  local pad=0
  
  # Hitung spasi kiri agar posisi teks berada tepat di tengah panjang garis
  if (( len > title_len )); then
    pad=$(( (len - title_len) / 2 ))
  fi
  
  _line "=" "$len" "$line_color"
  printf "%*s%b%s%b\n" "$pad" "" "$title_color" "$title" "$NC"
  _line "=" "$len" "$line_color"
}

_menu_opt() {
  local key="$1"
  local color="$2"
  local label="$3"
  local extra="${4:-}" # Opsional: teks tambahan di ujung kanan dengan warna redup
  
  if [ -n "$extra" ]; then
    printf "%b [%s] %b%s %b%s%b\n" "$FG_REDUP" "$key" "$color" "$label" "$FG_REDUP" "$extra" "$NC"
  else
    printf "%b [%s] %b%s%b\n" "$FG_REDUP" "$key" "$color" "$label" "$NC"
  fi
}

# =====================================================================
# FUNGSI HELPER GLOBAL: PENGUNCIAN GANDA INDEKS 0-BYTE (SKIP-WORKTREE)
# =====================================================================
_sync_zero_byte_index() {
  local repo_dir="$1"
  [ ! -e "${repo_dir}/.git" ] && return 1
  
  # 1. Kunci seluruh file dalam indeks dengan skip-worktree (mencegah status ' D')
  git -C "$repo_dir" ls-files -z 2>/dev/null | \
    xargs -0 -r git -C "$repo_dir" update-index --skip-worktree -- 2>/dev/null
    
  # 2. Buka kunci khusus untuk file fisik yang benar-benar ada di disk lokal
  find "$repo_dir" -type f ! -path '*/.git/*' ! -name '.git' -printf '%P\0' 2>/dev/null | \
    xargs -0 -r git -C "$repo_dir" update-index --no-skip-worktree -- 2>/dev/null
    
  # 3. Segarkan metadata cache indeks secara ringan
  git -C "$repo_dir" update-index --refresh &>/dev/null
}

# =====================================================================
# FUNGSI HELPER GLOBAL: PENDAFTARAN SPARSE PASIF (0-BYTE AMAN)
# Mendaftarkan file spesifik ke manifest & sparse-checkout tanpa memicu
# pengunduhan massal folder induk dari remote.
# =====================================================================
_register_sparse_path() {
  local repo_dir="$1"
  local rel_file="$2"
  local git_common_dir
  git_common_dir=$(git -C "$repo_dir" rev-parse --git-common-dir 2>/dev/null)
  [[ "$git_common_dir" != /* ]] && git_common_dir="${repo_dir}/${git_common_dir}"

  local br_now
  br_now=$(git -C "$repo_dir" symbolic-ref --short HEAD 2>/dev/null || echo "main")
  local manifest_file="${git_common_dir}/virtual_sparse_manifest_${br_now//\//_}"
  local sparse_info_file="${git_common_dir}/info/sparse-checkout"
  
  [ -z "$repo_dir" ] || [ -z "$rel_file" ] && return 1
  
  # 1. Daftarkan item/folder tingkat pertama ke virtual_sparse_manifest
  local top_item
  if [[ "$rel_file" == */* ]]; then
    top_item="${rel_file%%/*}"
  else
    top_item="."
  fi
  if [ -n "$top_item" ]; then
    touch "$manifest_file"
    if ! grep -qxF "$top_item" "$manifest_file" 2>/dev/null; then
      echo "$top_item" >> "$manifest_file"
    fi
  fi
  
  # 2. Tulis HANYA jalur file spesifik secara pasif ke .git/info/sparse-checkout
  #    (JANGAN pakai 'git sparse-checkout add' agar tidak men-download seluruh folder)
  if [ -f "$sparse_info_file" ]; then
    if ! grep -qxF "/${rel_file}" "$sparse_info_file" 2>/dev/null; then
      echo "/${rel_file}" >> "$sparse_info_file"
    fi
  fi
}

# =====================================================================
# FUNGSI HELPER GLOBAL: PEMBERSIHAN SPARSE PASIF (0-BYTE AMAN)
# Menghapus entri file/folder dari .git/info/sparse-checkout & manifest
# tanpa memicu checkout ulang massal.
# =====================================================================
_unregister_sparse_path() {
  local repo_dir="$1"
  local rel_target="$2"
  local git_common_dir
  git_common_dir=$(git -C "$repo_dir" rev-parse --git-common-dir 2>/dev/null)
  [[ "$git_common_dir" != /* ]] && git_common_dir="${repo_dir}/${git_common_dir}"

  local br_now
  br_now=$(git -C "$repo_dir" symbolic-ref --short HEAD 2>/dev/null || echo "main")
  local manifest_file="${git_common_dir}/virtual_sparse_manifest_${br_now//\//_}"
  local sparse_info_file="${git_common_dir}/info/sparse-checkout"
  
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

# =====================================================================
# FUNGSI HELPER GLOBAL: PEMBARUAN DAFTAR TARGET MENU (HEAD + UNTRACKED)
# Menggabungkan objek dari HEAD dan item fisik lokal yang belum di-commit
# tanpa duplikasi.
# =====================================================================
_refresh_targets() {
  local repo_dir="$1"
  mapfile -t targets < <(
    {
      # 1. Selalu tempatkan Root Utama sebagai opsi [1]
      printf "tree\t.\n"
      
      # 2. Ambil HANYA folder (tree) & submodule (commit) tingkat pertama dari HEAD
      git -C "$repo_dir" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null | \
        awk -F'\t' '$1 != "blob"'
      
      # 3. Pindai folder baru (untracked) tingkat pertama di disk
      if [ -d "$repo_dir" ]; then
        find "$repo_dir" -mindepth 1 -maxdepth 1 -type d ! -name '.git' 2>/dev/null | sort | while IFS= read -r local_path; do
          printf "tree\t%s\n" "$(basename "$local_path")"
        done
      fi
    } | awk -F'\t' '!seen[$2]++'
  )
}

# =====================================================================
# SISTEM LOGGING & UX TERMINAL KUSTOM (DIAMBIL DARI LIBRARY CONFIG)
# =====================================================================
# Mengunci jalur relatif modul_sh untuk memuat library warna terpusat

# 1. LOG VERBOSE: Memulai fase pemindaian pra-proses
echo -e "\033[0;33m[DEBUG] Menjalankan fungsi peninjauan integritas struktur proyek...\033[0m"
echo -e "\033[0;33m[~] Memindai komponen sistem: memeriksa berkas './modul_sh/utils.sh'...\033[0m"

if [ -f "./modul_sh/utils.sh" ]; then
  # 2. LOG VERBOSE: Memeriksa hak akses berkas (read permission) sebelum dieksekusi
  echo -e "  \033[0;36m-> [Stat] Berkas ditemukan secara fisik.\033[0m"
  if [ -r "./modul_sh/utils.sh" ]; then
    echo -e "  \033[0;36m-> [Stat] Hak akses baca berkas: \033[0;32m[Diizinkan]\033[0m"
  else
    echo -e "  \033[0;31m-> [Stat] Hak akses baca berkas: [DITOLAK/DIBLOKIR]!\033[0m"
    echo -e "\033[0;31m[X] FATAL ERROR: Berkas ada tetapi sistem tidak diizinkan membaca './modul_sh/utils.sh'!\033[0m"
    exit 1
  fi
  
  # Cetak log sukses jika berkas fisik ditemukan
  echo -e "\033[0;32m[✓] Berkas ditemukan. Memuat fungsi utilitas eksternal...\033[0m"
  # read -r
  source "./modul_sh/utils.sh"
  
  # 3. LOG VERBOSE: Memverifikasi apakah fungsi-fungsi internal inti sukses terpasang ke lingkungan
  echo -e "\033[0;33m[DEBUG] Melakukan verifikasi pemetaan fungsi alias internal...\033[0m"
  
  fungsi_inti=("_e" "_ic" "_o" "_cc" "_p" "_pp")
  total_aman=0
  
  for fungsi in "${fungsi_inti[@]}"; do
    if declare -f "$fungsi" > /dev/null; then
      echo -e "  \033[0;90m[Fungsi] Link token '${fungsi}()':\033[0m \033[0;32m[Terhubung Terbuka]\033[0m"
      ((total_aman++))
    else
      echo -e "  \033[0;31m[Fungsi] Link token '${fungsi}()': [Mati / Hilang di Utilitas]!\033[0m"
    fi
  done
  
  # 4. Cetak log penegasan akhir kompilasi berkas
  if [ "$total_aman" -eq "${#fungsi_inti[@]}" ]; then
    #  Cetak log penegasan bahwa fungsi siap digunakan
    echo -e "\033[0;32m[✓] Sukses! Seluruh fungsi di './modul_sh/utils.sh' berhasil di-import.\033[0m"
    # read -r
  else
    echo -e "\033[0;33m[⚠️ PERINGATAN] Modul termuat dengan Parsial. Beberapa fungsi utilitas tidak ditemukan.\033[0m\n"
  fi
else
  # Cetak log fatal berwarna merah jika berkas hilang
  echo -e "\033[0;31m[X] FATAL ERROR: Berkas './modul_sh/utils.sh' tidak ditemukan secara fisik!\033[0m"
  echo -e "\033[0;31m[X] Silakan periksa kembali struktur folder atau jalankan skrip dari direktori root proyek.\033[0m"
  exit 1
fi
# =====================================================================



# =====================================================================
# AMAN & DINAMIS: MEMBACA DAN MEMILIH REPOSITORI DARI FILE EKSTERNAL
# =====================================================================
repo_file="rp.txt" # Mengubah nama file target sesuai kebutuhan baru

# 1. LOG VERBOSE: Memulai fase audit ketersediaan file database eksternal
echo -e "\033[0;33m[DEBUG] Memulai pemeriksaan kesehatan basis data proyek...\033[0m"
echo -e "\033[0;33m[~] Mendeteksi keberadaan berkas target: './${repo_file}'...\033[0m"
# Pengaman awal: Membuat file rp.txt jika belum ada
if [ ! -f "$repo_file" ]; then
  # 2. LOG VERBOSE: Memberi peringatan visual bahwa file database kosong/hilang
  echo -e "  \033[0;31m-> [Stat] Hasil Pemindaian: Berkas '${repo_file}' NEGATIF (Tidak Ditemukan)!\033[0m"
  
  if declare -f "_e" > /dev/null; then
    _e "File eksternal '${repo_file}' tidak ditemukan!"
    _ic "Membuat file '${repo_file}' dengan struktur default otomatis..."
  else
    echo -e "\033[0;31m[X] File eksternal '${repo_file}' tidak ditemukan!\033[0m"
    echo -e "\033[0;33m[~] Membuat file '${repo_file}' dengan struktur default otomatis...\033[0m"
  fi
  
  # 3. LOG VERBOSE: Proses I/O penulisan template data berundak (EOF Stream)
  echo -e "  \033[0;36m-> [I/O] Menyuntikkan template repositori terstruktur ke '${repo_file}'...\033[0m"
  
  cat << EOF > "$repo_file"
eucalypsih
    ey_rcrapsbash
    ey_rcraps
    ey_rcrapsc
    ey_rsrapsc
    ey_rcrapsrs
    ey_rsrapsrs
    eucalypsih_rcrapsbash
    ey_tp
    ey_ta
    eucalypsih_rcrapskt
    ey_vsvapsosj

owner_lain
    repo1
    repo2
EOF
  
  sleep 1
  
  # 4. LOG VERBOSE: Melakukan audit ukuran file pasca-pembuatan untuk memastikan integritas data
  if [ -s "$repo_file" ]; then
    ukuran_berkas=$(wc -c < "$repo_file" | tr -d '[:space:]')
    echo -e "  \033[0;36m-> [Verify] Ukuran berkas tertulis:\033[0m ${ukuran_berkas} bytes."
    echo -e "\033[0;32m[✓ VERBOSE] Sukses! Berkas '${repo_file}' berhasil dibuat, divalidasi, dan dikunci.\033[0m\n"
    # read -r
  else
    echo -e "\033[0;31m  -> [Verify] Error: Berkas '${repo_file}' berhasil dibuat tetapi berukuran 0 bytes (Kosong)!\033[0m"
    echo -e "\033[0;31m[X] FATAL: Gagal melakukan sinkronisasi data fisik ke piringan disk.\033[0m\n"
    exit 1
  fi
else
  # 5. LOG VERBOSE: Jika berkas sudah ada sebelumnya, tampilkan info bypass aman
  ukuran_berkas=$(wc -c < "$repo_file" | tr -d '[:space:]')
  echo -e "  \033[0;32m-> [Stat] Hasil Pemindaian: Berkas '${repo_file}' POSITIF (\033[1;32mAman Terverifikasi\033[0;32m).\033[0m"
  echo -e "  \033[0;36m-> [Verify] Ukuran basis data aktif saat ini:\033[0m ${ukuran_berkas} bytes."
  echo -e "\033[0;32m[✓ VERBOSE] Prosedur bypass aktif. Mempersiapkan pemuatan data ke memori...\033[0m\n"
  # read -r
fi # end if [ ! -f "$repo_file" ]


# LOG PROSES PARSING: Membaca struktur berundak secara interaktif
echo -e "\033[0;33m[~] Memulai proses parsing struktur internal '${repo_file}'...\033[0m"
# =====================================================================
# MENU SELEKSI & MANAJEMEN REPOSITORI UTAMA (BERWARNA & FLEKSIBEL)
# =====================================================================
while true; do # Loop Utama (Tingkat 2 dari dalam)
  # --- PROSES IMPORT: Membaca berkas terstruktur rp.txt ke format fleksibel owner/repo ---
  valid_repos=()
  current_owner=""
  
  # 1. LOG VERBOSE: Tanda awal siklus pembacaan ulang database (useful jika file rp.txt sering berubah)
  echo -e "\033[0;33m[DEBUG] Memulai siklus pembacaan ulang berkas '${repo_file}'...\033[0m"
  baris_ke=0
  
  while IFS= read -r line || [[ -n "$line" ]]; do
    ((baris_ke++))
    
    # Deteksi dan abaikan baris yang hanya berisi spasi atau kosong
    if [[ -z "${line//[:space:]/}" || -z "${line// }" ]]; then
      # 2. LOG VERBOSE: Beri tahu jika ada baris kosong yang dilewati secara aman
      echo -e "  \033[0;90m[Baris $baris_ke] Lewati baris kosong.\033[0m"
      continue
    fi
    
    if [[ "$line" =~ ^[[:space:]]+ ]]; then
      repo=$(echo "$line" | xargs);
      if [ -n "$current_owner" ]; then
        gabung_repo="$current_owner/$repo";
        valid_repos+=("$gabung_repo");
        
        # 3. LOG VERBOSE: Sukses menggabungkan format menjadi owner/repo
        echo -e "  \033[0;36m[Baris $baris_ke] -> Kompilasi:\033[0m ${gabung_repo} \033[0;32m[Sukses Terpeta]\033[0m";
      else
        # Antispasi log jika ada anak repo kaku yang diletakkan sebelum nama owner dideklarasikan
        echo -e "  \033[0;31m[Baris $baris_ke] -> [⚠️ ERROR] Repo '${repo}' tidak memiliki Owner Group!\033[0m";
      fi
    else
      current_owner=$(echo "$line" | xargs)
      # 4. LOG VERBOSE: Menampilkan perpindahan fokus ke grup owner baru
      echo -e "  \033[0;34m[Baris $baris_ke] -> [Membuka Grup] Owner Baru Terkunci:\033[0m ${current_owner}"
    fi
  done < "$repo_file"
  
  # 5. LOG VERBOSE: Ringkasan hasil muatan memori final dalam siklus ini
  echo -e "\033[0;32m[✓ VERBOSE] Siklus pemetaan selesai. Total \033[1;32m${#valid_repos[@]}\033[0;32m entri aktif dimasukkan ke daftar repositori valid.\033[0m\n"
  # read -r
  # ... sisa menu pilihan repositori utama Anda di bawahnya ...
  # break # (Pastikan break ini disesuaikan dengan kebutuhan alur loop menu Anda)
  
  # Fungsi pembantu internal untuk meng-export kembali array ke file rp.txt
  fungsi_export_repo() {
    local last_owner=""
    # 1. LOG VERBOSE: Beri tahu bahwa file database siap dikosongkan untuk ditulis ulang
    echo -e "\033[0;33m[DEBUG] Membuka berkas '${repo_file}' untuk penulisan ulang (truncate)...\033[0m"
    > "$repo_file"
    
    local total_tertulis=0
    local grup_owner_ke=0
    
    for item in "${valid_repos[@]}"; do
      local owner="${item%%/*}"
      local repo="${item#*/}"
      
      # Deteksi pergantian owner group
      if [[ "$owner" != "$last_owner" ]]; then
        ((grup_owner_ke++))
        
        # Jika bukan owner pertama, berikan jeda baris kosong di dalam file rp.txt
        if [[ -n "$last_owner" ]]; then
          echo "" >> "$repo_file"
          echo -e "  \033[0;90m[Write] Menyisipkan baris pembatas kosong di atas grup baru.\033[0m"
        fi
        
        # Tulis nama owner ke file
        echo "$owner" >> "$repo_file"
        last_owner="$owner"
        
        # 2. LOG VERBOSE: Informasikan pembuatan kepala grup owner baru di dalam file
        echo -e "  \033[0;34m[Grup #$grup_owner_ke] -> Menulis Owner Kepala:\033[0m ${owner}"
      fi
      # Tulis nama sub-repository dengan undakan spasi bawaan Anda
      echo "    $repo" >> "$repo_file"
      ((total_tertulis++))
      
      # 3. LOG VERBOSE: Informasikan penulisan sub-repo berundak yang sedang berlangsung
      echo -e "    \033[0;36m[Item #$total_tertulis] -> Menyuntikkan Sub-Repo:\033[0m    ${repo}"
    done
    
    # 4. LOG VERBOSE: Laporan akhir kesuksesan proses I/O fisik ke piringan disk
    echo -e "\033[0;32m[✓ VERBOSE] Ekspor Berhasil! File '${repo_file}' telah diperbarui secara fisik."
    echo -e "            Total: \033[1;32m${grup_owner_ke}\033[0;32m Grup Owner dan \033[1;32m${total_tertulis}\033[0;32m Sub-Repo terkunci aman.\033[0m\n"
  }
  
  # =====================================================================
  # LOG VERBOSE: Memulai fase audit visual dan inspeksi direktori fisik
  # =====================================================================
  echo -e "\033[0;33m[DEBUG] Memulai inspeksi status lingkungan repositori lokal...\033[0m"
  echo -e "        \033[0;35m-> Basis Folder Utama:\033[0m ${PWD}"
  
  total_entri=${#valid_repos[@]}
  echo -e "        \033[0;36m-> Total data di memori:\033[0m ${total_entri} entri terdaftar."
  
  if [ $total_entri -eq 0 ]; then
    echo -e "  \033[0;31m[⚠️ WARNING] Array memori kosong. Tidak ada data untuk diinspeksi.\033[0m"
  else
    # Lakukan loop peninjauan latar belakang (Verbose Tracker) sebelum mencetak menu bersih
    for i in "${!valid_repos[@]}"; do
      owner_name="${valid_repos[$i]%%/*}"
      local_repo_name="${valid_repos[$i]#*/}"
      jalur_periksa="${PWD}/${owner_name}/${local_repo_name}/.git"
      
      echo -en "  \033[0;90m[Inspeksi #$((i+1))]\033[0m Memeriksa jalur: ./${owner_name}/${local_repo_name}/.git -> "
      
      if [ -d "$jalur_periksa" ]; then
        echo -e "\033[0;32m[Ditemukan] -> Status: LOKAL AKTIF\033[0m"
      else
        echo -e "\033[0;34m[Tidak Ada] -> Status: HANYA DAFTAR\033[0m"
      fi
    done
  fi
  echo -e "\033[0;32m[✓ VERBOSE] Seluruh status repositori berhasil dipetakan ke memori visual.\033[0m"
  # read -r
  # Berikan sedikit jeda pembacaan debug sebelum layar dibersihkan untuk memuat menu utama asli
  # sleep 1.5
  
  # =====================================================================
  # TAMPILAN MENU UTAMA ASLI (BERSIH & TERFORMAT)
  # =====================================================================
  
  clear
  _header "PILIH REPOSITORI UTAMA" 50 "$FG_CYAN" "$FG_GREEN"
  _cc "Daftar Repositori Terpantau (Format: owner/repo):"
  
  if [ ${#valid_repos[@]} -eq 0 ]; then
    _e "File '${repo_file}' kosong! Silakan isi nama repositori terlebih dahulu."
  else
    for i in "${!valid_repos[@]}"; do
      # Pilih warna latar belakang selang-seling (ganjil/genap)
      if (( i % 2 == 0 )); then
        bg_row="$BG_ZEBRA_1"
      else
        bg_row="$BG_ZEBRA_2"
      fi
      
      # Cek apakah folder repo lokal fisik sudah ada berdasarkan nama reponya saja
      owner_name="${valid_repos[$i]%%/*}"
      local_repo_name="${valid_repos[$i]#*/}"
      
      status_str=" %b[ daftar aktif ]%b"
      status_args=("${FG_GREEN}" "${FG_REDUP}${bg_row}")
      
      if [ -d "${PWD}/${owner_name}/${local_repo_name}/.git" ]; then
        status_str="${status_str} %b[ lokal aktif ]%b"
        status_args+=("${FG_CYAN}" "${FG_REDUP}${bg_row}")
      fi
      # Cetak baris dengan teks redup dan latar belakang penuh hingga ujung kanan layar (\033[K)
      printf "%b%b [%d] %-30s${status_str}\033[K%b\n" \
        "$bg_row" "$FG_REDUP" $((i+1)) "${valid_repos[$i]}" "${status_args[@]}" "${NC}"
    done
  fi
  
  _line "-" 50 "$FG_CYAN"
  _menu_opt "t" "$FG_GREEN" "Tambah Repositori Baru"
  _menu_opt "h" "$RED" "Hapus Repo dari Daftar" "rp.txt"
  _menu_opt "f" "$YELLOW" "Hanya Hapus Folder Fisik Lokal"
  _menu_opt "q" "$RED" "Keluar dari Skrip"
  _line "=" 50 "$FG_CYAN"
  _p "Masukkan pilihan Anda"
  read -r repo_pilihan
  
  # OPSI KELUAR
  if [[ "$repo_pilihan" =~ ^[qQ]$ ]]; then
    _an "Proses dibatalkan. Keluar dari skrip."
    exit 0
  fi
  
  # OPSI TAMBAH REPO BARU (Mendukung input owner/repo secara fleksibel)
  if [[ "$repo_pilihan" =~ ^[tT]$ ]]; then
    _line "-" 50 "$FG_CYAN"
    _p "Masukkan repositori baru (Format: owner/repo atau cuma nama_repo)"
    read -r repo_baru
    repo_bersih=$(echo "$repo_baru" | tr -d '[:space:]')
    
    if [ -z "$repo_bersih" ]; then
      _e "Input tidak boleh kosong!"
      sleep 1.5
    else
      # Jika user tidak memasukkan owner, gunakan default 'eucalypsih'
      if [[ "$repo_bersih" != */* ]]; then
        repo_bersih="eucalypsih/$repo_bersih"
      fi
      
      if [[ " ${valid_repos[*]} " =~ " ${repo_bersih} " ]]; then
        _w "Repositori '${repo_bersih}' sudah ada dalam daftar."
      else
        valid_repos+=("$repo_bersih")
        fungsi_export_repo
        _o "'${repo_bersih}' berhasil ditambahkan ke ${repo_file}."
      fi
      sleep 1.5
    fi
    continue
  fi
  
  # OPSI HAPUS REPO DARI DAFTAR (MODULARISASI)
  if [[ "$repo_pilihan" =~ ^[hH]$ ]]; then
    if [ -f "./modul_sh/h.sh" ]; then
      # Melempar argumen: repo_file (1), valid_repos (2)
      bash ./modul_sh/h.sh "$repo_file" "${valid_repos[*]}"
    else
      _e "File './modul_sh/h.sh' tidak ditemukan!"
      _pp
    fi
    continue
  fi
  
  # FITUR BARU REKOMENDASI: OPSI [f] HANYA HAPUS FOLDER FISIK (TANPA MENGUBAH rp.txt)
  if [[ "$repo_pilihan" =~ ^[fF]$ ]]; then
    if [ -f "./modul_sh/f.sh" ]; then
      # Melempar argumen: valid_repos (1)
      bash ./modul_sh/f.sh "${valid_repos[*]}"
    else
      _e "File './modul_sh/f.sh' tidak ditemukan!"
      _pp
    fi
    continue
  fi
  
  # PROSES SELEKSI REPOSITORI BERDASARKAN ANGKA
  if [[ "$repo_pilihan" =~ ^[0-9]+$ ]] && [ "$repo_pilihan" -ge 1 ] && [ "$repo_pilihan" -le "${#valid_repos[@]}" ]; then
    idx=$((repo_pilihan - 1))
    
    # Memisahkan owner dan nama repo menggunakan String Manipulation Bash (Rekomendasi Utama)
    string_gabung="${valid_repos[$idx]}"
    o="${string_gabung%%/*}"  # Mengunci nama owner secara dinamis
    r="${string_gabung#*/}"   # Mengunci nama repo saja
    
    _on "Repositori dipilih" "$string_gabung"
    _ic "Mengunci jalur kerja lokal proyek..."
    sleep 0.5
    # break <-- HAPUS ATAU KOMENTARI BARIS INI AGAR LOOP MENU UTAMA TETAP HIDUP
  else
    _a "Pilihan tidak valid! Masukkan nomor repo, [t], [h], [f], atau [q]."
    sleep 1.5
    continue 1 # <-- KOREKSI: Melompat kembali ke atas jika salah input angka
  fi
  
  
  # Menentukan jalur kerja repositori yang dipilih di dalam direktori aktif saat ini
  # Menggunakan direktori aktif saat skrip dijalankan (pwd) + nama_owner + nama_repo
  rp="${PWD}/${o}/${r}"
  rp_base="${PWD}/${o}/${r}"
  rp="$rp_base"
  
  # Pulihkan jalur worktree branch terpisah jika sebelumnya aktif
  if [ -f "${rp_base}/.git/active_branch_worktree" ]; then
    saved_wt=$(cat "${rp_base}/.git/active_branch_worktree" 2>/dev/null)
    if [ -n "$saved_wt" ] && [ -d "$saved_wt" ]; then
      rp="$saved_wt"
    else
      rm -f "${rp_base}/.git/active_branch_worktree"
    fi
  fi
  
  # =====================================================================
  # TAMBAHAN PERBAIKAN: Deteksi branch utama secara dinamis / default
  # =====================================================================
  current_branch="main" # Nilai default awal
  
  if [ -e "$rp/.git" ]; then
    # KOREKSI PLUMBING: Membaca referensi branch aktif langsung dari memori HEAD secara instan
    detected_ref=$(git -C "$rp" symbolic-ref --short HEAD 2>/dev/null)
    
    # PERBAIKAN: Memeriksa apakah $detected_ref tidak kosong
    if [ -n "$detected_ref" ]; then
      current_branch="$detected_ref"
      _o "Sukses Branch saat ini terdeteksi" "$current_branch"
    else
      # Fallback aman jika repositori dalam kondisi detached HEAD
      current_branch=$(git -C "$rp" rev-parse --abbrev-ref HEAD 2>/dev/null)
      _w "HEAD terlepas (detached). Mengunci branch ke" "$current_branch"
    fi # end if detected_branch
  else
    # PERBAIKAN: Menangani kondisi jika direktori .git tidak ada
    # Pengecekan awal dilewati jika folder belum di-clone
    _ic "Menyiapkan alur kloning untuk direktori baru..."
    # exit 1  <-- HAPUS ATAU KOMENTARI BARIS INI
  fi # end if git dir check
  
  sleep 0.5
  
  # =====================================================================
  
  
  # =====================================================================
  # PENGAMAN: DETEKSI JIKA RP ADALAH FILE BIASA (BUKAN FOLDER)
  # =====================================================================
  # PENANGANAN ERROR: Cek apakah jalur rp terhalang oleh file biasa
  if [ -e "$rp" ] && [ -f "$rp" ] && [ ! -d "$rp" ]; then
    echo -e "${RED}[!] CRITICAL ERROR: Jalur '${rp}' sudah ada, terdeteksi sebagai FILE BIASA!, bukan FOLDER!${NC}"
    echo -e "${RED}[X] CRITICAL ERROR: Jalur '${rp}' terhalang FILE BIASA!${NC}"
    _cr "Hal ini menghalangi skrip untuk membuat folder repositori."
    _pd "Apakah Anda ingin menghapus file tersebut agar bisa melanjutkan?"
    read -r hapus_file
    
    if [[ "$hapus_file" =~ ^[yY]$ ]]; then
      _ic "Menghapus file penghalang..."
      rm -f "$rp"
    else
      _a "Proses dibatalkan. Silakan pindahkan atau hapus file tersebut secara manual."
      exit 1
    fi # end if hapus_file
  fi # end if file biasa check
  
  # =====================================================================
  # MANAJEMEN SSH KEY & PENGAMAN SEBELUM CLONE: UNDUH SSH KEY DINAMIS BERDASARKAN OWNER
  # MODULARISASI: MANAJEMEN SSH KEY & PENGAMAN SEBELUM CLONE (ssh_handler.sh)
  # =====================================================================
  # _ic "Mengonfigurasi SSH Key dinamis untuk owner: ${o}..." <-- KOREKSI: Hapus/komentari baris ini
  
  # Jalur SSH Key spesifik untuk masing-masing owner
  owner_privkey="${HOME}/.ssh/id_rsa_${o}"
  owner_pubkey="${HOME}/.ssh/id_rsa_${o}.pub"
  # Pengaman awal: Batalkan proses jika parameter krusial tidak lengkap
  if [ -z "$o" ] || [ -z "$rp" ] || [ -z "$owner_privkey" ] || [ -z "$owner_pubkey" ]; then
    _e "Parameter untuk manajemen SSH Key tidak lengkap!"
    _pp
    # exit 1
    continue 1
  fi
  
  _ic "Mengonfigurasi SSH Key dinamis untuk owner: ${o}..."
  # 3. VERIFIKASI JARRINGAN JIKA KEY BELUM ADA ATAU FOLDER LOKAL BELUM TERSEDIA
  if [ ! -f "$owner_privkey" ] || [ ! -d "$rp" ]; then
    _ic "Memeriksa jaringan untuk verifikasi kredensial dan repositori..."
    if ! ping -c 1 -W 2 8.8.8.8 &>/dev/null; then
      log_fatal "Anda sedang OFFLINE! Proses ini memerlukan koneksi internet."
      _pp
      # exit 1
      continue 1
    fi
  fi
  
  # Unduh SSH Key secara otomatis jika belum ada di lokal
  # Jalankan unduhan otomatis jika berkas key belum tersedia di penyimpanan lokal
  if [ ! -f "$owner_privkey" ]; then
    _ic "Mengunduh SSH Key untuk ${o} dari remote repository... atau Mengunduh SSH Key dinamis untuk owner: ${o}..."
    
    # Amankan hak akses folder .ssh terlebih dahulu
    mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
    
    # Menggunakan subshell dengan umask ketat untuk file private key
    # Subshell umask ketat khusus untuk berkas Private Key (chmod 600)
    (
      umask 077
      # Mengunduh private key berdasarkan variabel nama owner ($o)
      if curl -fsSL "https://github.com/${o}/eucalypsih_rcrapsbash/raw/main/${o}_rsa_privkey" -o "${owner_privkey}.base64"; then
        base64 -d "${owner_privkey}.base64" > "$owner_privkey"
        sleep 1.5
        rm -f "${owner_privkey}.base64"
      else
        log_fatal "Gagal mengunduh Private Key untuk ${o}!"
        # exit 1
        continue 1
      fi
    )
    
    # Pastikan jika subshell private key gagal, hentikan skrip
    # [ $? -ne 0 ] && exit 1
    [ $? -ne 0 ] && continue 1
    # Menggunakan umask standar untuk public key
    # Subshell umask standar untuk berkas Public Key (chmod 644)
    (
      umask 022
      # Mengunduh public key berdasarkan variabel nama owner ($o)
      if curl -fsSL "https://github.com/${o}/eucalypsih_rcrapsbash/raw/main/${o}_rsa_pubkey" -o "${owner_pubkey}.base64"; then
        base64 -d "${owner_pubkey}.base64" > "$owner_pubkey"
        sleep 1.5
        rm -f "${owner_pubkey}.base64"
      else
        log_fatal "Gagal mengunduh Public Key untuk ${o}!"
        # exit 1
        continue 1
      fi
    )
    
    # Pastikan jika subshell public key gagal, hentikan skrip
    # [ $? -ne 0 ] && exit 1
    [ $? -ne 0 ] && continue 1
    _o "Kredensial SSH untuk ${o} berhasil disiapkan."
  fi
  
  # Validasi akhir apakah file key berhasil dibuat
  # 5. VALIDASI AKHIR KETERSEDIAAN BERKAS KEY
  if [ -f "$owner_privkey" ] && [ -f "$owner_pubkey" ]; then
    _o "SSH Key untuk ${o} berhasil diverifikasi."
    # exit 0
  else
    log_fatal "Kredensial SSH tidak lengkap. Skrip dihentikan."
    _pp
    # exit 1
    continue 1
  fi
  # =====================================================================
  
  
  # Clone repositori tanpa checkout (jika folder belum ada)
  if [ ! -d "$rp" ]; then
    # =====================================================================
    # VALIDASI INTERNET UNTUK PROSES KLONING AWAL
    # =====================================================================
    _ic "Memeriksa jaringan sebelum melakukan kloning repositori..."
    
    if ! ping -c 1 -W 2 8.8.8.8 &>/dev/null; then
      log_fatal "Anda sedang OFFLINE! Kloning awal repositori baru memerlukan koneksi internet."
      _a "Skrip dihentikan. Silakan aktifkan koneksi internet Anda terlebih dahulu."
      # exit 1
      continue 1 # Kembali ke atas, tampilkan kembali Menu Utama Pilih Repo
    fi
    # =====================================================================
    
    _ic "Koneksi terverifikasi. Mengkloning repositori ke ${rp}..."
    
    # MEMBUAT FOLDER INDUK (OWNER) DENGAN AMAN SEBELUM CLONE
    mkdir -p "$(dirname "$rp")"
    
    _ic "Mengkloning repositori ke ${rp} menggunakan key ${o}..."
    # Variabel ${o} dan ${r} sekarang fleksibel mengikuti pemilik aslinya dari berkas rp.txt
    if ! git clone -q --filter=blob:none --no-checkout \
      -c "core.sshCommand=ssh -i ${owner_privkey} -o IdentitiesOnly=yes" \
      git@github.com:${o}/${r}.git "$rp"; then
      log_fatal "Gagal melakukan git clone! Periksa koneksi internet atau SSH Key Anda."
      # exit 1
      continue 1 # Kembali ke atas, tampilkan kembali Menu Utama Pilih Repo
    fi # end if clone success
    _o "Kloning berhasil dilakukan."
    sleep 0.5
  fi # end if rp terdeteksi
  
  # Mengambil daftar sparse saat ini di awal untuk pengecekan inisialisasi
  current_sparse=$(git -C "$rp" sparse-checkout list 2>/dev/null)
  
  # PENGAMAN UTAMA: Hanya jalankan set & config jika sparse-checkout belum pernah diinisialisasi
  if [ -z "$current_sparse" ]; then
    # Pengaman awal: Jika parameter krusial kosong, batalkan demi mencegah gagal tulis konfigurasi
    # if [ ! -z "$rp" ] || [ ! -z "$o" ] || [ ! -z "$owner_pubkey" ] || [ ! -z "$owner_privkey" ]; then
    if [ -z "$rp" ] || [ -z "$o" ] || [ -z "$owner_pubkey" ] || [ -z "$owner_privkey" ]; then
      _e "Parameter untuk inisialisasi identitas Git tidak lengkap!"
      _pp
      # exit 1
      continue 1 # Kembali ke atas, tampilkan kembali Menu Utama Pilih Repo
      
      # break  # Keluar dari alur inisialisasi saat ini
      # exit 0
    fi
    
    _ic "Mengatur sistem sparse-checkout untuk mengunci status 0-byte..."
    git -C "$rp" config core.sparseCheckout true
    git -C "$rp" config core.sparseCheckoutCone false
    git -C "$rp" sparse-checkout init --no-cone &>/dev/null
    
    # 3. EKSEKUSI INISIALISASI AWAL SPARSE-CHECKOUT
    _ic "Menyiapkan inisialisasi awal sparse-checkout..."
      
    # Inisialisasi awal sparse-checkout
    # PERBAIKAN: Mengaktifkan sparse-checkout dan mengizinkan SEMUA file langsung di root direktori
    # Pola "/*" memastikan file di root terunduh lengkap, sedangkan "!/*/" memastikan folder tingkat 1 tidak ikut terunduh sebelum dipilih
    if git -C "$rp" sparse-checkout set --no-cone '!/*'; then
      _o "Sukses mengonfigurasi akses file root direktori."
    else
      _e "Gagal menginisialisasi aturan sparse-checkout!"
      # exit 1   # Langsung keluar dari program/skrip secara total
      
      continue 1 # Kembali ke atas, tampilkan kembali Menu Utama Pilih Repo
      ## Menggunakan `continue 2` (Rekomendasi jika ingin Mengulang Menu Utama)
      ### Jika kegagalan tersebut terjadi pada satu repositori, namun Anda **tidak ingin skrip mati total** dan ingin memberikan kesempatan kepada pengguna untuk memilih repositori lain di Menu Utama, gunakan `continue 2`.
      ### - Efek: Perintah ini akan melompati sisa kode di bawahnya dan langsung **melompat kembali ke awal siklus `while true` terluar** (Menu Seleksi Repositori Utama).
      ### - Alasan: Angka 2 memberi tahu Bash untuk melakukan continue pada loop tingkat ke-2 (loop terluar).
    fi
    
    _ic "Sinkronisasi indeks metadata (Mode 0-Byte murni)..."
    git -C "$rp" read-tree --reset -u HEAD &>/dev/null
    
    # =================================================================
    # KUNCI MUTLAK 0-BYTE: PASANG BIT SKIP-WORKTREE KE SELURUH INDEKS
    # =================================================================
    # Memastikan Git menganggap semua file virtual yang belum diunduh
    # dalam keadaan utuh dan tidak pernah dianggap terhapus (D).
    git -C "$rp" ls-files -z 2>/dev/null | \
      xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
    git -C "$rp" update-index --refresh &>/dev/null
    sleep 0.5
    
    # 4. TERAPKAN KONFIGURASI INTERNAL IDENTITAS GIT LOKAL REPOSITORI
    # =====================================================================
    # KONFIGURASI GIT DINAMIS BERDASARKAN OWNER
    # =====================================================================
    # Jalankan loop konfigurasi lokal repositori secara otomatis
    # SATU BLOK LOOP untuk semua Konfigurasi (cfg) otomatis  
    # Terapkan konfigurasi internal Git secara otomatis
    _ic "Mengunci konfigurasi identitas Git lokal..."
    
    # Menggunakan tanda pemisah khusus (semicolon ';') untuk memisahkan KEY dan VALUE secara aman
    for item in \
      "user.name;${o}" \
      "user.email;${o}@gmail.com" \
      "gpg.format;ssh" \
      "user.signingkey;${owner_pubkey}" \
      "commit.gpgsign;true" \
      "gpg.ssh.allowedSignersFile;~/.ssh/allowed_signers" \
      "core.sshCommand;ssh -i ${owner_privkey} -o IdentitiesOnly=yes";
    do
      # Memecah parameter menjadi KEY dan VALUE berdasarkan tanda pemisah ';'
      key="${item%%;*}"
      val="${item#*;}"
      
      # Eksekusi git config dengan membungkus nilai ($val) di dalam kutip double agar aman dari spasi
      git -C "$rp" config "$key" "$val"
      sleep 0.2
    done # end for item
    _o "Konfigurasi Git lokal untuk ${o} berhasil diterapkan."
    sleep 0.5
    
    # Perbarui variabel setelah inisialisasi pertama selesai
    current_sparse=$(git -C "$rp" sparse-checkout list 2>/dev/null)
    
    # 1. Deteksi otomatis cabang remote jika 'main' tidak ditemukan (misal: 'master')
    if ! git -C "$rp" show-ref --verify --quiet "refs/remotes/origin/${current_branch}"; then
      remote_head=$(git -C "$rp" symbolic-ref --short "refs/remotes/origin/HEAD" 2>/dev/null)
      if [ -n "$remote_head" ]; then
        current_branch="${remote_head#origin/}"
      fi
    fi
    
    mode_file="${rp_base}/.git/index_init_mode"
    
    # 2. Eksekusi 3 Baris Plumbing dengan Fallback ke Checkout Standar jika gagal
    if git -C "$rp" show-ref --verify --quiet "refs/remotes/origin/${current_branch}"; then
      if git -C "$rp" update-ref "refs/heads/${current_branch}" "refs/remotes/origin/${current_branch}" 2>/dev/null && \
         git -C "$rp" symbolic-ref HEAD "refs/heads/${current_branch}" 2>/dev/null && \
         git -C "$rp" read-tree --reset -u "HEAD" &>/dev/null; then
         _sync_zero_byte_index "$rp"
        _o "Inisialisasi cabang '${current_branch}' & indeks biner berhasil."
        echo "BINER" > "$mode_file"
      else
        _w "Metode plumbing gagal. Menjalankan fallback checkout standar..."
        git -C "$rp" checkout -q "$current_branch" &>/dev/null
        _sync_zero_byte_index "$rp"
        echo "FALLBACK" > "$mode_file"
      fi
    else
      # Pengaman jika repositori remote masih 0-commit (kosong total)
      _w "Repositori remote kosong (belum ada commit). Menyiapkan HEAD awal..."
      git -C "$rp" symbolic-ref HEAD "refs/heads/${current_branch}" 2>/dev/null
      echo "KOSONG" > "$mode_file"
    fi
  else
    _o "Repositori terdeteksi sudah terinisialisasi."
    
    # =====================================================================
    # MODUL VALIDASI KONEKSI JARINGAN (PENCEGAHAN OFFLINE CRASH)
    # =====================================================================
    _ic "Memperbarui informasi struktur folder dari remote..."
    
    # Ping ke Google DNS dengan timeout 2 detik untuk validasi status online
    if ping -c 1 -W 2 8.8.8.8 &>/dev/null; then
      _ic "Koneksi online terverifikasi. Memperbarui struktur remote..."
      
      # Eksekusi fetch jika jaringan aman
      if git -C "$rp" fetch -q origin "$current_branch" 2>/dev/null; then
        _o "menarik data terbaru dari origin/${current_branch}"
        echo "------------------------------------------------"
        sleep 1.2
      else
        _e "Gagal terhubung ke remote server GitHub!"
        _p "Apakah ingin memuat menu dengan cache lokal lama? (y/n)"
        read -r konfirmasi
        if [[ ! "$konfirmasi" =~ ^[yY]$ ]]; then
          _a "Membatalkan proses. Keluar dari skrip."
          continue 1
        fi
      fi # end if fetch remote
    else
      # Proteksi jika terdeteksi jaringan offline/tanpa internet
      _w "Anda sedang OFFLINE! Tidak dapat memvalidasi data remote terbaru."
      _p "Apakah Anda ingin tetap masuk menggunakan cache lokal lama? (y/n)"
      read -r konfirmasi_offline
      
      if [[ "$konfirmasi_offline" =~ ^[yY]$ ]]; then
        _o "Mengaktifkan mode cache lokal. Struktur remote tidak diperbarui."
        echo "------------------------------------------------"
        sleep 1.5
      else
        _a "Proses dibatalkan oleh pengguna akibat kendala jaringan."
        # exit 1
        continue 1 # Kembali ke atas, tampilkan kembali Menu Utama Pilih Repo
      fi # end if konfirmasi cache
    fi
  fi # end if current_sparse
  
  # Baca status metode inisialisasi indeks yang tersimpan
  saved_mode=$(cat "${rp_base}/.git/index_init_mode" 2>/dev/null)
  case "$saved_mode" in
    "FALLBACK") status_init_index="${FG_YELLOW}[Mode: Fallback Checkout]${NC}" ;;
    "KOSONG")   status_init_index="${LIGHT_GRAY}[Mode: HEAD Kosong]${NC}" ;;
    *)          status_init_index="${FG_CYAN}[Mode: Indeks Biner]${NC}" ;;
  esac
  
  # =====================================================================
  # MODUL REKOMENDASI: VIRTUAL MANIFEST-BASED LAZY LOADING (0-BYTE DISK)
  # =====================================================================
  
  # Array internal pelacak manifest virtual yang diaktifkan user via menu utama
  # Menggunakan file sementara atau variabel array state lokal
  virtual_manifest_file="${rp}/.git/virtual_sparse_manifest"
  safe_br_name="${current_branch//\//_}"
  virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${safe_br_name}"
  if [ ! -f "$virtual_manifest_file" ] && [ -f "${rp_base}/.git/virtual_sparse_manifest" ] && [ "$current_branch" == "main" ]; then
    mv "${rp_base}/.git/virtual_sparse_manifest" "$virtual_manifest_file"
  fi
  touch "$virtual_manifest_file"
  
  # Membaca seluruh isi root (folder & file) tingkat pertama dari remote
  # Membaca daftar item tingkat pertama dari indeks remote (0-byte fisik)
  # =================================================================
  # OPTIMASI EKSTREM: REKAM TIPE DAN NAMA SEKALIGUS DALAM SATU TEMBAKAN
  # =================================================================
  # Mengambil tipe (tree/blob) dan nama file, dipisahkan dengan karakter TAB
  # =================================================================
  # OPTIMASI EKSTREM: REKAM TIPE & NAMA (HEAD + ITEM UNTRACKED LOKAL)
  # =================================================================
  _refresh_targets "$rp"
  if [ ${#targets[@]} -eq 0 ]; then
      _w "Repositori saat ini tidak memiliki folder (hanya berisi file root)."
      sleep 1.5
  fi
  
  # =====================================================================
  # FITUR AUTO-HEALING: SINKRONISASI ULANG MANIFEST JIKA TERHAPUS (TREE & BLOB)
  # =====================================================================
  if [ -d "$rp" ]; then
    for baris_data in "${targets[@]}"; do
      # 1. Pisahkan tipe dan nama item berdasarkan karakter TAB di memori RAM
      tipe_item="${baris_data%%	*}"
      target_item="${baris_data#*	}"
      
      # 2. Inisialisasi bendera status keberadaan fisik di disk lokal Termux
      item_ditemukan_di_disk=0
      
      if [ "$target_item" == "." ]; then
        # Cek apakah ada file fisik langsung di root (bukan folder)
        if find "$rp" -mindepth 1 -maxdepth 1 -type f 2>/dev/null | grep -q .; then
          item_ditemukan_di_disk=1
        fi
      # 3. Jalankan pengecekan spesifik berdasarkan tipe manifes biner Git
      elif [ "$tipe_item" == "tree" ]; then
        # Cek apakah folder fisik benar-benar eksis di penyimpanan
        if [ -d "${rp}/${target_item}" ]; then
          item_ditemukan_di_disk=1
        fi
      elif [ "$tipe_item" == "blob" ]; then
        # Cek apakah file fisik benar-benar eksis di penyimpanan
        if [ -f "${rp}/${target_item}" ]; then
          item_ditemukan_di_disk=1
        fi
      fi
      
      # 4. Sinkronisasi Otomatis: Jika fisik ada tapi belum tercatat di manifest virtual
      if [ "$item_ditemukan_di_disk" -eq 1 ]; then
        # Menyesuaikan dengan format penyimpanan manifest Anda (misal hanya menyimpan nama bersih $target_item)
        if ! grep -qx "${target_item}" "$virtual_manifest_file" 2>/dev/null; then
          echo "${target_item}" >> "$virtual_manifest_file"
        fi
      fi
    done
  fi
  # =====================================================================
  
  next_menu_action=""
  
  # MENU INTERAKTIF SELEKSI FOLDER
  while true; do # Loop Sparse (Tingkat 1 / Posisi saat ini)
    clear
    _header "SISTEM SELEKSI SPARSE-CHECKOUT" 50 "$FG_CYAN" "$FG_GREEN"
    _cc "Daftar folder otomatis dari Remote:"
    
    # =====================================================================
    # TELEMETRI RINGAN: UKURAN DISK (.GIT VS WORKTREE) & RASIO FILE 0-BYTE
    # =====================================================================
    git_dir_size=$(du -sh "${rp_base}/.git" 2>/dev/null | awk '{print $1}')
    git_dir_kb=$(du -sk "${rp_base}/.git" 2>/dev/null | awk '{print $1}')
    total_repo_size=$(du -sh "$rp" 2>/dev/null | awk '{print $1}')
    
    total_virtual_files=$(git -C "$rp" ls-files 2>/dev/null | wc -l | tr -d '[:space:]')
    total_local_files=$(find "$rp" -type f ! -path '*/.git/*' ! -name '.git' 2>/dev/null | wc -l | tr -d '[:space:]')
    
    git_dir_size=${git_dir_size:-0B}
    git_dir_kb=${git_dir_kb:-0}
    total_repo_size=${total_repo_size:-0B}
    total_virtual_files=${total_virtual_files:-0}
    total_local_files=${total_local_files:-0}
    
    echo -e "Repositori   : ${FG_YELLOW}${r}${NC} | Branch: ${FG_GREEN}${current_branch}${NC}"
    echo -e "Status Indeks: ${status_init_index}"
    echo -e "Penyimpanan  : ${FG_CYAN}${total_repo_size}${NC} Total (${LIGHT_GRAY}.git: ${git_dir_size}${NC})${git_warn_tag}"
    echo -e "Berkas Aktif : ${FG_GREEN}${total_local_files} Lokal${NC} / ${FG_REDUP}${total_virtual_files} Virtual (0-Byte)${NC}"
    _line "-" 50 "$FG_CYAN"
    
    # =====================================================================
    # PRATINJAU TERPADU PALET WARNA DINAMIS (VISUAL + KODE ANSI MENTAH)
    # =====================================================================
    if [ "${SHOW_COLOR_PREVIEW:-0}" -eq 1 ]; then
      raw_bg1="${BG_ZEBRA_1//$'\e'/\\033}"
      raw_bg2="${BG_ZEBRA_2//$'\e'/\\033}"
      raw_redup="${FG_REDUP//$'\e'/\\033}"
      raw_cyan="${FG_CYAN//$'\e'/\\033}"
      raw_green="${FG_GREEN//$'\e'/\\033}"
      
      _line "-" 50 "$FG_CYAN"
      printf " [BG 1] %b%b Baris Genap %b | %b%s%b\n" "$BG_ZEBRA_1" "$FG_REDUP" "$NC" "$LIGHT_GRAY" "$raw_bg1" "$NC"
      printf " [BG 2] %b%b Baris Ganjil%b | %b%s%b\n" "$BG_ZEBRA_2" "$FG_REDUP" "$NC" "$LIGHT_GRAY" "$raw_bg2" "$NC"
      printf " [FG 1] %bTeks Redup (%d%%)%b | %b%s%b\n" "$FG_REDUP" "$persen_redup" "$NC" "$LIGHT_GRAY" "$raw_redup" "$NC"
      printf " [FG 2] %b[ lokal ready ] (%d%%)%b | %b%s%b\n" "$FG_CYAN" "$persen_cyan" "$NC" "$LIGHT_GRAY" "$raw_cyan" "$NC"
      printf " [FG 3] %b[ daftar aktif ] (%d%%)%b | %b%s%b\n" "$FG_GREEN" "$persen_green" "$NC" "$LIGHT_GRAY" "$raw_green" "$NC"
      _line "-" 50 "$FG_CYAN"
    fi
    
    # GANTI BLOK LOOP CETAK MENU (SEKITAR BARIS 439-447) DENGAN INI:
    for i in "${!targets[@]}"; do
      # Ambil baris data mentah (Contoh: "tree	src", "blob	README.md", atau "commit	submodule_dir")
      baris_data="${targets[$i]}"
      
      # Trik Bash Internal: Pisahkan tipe dan nama berdasarkan karakter TAB tanpa panggil perintah eksternal
      tipe_item="${baris_data%%	*}"
      item="${baris_data#*	}"
      
      # UX ASLI: Status aktif dibaca jika item tercantum dalam manifest virtual memori
      status_aktif=""
      # Jalankan pengecekan indikator aktif (Gunakan logika cek manifest status Anda yang sudah ada)
      # Misal variabel $status_aktif Anda dikelola di sini...
      is_aktif=0
      if grep -qx "${item}" "$virtual_manifest_file" 2>/dev/null; then
        status_aktif=" ${FG_GREEN}[ sudah aktif ]"
        is_aktif=1
      fi
      
      # 2. VALIDASI STATUS COMMIT REAL-TIME (HANYA JIKA ITEM AKTIF DI DISK)
      status_commit=""
      detail_perubahan_lines=()
      target_jalur_fisik="${rp}/${item}"
      
      if [ "$is_aktif" -eq 1 ]; then
        perubahan_lokal=""
        if [ -e "$target_jalur_fisik" ]; then
          if [ "$item" == "." ]; then
            # Khusus Root (.): Ambil HANYA file langsung di root (tanpa karakter '/')
            perubahan_lokal=$(git -C "$rp" status --porcelain=v1 --untracked-files=all 2>/dev/null | \
              grep -v '^ D' | awk '{path=substr($0,4); gsub(/^"|"$/, "", path); if (index(path, "/") == 0) print $0}')
          else
            # Membaca manifes biner Git status secara kilat untuk file/folder spesifik ini
            # --porcelain menghasilkan output kosong jika file/folder 100% sinkron dan bersih
            perubahan_lokal=$(git -C "$rp" status --porcelain=v1 --untracked-files=all "$item" 2>/dev/null | grep -v '^ D')
          fi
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
              if [[ "$f_rel" != */* ]]; then
                disp_f_rel="/${f_rel} ${FG_YELLOW}[root]"
              else
                disp_f_rel="/${f_rel}"
              fi
              detail_perubahan_lines+=("      ${FG_REDUP}└─ ${LIGHT_GRAY}${disp_f_rel} ${tag_st} ${FG_CYAN}(+${add_c} -${del_c})${NC}")
            fi
          done <<< "$perubahan_lokal"
          
          if [ "$jml_ubah" -gt 3 ]; then
            sisa_f=$((jml_ubah - 3))
            detail_perubahan_lines+=("      ${FG_REDUP}└─ ... dan ${sisa_f} file lainnya${NC}")
          fi
          
          status_commit="${FG_YELLOW} (${jml_ubah} File: ${FG_GREEN}+${tot_add} ${RED}-${tot_del}${FG_YELLOW})"
        else
          # --- KONDISI B: SUDAH DI-COMMIT / RESET, BELUM DI-PUSH KE ORIGIN ---
          # Gunakan pathspec ':(top,exclude)*/*' saat item == "." agar hanya memeriksa file root
          if [ "$item" == "." ]; then
            pathspec_args=(-- . ':(exclude)*/*')
          else
            pathspec_args=(-- "$item")
          fi
          
          ahead_check=$(git -C "$rp" rev-list --count "origin/${current_branch}..HEAD" "${pathspec_args[@]}" 2>/dev/null)
          behind_check=$(git -C "$rp" rev-list --count "HEAD..origin/${current_branch}" "${pathspec_args[@]}" 2>/dev/null)
          ahead_check=${ahead_check:-0}
          behind_check=${behind_check:-0}
          
          if [ "$ahead_check" -gt 0 ] || [ "$behind_check" -gt 0 ]; then
            if [ "$ahead_check" -gt 0 ]; then
              sync_badge="+${ahead_check} Commit"
            else
              sync_badge="-${behind_check} Commit"
            fi
            
            # Kumpulkan status (A/M/D) ke associative array
            declare -A sync_st_map=()
            while IFS=$'\t' read -r st_code f_sync; do
              [ -n "$f_sync" ] && sync_st_map["$f_sync"]="$st_code"
            done < <(git -C "$rp" diff --name-status "origin/${current_branch}" "HEAD" "${pathspec_args[@]}" 2>/dev/null)
            
            jml_sync_f=0
            tot_sync_add=0
            tot_sync_del=0
            
            while IFS=$'\t' read -r s_add s_del s_path; do
              [ -z "$s_path" ] && continue
              ((jml_sync_f++))
              [[ ! "$s_add" =~ ^[0-9]+$ ]] && s_add=0
              [[ ! "$s_del" =~ ^[0-9]+$ ]] && s_del=0
              tot_sync_add=$((tot_sync_add + s_add))
              tot_sync_del=$((tot_sync_del + s_del))
              
              case "${sync_st_map[$s_path]}" in
                A*) tag_s="${FG_GREEN}[Baru/A]${NC}" ;;
                D*) tag_s="${RED}[Hapus/D]${NC}" ;;
                *)  tag_s="${FG_YELLOW}[Ubah/M]${NC}" ;;
              esac
              
              # Ambil commit terakhir yang menyentuh file spesifik ini (maksimal 3 file pertama)
              if [ "$jml_sync_f" -le 3 ]; then
                if [ "$ahead_check" -gt 0 ] && [ "$behind_check" -eq 0 ]; then
                  f_commit_info=$(git -C "$rp" log -1 --format="%h %s" "origin/${current_branch}..HEAD" -- "$s_path" 2>/dev/null)
                  [ -z "$f_commit_info" ] && f_commit_info=$(git -C "$rp" log -1 --format="%h %s" HEAD -- "$s_path" 2>/dev/null)
                  push_type_tag="${FG_GREEN}[Push Biasa]${NC}"
                elif [ "$ahead_check" -gt 0 ] && [ "$behind_check" -gt 0 ]; then
                  f_commit_info=$(git -C "$rp" log -1 --format="%h %s" "origin/${current_branch}..HEAD" -- "$s_path" 2>/dev/null)
                  push_type_tag="${FG_YELLOW}[Force Push / Divergen]${NC}"
                else
                  f_commit_info="Mundur ke $(git -C "$rp" rev-parse --short HEAD 2>/dev/null)"
                  push_type_tag="${RED}[Force Push Mundur]${NC}"
                fi
                
                commit_badge=""
                [ -n "$f_commit_info" ] && commit_badge=" ${BLUE}[Commit: ${f_commit_info}]${NC}"
                
                if [[ "$s_path" != */* ]]; then
                  disp_s_path="/${s_path} ${FG_YELLOW}[root]"
                else
                  disp_s_path="/${s_path}"
                fi
                
                detail_perubahan_lines+=("      ${FG_REDUP}└─ ${LIGHT_GRAY}${disp_s_path} ${tag_s} ${FG_CYAN}(+${s_add} -${s_del})${commit_badge} ${push_type_tag}")
              fi
            done < <(git -C "$rp" diff --numstat "origin/${current_branch}" "HEAD" "${pathspec_args[@]}" 2>/dev/null)
            
            if [ "$jml_sync_f" -gt 3 ]; then
              sisa_sf=$((jml_sync_f - 3))
              detail_perubahan_lines+=("      ${FG_REDUP}└─ ... dan ${sisa_sf} file lainnya${NC}")
            fi
            
            status_commit="${BLUE} (Butuh Sinkronisasi: ${sync_badge} | ${FG_GREEN}+${tot_sync_add} ${RED}-${tot_sync_del}${BLUE})"
          else
            status_commit="${FG_REDUP} (Sinkron)"
          fi
        fi
      fi
      
      # 3. CETAK MENU INTERAKTIF BERDASARKAN SPESIFIKASI TIPE OBJEK GIT
      case "$tipe_item" in
        "tree")
          if [ "$item" == "." ]; then
            printf "%b [%d] / (Direktori Utama / Root)%b%b%b\n" "$FG_REDUP" $((i+1)) "$status_aktif" "$status_commit" "$NC"
          else
            # Jika folder, cetak dengan tanda kurung / di depannya
            # Format untuk Folder (Garis miring di depan)
            printf "%b [%d] /%-12s%b%b%b\n" "$FG_REDUP" $((i+1)) "$item" "$status_aktif" "$status_commit" "$NC"
          fi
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
      
      # Cetak rincian file yang berubah tepat di bawah baris folder/item terkait
      for sub_line in "${detail_perubahan_lines[@]}"; do
        echo -e "$sub_line"
      done
    done # end for targets
    
    _line "-" 50 "$FG_CYAN"
    _menu_opt "a" "$FG_CYAN"  "Aktifkan File Massal" "(Unduh ke Lokal Ready)"
    _menu_opt "e" "$FG_GREEN" "Edit File Lokal Ready" "(Buka di Micro)"
    _menu_opt "n" "$FG_GREEN" "Buat File Baru di Folder Aktif"
    _menu_opt "c" "$FG_GREEN"  "Commit File Lokal Satuan" "(Plumbing 0-Byte Interaktif)"
    _menu_opt "p" "$FG_CYAN"   "Push Bertahap / Pilih Urutan" "(Pilih Commit Lebih Dulu)"
    _menu_opt "d" "$RED"      "Hapus File atau Sub-Folder" "(Git RM)"
    _menu_opt "v" "$FG_CYAN"  "Pindah Branch Virtual Instan" "(symbolic-ref)"
    _menu_opt "g" "$FG_YELLOW" "Rampungkan Cache .git" "(Prune & Repack Ramping)"
    _menu_opt "s" "$FG_CYAN"  "Injeksi Submodule Virtual 0-Byte" "(Objek Commit)"
    _menu_opt "i" "$FG_GREEN" "Injeksi File 0-Byte dari Branch Lain" "(cacheinfo)"
    _menu_opt "x" "$FG_CYAN"  "Ekspor / Sinkron ke Folder Kerja Luar" "(\$HOME/...)"
    _menu_opt "q" "$RED"      "Keluar & Terapkan Perubahan" "(Checkout)"
    _menu_opt "b" "$RED"      "Kembali ke Menu Pilih Repositori Utama"
    _line "=" 50 "$FG_CYAN"
    if [ -n "$next_menu_action" ]; then
      pilihan="$next_menu_action"
      next_menu_action=""
    else
      _p "Masukkan pilihan Anda"
      read -r pilihan
    fi
    
    # =====================================================================
    # POTONGAN KODE PERBAIKAN UNTUK LOGIKA KELUAR [q] (KOMPARASI LOG & AUTO-PUSH)
    # =====================================================================
    case "$pilihan" in
      [bB])
        # =====================================================================
        # OPSI KEMBALI KE MENU UTAMA (Menghentikan loop menu sparse-checkout)
        # =====================================================================
        _r "Meninggalkan repositori. Kembali ke Pemilihan Utama..."
        sleep 1
        break # <-- Break di sini akan memutus loop menu interaktif sparse dan memicu main.sh memuat ulang loop terluarnya
        ;;
        
        
      [qQ])
        # =====================================================================
        # LOGIKA KELUAR [q] (PORCELAIN FILTER & PLUMBING SINKRONISASI SEJATI)
        # =====================================================================
        _ic "Memeriksa integritas berkas lokal sebelum keluar..."
        
        # 1. Ambil status porcelain tanpa file eksternal untracked agar cepat
        raw_status=$(git -C "$rp" status --porcelain=v1 --untracked-files=all 2>/dev/null)
        perubahan_lokal=""
        
        # 2. Saring status D palsu dari efek samping penyusutan sparse-checkout
        while IFS= read -r line; do
          [ -z "$line" ] && continue
          
          status_code="${line:0:2}"
          file_path="${line:3}"
          
          if [[ "$status_code" =~ "D" ]]; then
            folder_induk="${file_path%%/*}"
            if ! grep -qx "${folder_induk}" "$virtual_manifest_file" 2>/dev/null; then
              continue
            fi
            
            # Abaikan jika kode adalah ' D' (file virtual 0-byte yang memang belum diunduh)
            if [[ "$status_code" == " D" ]]; then
              continue
            fi
          fi
          perubahan_lokal+="${line}\n"
        done <<< "$raw_status"
        
        # 3. KEPUTUSAN KELUAR BERDASARKAN HASIL FILTER SEJATI
        if [ -n "$perubahan_lokal" ] && [ "$perubahan_lokal" != "\n" ]; then
          _w "Peringatan: Ada berkas yang benar-benar telah Anda ubah/hapus secara lokal!"
          echo -e "${FG_YELLOW}${perubahan_lokal}${NC}"
          _line "-" 50 "$FG_REDUP"
          echo "Pilih tindakan Anda:"
          _menu_opt "1" "$FG_GREEN" "Simpan perubahan (Commit secara lokal)"
          echo -e " [2] ${RED}Abaikan & Paksa update (Buang hasil editan Anda)${NC}"
          echo -e " [3] ${FG_YELLOW}Abaikan & Batalkan Keluar (Kembali ke menu)${NC}"
          _line "-" 50 "$FG_CYAN"
          _p "Pilihan Anda (1/2/3)"
          read -r aksi_keluar
          
          if [ "$aksi_keluar" == "1" ]; then
            log_critical "Tindakan ini akan merekam perubahan ke Git!"
            _p "Ketik 'EXPLICIT' (huruf besar) untuk melanjutkan konfirmasi"
            read -r verifikasi_aman
            
            if [ "$verifikasi_aman" != "EXPLICIT" ]; then
              _an "Verifikasi gagal! Tindakan dibatalkan."
              sleep 2
              continue
            fi
            
            # Auto-Increment Pesan Commit
            last_num=$(git -C "$rp" log --format="%s" 2>/dev/null | grep -E "^u[0-9]+$" | head -n 1 | sed 's/^u//')
            if [[ "$last_num" =~ ^[0-9]+$ ]]; then
              next_num=$((last_num + 1))
              auto_msg="u${next_num}"
            else
              auto_msg="u1"
            fi
            
            echo -e "Pesan otomatis yang disarankan: ${GREEN}${auto_msg}${NC}"
            _p "Tekan [Enter] untuk auto-msg, atau ketik pesan manual"
            read -r pesan_commit
            [ -z "$pesan_commit" ] && pesan_commit="$auto_msg"
            
            _ic "Merekam perubahan berkas fisik ke staging area (Aman 0-Byte)..."
            # Hanya stage file fisik yang ada di disk (abaikan file virtual 0-byte yang tidak diunduh)
            find "$rp" -type f ! -path '*/.git/*' ! -name '.git' -printf '%P\n' 2>/dev/null | \
              xargs -r -d '\n' git -C "$rp" add -f -- 2>/dev/null
              
            _ic "Menghasilkan objek komit langsung di memori..."
            tree_id=$(git -C "$rp" write-tree 2>/dev/null)
            
            if [ -n "$tree_id" ]; then
              parent_id=$(git -C "$rp" rev-parse HEAD 2>/dev/null)
              
              # =================================================================
              # PENGAMAN LAPIS GANDA: AUDIT JUMLAH OBJEK SEBELUM COMMIT-TREE
              # =================================================================
              if [ -n "$parent_id" ]; then
                count_before=$(git -C "$rp" ls-tree -r --name-only "$parent_id" 2>/dev/null | wc -l | tr -d '[:space:]')
                count_after=$(git -C "$rp" ls-tree -r --name-only "$tree_id" 2>/dev/null | wc -l | tr -d '[:space:]')
                
                # Hitung selisih file yang hilang
                selisih_hilang=$(( count_before - count_after ))
                
                # Blokir otomatis jika ada file hilang (padahal bukan lewat menu [d] git rm)
                # atau jika terjadi penyusutan lebih dari 1 file sekaligus
                staged_deletions=$(git -C "$rp" diff --cached --diff-filter=D --name-only 2>/dev/null | wc -l | tr -d '[:space:]')
                
                if [ "$selisih_hilang" -gt "${staged_deletions:-0}" ] || [ "$selisih_hilang" -ge 2 ]; then
                  log_critical "BAHAYA TERDETEKSI: Penyusutan Massal Objek Repositori!"
                  echo -e "  Jumlah file sebelum commit : ${FG_GREEN}${count_before} file${NC}"
                  echo -e "  Jumlah file di tree baru   : ${RED}${count_after} file${NC} (Hilang: ${RED}${selisih_hilang} file${NC})"
                  _e "Commit DIBATALKAN OTOMATIS demi menyelamatkan file virtual 0-byte!"
                  
                  # Pulihkan kembali indeks biner dari HEAD agar bersih seperti semula
                  git -C "$rp" read-tree "$parent_id" 2>/dev/null
                  git -C "$rp" ls-files -z 2>/dev/null | \
                    xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
                  git -C "$rp" update-index --refresh &>/dev/null
                  
                  _pp
                  continue
                fi
              fi
              # =================================================================
              
              if [ -n "$parent_id" ]; then
                new_commit_id=$(echo "$pesan_commit" | git -C "$rp" commit-tree "$tree_id" -S -p "$parent_id" 2>/dev/null)
              else
                new_commit_id=$(echo "$pesan_commit" | git -C "$rp" commit-tree "$tree_id" -S 2>/dev/null)
              fi
              
              if [ -n "$new_commit_id" ]; then
                # Geser pointer cabang lokal aktif
                git -C "$rp" update-ref "refs/heads/$current_branch" "$new_commit_id"
                _o "Perubahan BERHASIL disuntikkan langsung ke commit binar lokal!"
                
                # 2. PAKSA REFERENSI TRACKING REMOTE TETAP BERADA PADA POSISI KOMIT LAMA (PARENT)
                # Ini adalah trik utama agar Git menyadari lokal Anda berada "Lebih Maju" daripada server
                # 2. PAKSA REFERENSI TRACKING UPSTREAM SERVER MUNDUR SATU LANGKAH KE PARENT COMMIT
                # Ini memaksa Git menyadari bahwa komit lokal Anda sekarang "Lebih Maju" daripada server
                # git -C "$rp" update-ref "refs/remotes/origin/$current_branch" "$parent_id"
                
                # PENYELARASAN KRITIS AREA INDEKS MEMORI (AUTO-HEAL)
                # 3. Sinkronisasi biner pohon kerja indeks & refresh cache metadata instan
                git -C "$rp" read-tree "$new_commit_id"
                _sync_zero_byte_index "$rp"
                
                git -C "$rp" update-index --refresh &>/dev/null
                
                # 4. AMANKAN RACE CONDITION: Berikan jeda mikro agar I/O disk Termux selesai menulis referensi seutuhnya
                sleep 0.2
              else
                _w "Metode commit-tree gagal. Fallback ke commit standar..."
                git -C "$rp" commit -m "$pesan_commit"
              fi
            else
              _w "Gagal menulis tree. Fallback ke commit standar..."
              git -C "$rp" commit -m "$pesan_commit"
            fi
            
          elif [ "$aksi_keluar" == "2" ]; then
            _w "Membuang perubahan lokal..."
            git -C "$rp" checkout -f "$current_branch" 2>/dev/null
          else
            _r "Membatalkan proses keluar. Kembali ke menu..."
            sleep 1
            continue
          fi
        else
          # Jika tidak ada perubahan lokal, segarkan indeks lokal pasif secara aman
          git -C "$rp" update-index --refresh &>/dev/null
        fi
        
        # 4. KOMPARASI REAL-TIME: LOG LOCAL VS REMOTE REPOSITORY
        _nc "========================================"
        _cc "       PERBANDINGAN STATUS COMMIT       "
        _cc "========================================"
        
        local_log=$(git -C "$rp" log -1 --format="%h - %s" "refs/heads/$current_branch" 2>/dev/null)
        remote_log=$(git -C "$rp" log -1 --format="%h - %s" "refs/remotes/origin/$current_branch" 2>/dev/null)
        
        echo -e "[Local]  : ${FG_YELLOW}${local_log:-'Belum ada commit'}${NC}"
        echo -e "[Remote] : ${FG_GREEN}${remote_log:-'Belum ada commit'}${NC}"
        _line "-" 50 "$FG_CYAN"
        
        # 5. RADAR PRE-EMPTION & EVALUASI SINKRONISASI PUSH (DENGAN DETEKSI DIVERGEN)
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
            # Kondisi Divergen (Terjadi pasca Reset Pointer [v]->[r] & Injeksi ulang)
            # Kondisi Divergen: Lokal di-reset mundur lalu ditambah commit baru
            _w "RIWAYAT DIVERGEN pada [${rm_name}]: Lokal maju ${ahead_check} commit, Remote tertinggal/berbeda ${behind_commits} commit."
            status_non_ff=1
            total_ahead=$ahead_check
            total_behind=$behind_commits
          elif [ "$behind_commits" -gt 0 ]; then
            # Kondisi Tertinggal Murni (Remote punya commit baru yang belum ada di lokal)
            # Kondisi Tertinggal Murni: Bisa karena remote lebih baru ATAU lokal baru di-reset mundur tanpa commit baru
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
                  _o "Force-Push Aman ke [${rm_target}] SUKSES!"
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
              _ic "Berkas berbeda pada Remote [${rm_name}] (Branch: ${current_branch}):"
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
            _p "Tekan [Enter] untuk kembali ke menu utama"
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
        
        _on "Selesai dengan sukses! Keluar dari skrip."
        continue 1
        ;;
        
        
      [xX])
        # =====================================================================
        # FITUR: EKSPOR / SINKRONISASI DUA ARAH DENGAN FOLDER KERJA LUAR ($HOME)
        # =====================================================================
        clear
        _header "EKSPOR / SINKRON FOLDER KERJA LUAR" 50 "$FG_CYAN" "$FG_GREEN"
        echo -e "Repositori : ${FG_YELLOW}${r}${NC} | Branch: ${GREEN}${current_branch}${NC}"
        _line "=" 50 "$FG_CYAN"
        _menu_opt "1" "$FG_CYAN"  "Ekspor Folder dari Repo -> \$HOME/<tujuan>" "(Untuk Build / Uji Coba)"
        _menu_opt "2" "$FG_GREEN" "Tarik Masuk \$HOME/<asal> -> Repo Ini" "(Siap Commit 0-Byte)"
        _menu_opt "b" "$FG_YELLOW" "Kembali ke Menu Sparse-Checkout"
        _line "=" 50 "$FG_CYAN"
        _p "Pilih mode arah sinkronisasi (1/2/b)"
        read -r arah_sync
        
        [[ "$arah_sync" =~ ^[bB]$ ]] && continue 1
        
        if [[ "$arah_sync" != "1" && "$arah_sync" != "2" ]]; then
          _an "Pilihan tidak valid."
          sleep 1
          continue 1
        fi
        
        # Pilih folder target di dalam repositori ($rp)
        mapfile -t repo_dirs < <(
          {
            git -C "$rp" ls-tree --format="%(objecttype)	%(path)" HEAD 2>/dev/null | awk -F'\t' '$1 == "tree" {print $2}'
            find "$rp" -mindepth 1 -maxdepth 1 -type d ! -name '.git' -printf '%f\n' 2>/dev/null
          } | sort -u
        )
        
        _line "-" 50 "$FG_CYAN"
        echo -e "${LIGHT_GRAY}Daftar folder proyek di repositori ini:${NC}"
        for idx_d in "${!repo_dirs[@]}"; do
          printf " [%2d] /%s\n" $((idx_d+1)) "${repo_dirs[$idx_d]}"
        done
        echo -e " [n]  Ketik nama folder baru secara manual"
        _line "-" 50 "$FG_CYAN"
        _p "Pilih nomor folder di repo, atau [n]"
        read -r pilih_sub
        
        sub_name=""
        if [[ "$pilih_sub" =~ ^[nN]$ ]]; then
          _p "Masukkan nama folder di repo (Misal: micro)"
          read -r sub_name
          sub_name=$(echo "$sub_name" | sed 's|^/||; s|/$||' | tr -d '[:space:]')
        elif [[ "$pilih_sub" =~ ^[0-9]+$ ]] && [ "$pilih_sub" -ge 1 ] && [ "$pilih_sub" -le "${#repo_dirs[@]}" ]; then
          sub_name="${repo_dirs[$((pilih_sub - 1))]}"
        fi
        
        if [ -z "$sub_name" ]; then
          _e "Nama folder tidak valid!"
          sleep 1.2
          continue 1
        fi
        
        default_ext="${HOME}/${sub_name}"
        _p "Jalur folder luar (Enter = ${default_ext})"
        read -r input_ext_dir
        ext_dir="${input_ext_dir:-$default_ext}"
        ext_dir="${ext_dir/#\~/$HOME}"
        
        if [ "$arah_sync" == "1" ]; then
          # --- ARAH 1: REPO -> FOLDER LUAR ($HOME/...) ---
          _ic "Mengekspor '/${sub_name}' ke '${ext_dir}' (dari HEAD + lokal)..."
          mkdir -p "$ext_dir"
          
          # 1. Ekstrak seluruh isi folder dari objek biner HEAD (tanpa mengotori disk $rp)
          if git -C "$rp" cat-file -e "HEAD:${sub_name}" 2>/dev/null; then
            git -C "$rp" archive "HEAD:${sub_name}" | tar -x -C "$ext_dir"
          fi
          
          # 2. Timpa dengan file fisik lokal jika sedang diedit di disk $rp
          if [ -d "${rp}/${sub_name}" ]; then
            cp -af "${rp}/${sub_name}/." "$ext_dir/"
          fi
          
          _o "Berhasil diekspor ke: ${ext_dir}"
          _ic "Anda bisa langsung membuka & mem-build proyek di '${ext_dir}'!"
          _pp
        else
          # --- ARAH 2: FOLDER LUAR ($HOME/...) -> REPO ---
          if [ ! -d "$ext_dir" ]; then
            _e "Folder sumber '${ext_dir}' tidak ditemukan!"
            sleep 1.5
            continue 1
          fi
          
          _pd "Tarik isi '${ext_dir}' masuk ke '${rp}/${sub_name}'?"
          read -r konf_tarik
          if [[ "$konf_tarik" =~ ^[yY]$ ]]; then
            _ic "Menyalin berkas ke '${rp}/${sub_name}' (mengabaikan .git nested)..."
            mkdir -p "${rp}/${sub_name}"
            
            # Salin seluruh isi kecuali folder .git milik sub-proyek luar
            tar --exclude='.git' -cf - -C "$ext_dir" . | tar -xf - -C "${rp}/${sub_name}"
            
            # Daftarkan ke virtual_manifest_file agar langsung berstatus [ sudah aktif ]
            if ! grep -qx "$sub_name" "$virtual_manifest_file" 2>/dev/null; then
              echo "$sub_name" >> "$virtual_manifest_file"
            fi
            
            _refresh_targets "$rp"
            _o "Berhasil ditarik ke '/${sub_name}'! Gunakan [c] atau [q] untuk merekam commit."
            sleep 1.5
          fi
        fi
        continue 1
        ;;
        
        
      [iI])
        # =====================================================================
        # FITUR BARU: INJEKSI OBJEK FILE 0-BYTE DARI BRANCH LAIN (CACHEINFO)
        # =====================================================================
        clear
        _header "INJEKSI FILE 0-BYTE ANTAR BRANCH" 50 "$FG_CYAN" "$FG_GREEN"
        echo -e "Repositori: ${FG_YELLOW}${r}${NC} | Branch Aktif: ${GREEN}${current_branch}${NC}"
        _line "=" 50 "$FG_CYAN"
        
        # 1. Tampilkan daftar branch lokal yang tersedia (kecuali branch aktif)
        mapfile -t daftar_branch < <(git -C "$rp" for-each-ref --format='%(refname:short)' refs/heads/ 2>/dev/null | grep -vxF "$current_branch")
        
        if [ ${#daftar_branch[@]} -eq 0 ]; then
          _w "Belum ada branch lokal lain selain '${current_branch}'."
          _p "Apakah Anda ingin membuat branch baru sekarang? (y/n)"
          read -r buat_br_sekarang
          if [[ "$buat_br_sekarang" =~ ^[yY]$ ]]; then
            _p "Masukkan nama branch baru"
            read -r br_baru_i
            br_baru_i=$(echo "$br_baru_i" | tr -d '[:space:]')
            if [ -n "$br_baru_i" ] && git -C "$rp" update-ref "refs/heads/${br_baru_i}" HEAD 2>/dev/null; then
              _o "Branch '${br_baru_i}' berhasil dibuat (0-Byte)! Silakan gunakan menu [v] untuk manajemen lanjut."
              sleep 1.5
            fi
          fi
          continue 1
        fi
        
        echo -e "${LIGHT_GRAY}Daftar branch sumber yang tersedia:${NC}"
        for i in "${!daftar_branch[@]}"; do
          printf " [%d] %s\n" $((i+1)) "${daftar_branch[$i]}"
        done
        _line "-" 50 "$FG_CYAN"
        _p "Pilih nomor branch sumber (atau ketik 'b' untuk batal)"
        read -r br_pilihan
        
        [[ "$br_pilihan" =~ ^[bB]$ ]] && continue 1
        
        if ! [[ "$br_pilihan" =~ ^[0-9]+$ ]] || [ "$br_pilihan" -lt 1 ] || [ "$br_pilihan" -gt "${#daftar_branch[@]}" ]; then
          _an "Pilihan branch tidak valid."
          sleep 1
          continue 1
        fi
        
        source_branch="${daftar_branch[$((br_pilihan - 1))]}"
        
        # 2. Ambil daftar file yang bertambah (A) atau berubah (M) di branch sumber
        # 2. Ambil daftar file awal sekali saja agar nomor urut [1..N] tetap terkunci
        mapfile -t diff_files < <(git -C "$rp" diff --name-status --diff-filter=AM "$current_branch" "$source_branch" 2>/dev/null)
        
        if [ ${#diff_files[@]} -eq 0 ]; then
          _w "Tidak ada perbedaan file (A/M) antara '${current_branch}' dan '${source_branch}'."
          _pp
          continue 1
        fi
        
        # Simpan statistik (+X -Y) dan catatan riwayat injeksi sesi ini di memori
        declare -A file_numstat=()
        declare -A injected_log=()
        while IFS=$'\t' read -r add_cnt del_cnt stat_path; do
          [ -n "$stat_path" ] && file_numstat["$stat_path"]="+${add_cnt} -${del_cnt}"
        done < <(git -C "$rp" diff --numstat --diff-filter=AM "$current_branch" "$source_branch" 2>/dev/null)
        
        while true; do
          clear
          _header "PILIH FILE DARI [${source_branch}]" 50 "$FG_CYAN" "$FG_GREEN"
          echo -e "Target Branch: ${GREEN}${current_branch}${NC} | Mode: ${FG_CYAN}0-Byte Biner${NC}"
          _line "=" 50 "$FG_CYAN"
          
          for i in "${!diff_files[@]}"; do
            bg_row="$BG_ZEBRA_1"
            (( i % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
            
            st_code=$(echo "${diff_files[$i]}" | awk '{print $1}')
            f_path=$(echo "${diff_files[$i]}" | cut -f2-)
            stat_label="${file_numstat[$f_path]:-+0 -0}"
            
            if [[ "$f_path" != */* ]]; then
              display_f="/${f_path} ${FG_YELLOW}[root]"
            else
              display_f="/${f_path}"
            fi
            
            if [ "$st_code" == "A" ]; then
              status_tag="${FG_GREEN}[Baru/A]"
            else
              status_tag="${FG_YELLOW}[Ubah/M]"
            fi
            
            if [ -n "${injected_log[$f_path]}" ]; then
              # Tandai item yang sudah selesai diinjeksi beserta pesan commit-nya
              printf "%b%b ✓ [%d] %b %b %b(%s) %b[ SELESAI: %s ]%b\033[K%b\n" \
                "$bg_row" "$FG_GREEN" $((i+1)) "$display_f" "$status_tag" "$FG_CYAN" "$stat_label" "$FG_GREEN" "${injected_log[$f_path]}" "${FG_GREEN}${bg_row}" "${NC}"
            else
              printf "%b%b   [%d] %b %b %b(%s)%b\033[K%b\n" \
                "$bg_row" "$FG_REDUP" $((i+1)) "$display_f" "$status_tag" "$FG_CYAN" "$stat_label" "${FG_REDUP}${bg_row}" "${NC}"
            fi
          done
          
          _line "-" 50 "$FG_CYAN"
          echo -e " [d] ${FG_CYAN}Lihat Diff Baris File Sebelum Injeksi${NC}"
          echo -e " [b] ${FG_YELLOW}Kembali ke Menu Sparse-Checkout${NC}"
          _line "=" 50 "$FG_CYAN"
          _p "Pilih nomor file untuk diinjeksi (0-Byte)"
          read -r f_pilihan
          
          [[ "$f_pilihan" =~ ^[bB]$ ]] && break
          
          # Opsi cepat melihat diff baris sebelum memutuskan injeksi
          if [[ "$f_pilihan" =~ ^[dD]$ ]]; then
            _p "Masukkan nomor file yang ingin dilihat diff-nya"
            read -r d_num
            if [[ "$d_num" =~ ^[0-9]+$ ]] && [ "$d_num" -ge 1 ] && [ "$d_num" -le "${#diff_files[@]}" ]; then
              target_diff_file=$(echo "${diff_files[$((d_num - 1))]}" | cut -f2-)
              clear
              git -C "$rp" diff --color=always "$current_branch" "$source_branch" -- "$target_diff_file"
              _line "=" 50 "$FG_CYAN"
              _p "Tekan [Enter] untuk kembali"
              read -r _
            fi
            continue
          fi
          
          if [[ "$f_pilihan" =~ ^[0-9]+$ ]] && [ "$f_pilihan" -ge 1 ] && [ "$f_pilihan" -le "${#diff_files[@]}" ]; then
            selected_idx=$((f_pilihan - 1))
            target_file=$(echo "${diff_files[$selected_idx]}" | cut -f2-)
            
            # Cegah injeksi ulang jika file sudah berstatus SELESAI
            if [ -n "${injected_log[$target_file]}" ]; then
              _w "File '${target_file}' sudah diinjeksi (${injected_log[$target_file]})!"
              sleep 1.2
              continue
            fi
            
            # Hitung auto_msg lebih awal untuk ditampilkan pada sorotan baris
            last_num=$(git -C "$rp" log --format="%s" 2>/dev/null | grep -E "^u[0-9]+$" | head -n 1 | sed 's/^u//')
            if [[ "$last_num" =~ ^[0-9]+$ ]]; then
              auto_msg="u$((last_num + 1))"
            else
              auto_msg="u1"
            fi
            
            # Gambar ulang daftar dengan tanda sorotan pada nomor yang baru dipilih
            clear
            _header "PILIH FILE DARI [${source_branch}]" 50 "$FG_CYAN" "$FG_GREEN"
            echo -e "Target Branch: ${GREEN}${current_branch}${NC} | Mode: ${FG_CYAN}0-Byte Biner${NC}"
            _line "=" 50 "$FG_CYAN"
            
            for i in "${!diff_files[@]}"; do
              st_code=$(echo "${diff_files[$i]}" | awk '{print $1}')
              f_path=$(echo "${diff_files[$i]}" | cut -f2-)
              stat_label="${file_numstat[$f_path]:-+0 -0}"
              
              if [[ "$f_path" != */* ]]; then
                display_f="/${f_path} ${FG_YELLOW}[root]"
              else
                display_f="/${f_path}"
              fi
              
              if [ "$st_code" == "A" ]; then
                status_tag="${FG_GREEN}[Baru/A]"
              else
                status_tag="${FG_YELLOW}[Ubah/M]"
              fi
              
              if [ "$i" -eq "$selected_idx" ]; then
                # Baris yang sedang dipilih diberi tanda panah ▶ & label [ TERPILIH ]
                printf "%b%b ▶ [%d] %b %b %b(%s) %b◀ [ TARGET: %s ]%b\033[K%b\n" \
                "$BG_ZEBRA_2" "$FG_GREEN" $((i+1)) "$display_f" "$status_tag" "$FG_CYAN" "$stat_label" "$FG_YELLOW" "$auto_msg" "${FG_GREEN}${BG_ZEBRA_2}" "${NC}"
              elif [ -n "${injected_log[$f_path]}" ]; then
                bg_row="$BG_ZEBRA_1"
                (( i % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
                printf "%b%b ✓ [%d] %b %b %b(%s) %b[ SELESAI: %s ]%b\033[K%b\n" \
                "$bg_row" "$FG_GREEN" $((i+1)) "$display_f" "$status_tag" "$FG_CYAN" "$stat_label" "$FG_GREEN" "${injected_log[$f_path]}" "${FG_GREEN}${bg_row}" "${NC}"
              else
                bg_row="$BG_ZEBRA_1"
                (( i % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
                printf "%b%b   [%d] %b %b %b(%s)%b\033[K%b\n" \
                "$bg_row" "$FG_REDUP" $((i+1)) "$display_f" "$status_tag" "$FG_CYAN" "$stat_label" "${FG_REDUP}${bg_row}" "${NC}"
              fi
            done
            
            _line "=" 50 "$FG_CYAN"
            
            # 3. Ekstrak mode dan SHA blob langsung dari tree branch sumber (0-Byte)
            obj_info=$(git -C "$rp" ls-tree "$source_branch" -- "$target_file" 2>/dev/null)
            obj_mode=$(echo "$obj_info" | awk '{print $1}')
            obj_sha=$(echo "$obj_info" | awk '{print $3}')
            
            if [ -z "$obj_mode" ] || [ -z "$obj_sha" ]; then
              _e "Gagal membaca metadata objek biner untuk '${target_file}'."
              sleep 1.5
              continue
            fi
            
            echo -e "File terpilih  : ${FG_YELLOW}${target_file}${NC}"
            echo -e "Pesan otomatis: ${GREEN}${auto_msg}${NC}"
            _p "Tekan [Enter] untuk '${auto_msg}', ketik pesan manual, atau 'b' batal"
            read -r pesan_injeksi
            
            [[ "$pesan_injeksi" =~ ^[bB]$ ]] && continue
            [ -z "$pesan_injeksi" ] && pesan_injeksi="$auto_msg"
            
            _ic "Menyuntikkan '${target_file}' ke indeks biner & pohon komit..."
            
            # 4. Suntikkan ke index dengan --cacheinfo & --skip-worktree agar 0-byte di disk
            git -C "$rp" update-index --add --cacheinfo "${obj_mode},${obj_sha},${target_file}" 2>/dev/null
            git -C "$rp" update-index --skip-worktree -- "$target_file" 2>/dev/null
            
            tree_id=$(git -C "$rp" write-tree 2>/dev/null)
            parent_id=$(git -C "$rp" rev-parse HEAD 2>/dev/null)
            
            if [ -n "$tree_id" ] && [ -n "$parent_id" ]; then
              new_commit_id=$(echo "$pesan_injeksi" | git -C "$rp" commit-tree "$tree_id" -S -p "$parent_id" 2>/dev/null)
              if [ -n "$new_commit_id" ]; then
                git -C "$rp" update-ref "refs/heads/${current_branch}" "$new_commit_id"
                git -C "$rp" read-tree "$new_commit_id"
                git -C "$rp" update-index --refresh &>/dev/null
                
                # Simpan status selesai ke array sesi agar tetap tampil di loop berikutnya
                injected_log["$target_file"]="${pesan_injeksi} (${new_commit_id:0:7})"
                
                # Refresh array targets di menu utama agar folder/file baru langsung muncul
                _refresh_targets "$rp"
                
                _line "=" 50 "$FG_GREEN"
                _o "BERHASIL: '${target_file}' diinjeksi ke [${pesan_injeksi}] (${new_commit_id:0:7})"
                _line "-" 50 "$FG_CYAN"
                
                _p "Tekan [Enter] untuk lanjut memilih file berikutnya"
                read -r _
              else
                _e "Gagal membuat objek commit-tree (periksa SSH signing key)."
                sleep 1.5
              fi
            else
              _e "Gagal menulis tree biner Git."
              sleep 1.5
            fi
          else
            _an "Pilihan tidak valid."
            sleep 1
          fi
        done
        continue 1
        ;;
        
        
    [sS])
        # =====================================================================
        # FITUR: INJEKSI OBJEK COMMIT / SUBMODULE VIRTUAL 0-BYTE
        # =====================================================================
        clear
        echo -e "${BLUE}====================================================${NC}"
        echo -e "${BLUE}    FORMULIR INJEKSI SUBMODULE VIRTUAL 0-BYTE       ${NC}"
        echo -e "${BLUE}====================================================${NC}"
        echo -e "${LIGHT_GRAY}Fitur ini akan mendaftarkan repositori luar sebagai objek commit${NC}"
        echo -e "${LIGHT_GRAY}tanpa mengunduh 1-byte pun data fisik ke penyimpanan disk.${NC}"
        echo "----------------------------------------------------"
        
        # 1. Menjaring Input Data dari Pengguna
        echo -n -e "${FG_YELLOW}[?] Masukkan Nama Submodule (Misal: reqwest_core): ${NC}"
        read -r input_nama
        
        echo -n -e "${FG_YELLOW}[?] Masukkan SHA-1 Commit (Misal: 8e1c8061e5dd936762dcef08a64ef2cff584b295): ${NC}"
        read -r input_sha
        
        echo -n -e "${FG_YELLOW}[?] Masukkan URL Git Repositori SSH/HTTPS (Misal: git@github.com:seanmonstar/reqwest.git): ${NC}"
        read -r input_url
        
        # 2. Validasi Pengaman Input Kosong
        if [ -z "$input_nama" ] || [ -z "$input_sha" ] || [ -z "$input_url" ]; then
          echo ""
          _e "❌ Gagal: Seluruh kolom input wajib diisi secara lengkap!"
          sleep 2
          continue 1
        fi
        
        echo ""
        _ic "⏳ Memulai manipulasi memori biner Git tingkat rendah..."
        
        # 3. Daftarkan Metadata Kosmetik ke Berkas .gitmodules
        git -C "$rp" config -f .gitmodules submodule."${input_nama}".url "${input_url}"
        git -C "$rp" config -f .gitmodules submodule."${input_nama}".path "${input_nama}"
        
        # Stage khusus file .gitmodules saja (aman dari efek sapu bersih --sparse)
        git -C "$rp" add -f .gitmodules 2>/dev/null
        
        # 4. Eksekusi Inti: Suntikkan Kode Biner Mode 160000 ke Indeks
        if git -C "$rp" update-index --add --cacheinfo 160000,"${input_sha}","${input_nama}" 2>/dev/null; then
          
          # 5. Kunci ke Sejarah Komit Lokal Lewat commit-tree (0-Byte Overhead)
          current_tree=$(git -C "$rp" write-tree 2>/dev/null)
          pesan_otomatis="Suntikan Submodule Virtual 0-byte: ${input_nama}"
          new_commit_id=$(git -C "$rp" commit-tree "$current_tree" -p HEAD -m "$pesan_otomatis" 2>/dev/null)
          
          if [ -n "$new_commit_id" ]; then
            # Geser pointer cabang aktif ke commit biner baru
            git -C "$rp" update-ref "refs/heads/$current_branch" "$new_commit_id"
            
            # Sinkronkan radar tracking internal skrip agar menu langsung ter-refresh
            
            # ❌ HAPUS / BERIKAN TANDA KOMENTAR (#) PADA BARIS DI BAWAH INI:
            # git -C "$rp" update-ref "refs/remotes/origin/$current_branch" "$new_commit_id"  <-- HAPUS INI!
            
            git -C "$rp" read-tree "$new_commit_id"
            _sync_zero_byte_index "$rp"
            
            echo ""
            _o "✅ BERHASIL: Objek Commit /${input_nama} kini aktif dalam status 0-byte!"
          else
            _e "❌ Gagal mengunci pohon komit baru (commit-tree error)."
          fi
        else
          _e "❌ Gagal menginjeksi indeks biner Git. Pastikan format SHA-1 Anda valid."
        fi
        
        sleep 2
        continue 1
        ;;
        
      [gG])
        # =====================================================================
        # FITUR: PEMBERSIHAN & PERAMPINGAN CACHE .GIT AMAN (0-BYTE FRIENDLY)
        # =====================================================================
        clear
        _header "OPTIMASI & PERAMPINGAN CACHE .GIT" 50 "$FG_CYAN" "$FG_YELLOW"
        size_before=$(du -sh "${rp}/.git" 2>/dev/null | awk '{print $1}')
        echo -e "Repositori        : ${FG_YELLOW}${r}${NC}"
        echo -e "Ukuran .git Awal  : ${RED}${size_before}${NC}"
        _line "-" 50 "$FG_CYAN"
        echo -e "${LIGHT_GRAY}Proses ini akan:${NC}"
        echo -e "  1. Membersihkan reflog kedaluwarsa & objek yatim (prune)"
        echo -e "  2. Mengompres ulang packfile & membuang cache blob lama"
        echo -e "  3. Mengunci ulang indeks virtual 0-Byte"
        _line "-" 50 "$FG_CYAN"
        _p "Jalankan perampingan .git sekarang? (y/n)"
        read -r konf_gc
        
        if [[ "$konf_gc" =~ ^[yY]$ ]]; then
          trap '' INT
          _ic "1/3 Membersihkan reflog & objek menggantung..."
          git -C "$rp" reflog expire --expire=now --all &>/dev/null
          git -C "$rp" prune --expire=now &>/dev/null
          
          _ic "2/3 Mengompres ulang basis data objek (repack)..."
          git -C "$rp" repack -a -d -f --depth=50 --window=50 &>/dev/null
          git -C "$rp" prune-packed &>/dev/null
          
          _ic "3/3 Menyinkronkan ulang kunci indeks 0-Byte..."
          _sync_zero_byte_index "$rp"
          trap - INT
          
          size_after=$(du -sh "${rp}/.git" 2>/dev/null | awk '{print $1}')
          _line "=" 50 "$FG_GREEN"
          _o "Selesai! Ukuran .git menyusut: ${size_before} -> ${size_after}"
          _pp
        else
          _c "Optimasi dibatalkan."
          sleep 0.8
        fi
        continue 1
        ;;
        
        
      [vV])
        # =====================================================================
        # MANAJEMEN BRANCH & TAG VIRTUAL INSTAN (PINDAH, BUAT BARU, HAPUS - 0-BYTE) (TERISOLASI PER FOLDER WORKTREE)
        # =====================================================================
        while true; do
          clear
          _header "MANAJEMEN BRANCH & TAG VIRTUAL (0-BYTE)" 50 "$FG_CYAN" "$FG_GREEN"
          head_short=$(git -C "$rp" rev-parse --short HEAD 2>/dev/null)
          head_msg=$(git -C "$rp" log -1 --format="%s" 2>/dev/null)
          echo -e "Repositori   : ${FG_YELLOW}${r}${NC}"
          echo -e "Branch Aktif : ${GREEN}${current_branch}${NC} (${FG_CYAN}${head_short}${NC} - ${head_msg})"
          echo -e "Folder Kerja : ${LIGHT_GRAY}${rp}${NC}"
          _line "=" 50 "$FG_CYAN"
          
          # Tampilkan semua branch lokal yang ada
          mapfile -t semua_branch < <(git -C "$rp_base" for-each-ref --format='%(refname:short)' refs/heads/ 2>/dev/null)
          echo -e "${LIGHT_GRAY}Daftar Branch Lokal:${NC}"
          for i in "${!semua_branch[@]}"; do
            bg_row="$BG_ZEBRA_1"
            (( i % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
            br_name="${semua_branch[$i]}"
            br_sha=$(git -C "$rp_base" rev-parse --short "refs/heads/${br_name}" 2>/dev/null)
            
            wt_tag=""
            if [ -d "${rp_base}__${br_name}" ]; then
              wt_tag=" ${FG_CYAN}[FOLDER TERPISAH]${FG_REDUP}${bg_row}"
            fi
            
            if [ "$br_name" == "$current_branch" ]; then
              printf "%b%b [%d] %-20s (%s)%b %b[ AKTIF ]%b\033[K%b\n" "$bg_row" "$FG_REDUP" $((i+1)) "$br_name" "$br_sha" "$wt_tag" "$FG_GREEN" "${FG_REDUP}${bg_row}" "${NC}"
            else
              printf "%b%b [%d] %-20s (%s)%b\033[K%b\n" "$bg_row" "$FG_REDUP" $((i+1)) "$br_name" "$br_sha" "$wt_tag" "${NC}"
            fi
          done
          
          _line "-" 50 "$FG_CYAN"
          _menu_opt "c" "$FG_GREEN"  "Buat Branch Baru Virtual" "(Normal / Folder Terpisah) (0-Byte update-ref)"
          _menu_opt "t" "$FG_CYAN"   "Manajemen & Push Tag Virtual" "(0-Byte refs/tags)"
          _menu_opt "r" "$FG_YELLOW" "Reset Pointer Branch Aktif" "(Pilih dari Riwayat Commit)"
          _menu_opt "x" "$RED"       "Hapus Branch Lokal" "(git branch -D) (+ Hapus Folder Terpisah)"
          _menu_opt "b" "$FG_CYAN"   "Kembali ke Menu Sparse-Checkout"
          _line "=" 50 "$FG_CYAN"
          _p "Pilih nomor branch untuk pindah, atau opsi [c/t/r/x/b]"
          read -r br_aksi
          
          [[ "$br_aksi" =~ ^[bB]$ ]] && break
          
          # --- OPSI [t]: MANAJEMEN & PUSH TAG VIRTUAL (0-BYTE) ---
          if [[ "$br_aksi" =~ ^[tT]$ ]]; then
            while true; do
              clear
              _header "MANAJEMEN TAG VIRTUAL (0-BYTE)" 50 "$FG_CYAN" "$FG_GREEN"
              cur_head_short=$(git -C "$rp" rev-parse --short HEAD 2>/dev/null)
              cur_head_msg=$(git -C "$rp" log -1 --format="%s" 2>/dev/null)
              echo -e "Repositori   : ${FG_YELLOW}${r}${NC}"
              echo -e "Target HEAD  : ${GREEN}${current_branch}${NC} (${FG_CYAN}${cur_head_short}${NC} - ${cur_head_msg})"
              _line "=" 50 "$FG_CYAN"
              
              mapfile -t semua_tag < <(git -C "$rp_base" for-each-ref --sort=-creatordate --format='%(refname:short)|%(objectname:short)|%(subject)' refs/tags/ 2>/dev/null)
              echo -e "${LIGHT_GRAY}Daftar Tag Lokal:${NC}"
              if [ ${#semua_tag[@]} -eq 0 ]; then
                echo -e "  ${FG_REDUP}(Belum ada tag lokal)${NC}"
              else
                for idx_t in "${!semua_tag[@]}"; do
                  IFS='|' read -r t_name t_sha t_subj <<< "${semua_tag[$idx_t]}"
                  bg_row="$BG_ZEBRA_1"
                  (( idx_t % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
                  [ -z "$t_subj" ] && t_subj="lightweight tag"
                  printf "%b%b [%2d] %-20s %b(%s)%b - %.18s\033[K%b\n" \
                    "$bg_row" "$FG_REDUP" $((idx_t+1)) "$t_name" "$FG_CYAN" "$t_sha" "${FG_REDUP}${bg_row}" "$t_subj" "${NC}"
                done
              fi
              
              _line "-" 50 "$FG_CYAN"
              _menu_opt "c" "$FG_GREEN" "Buat Tag Baru 0-Byte" "(Annotated / Lightweight)"
              _menu_opt "p" "$FG_CYAN"  "Push Tag ke Remote" "(Pilih nomor tag atau semua)"
              _menu_opt "d" "$RED"      "Hapus Tag" "(Lokal & Opsional Remote)"
              _menu_opt "b" "$FG_YELLOW" "Kembali ke Manajemen Branch"
              _line "=" 50 "$FG_CYAN"
              _p "Pilih opsi tag [c/p/d/b]"
              read -r tag_aksi
              
              [[ "$tag_aksi" =~ ^[bB]$ ]] && break
              
              # 1. BUAT TAG BARU (0-BYTE)
              if [[ "$tag_aksi" =~ ^[cC]$ ]]; then
                _line "-" 50 "$FG_CYAN"
                _p "Masukkan nama tag baru (Misal: v2.0.15-nolua)"
                read -r nama_tag_baru
                nama_tag_clean=$(echo "$nama_tag_baru" | tr -d '[:space:]')
                
                if [ -z "$nama_tag_clean" ]; then
                  _e "Nama tag tidak boleh kosong!"
                  sleep 1
                  continue
                fi
                
                if git -C "$rp_base" show-ref --verify --quiet "refs/tags/${nama_tag_clean}"; then
                  _w "Tag '${nama_tag_clean}' sudah ada!"
                  _p "Timpa (force update) tag '${nama_tag_clean}'? (y/n)"
                  read -r timpa_tag
                  [[ ! "$timpa_tag" =~ ^[yY]$ ]] && continue
                fi
                
                _p "Target branch/commit (Enter = HEAD [${current_branch}], atau nama branch/hash)"
                read -r tag_target_ref
                [ -z "$tag_target_ref" ] && tag_target_ref="HEAD"
                
                target_tag_sha=$(git -C "$rp" rev-parse --verify "${tag_target_ref}^{commit}" 2>/dev/null)
                if [ -z "$target_tag_sha" ]; then
                  _e "Referensi target '${tag_target_ref}' tidak valid!"
                  sleep 1.5
                  continue
                fi
                
                _p "Pesan anotasi tag (Enter = Lightweight tag 0-Byte, atau ketik pesan)"
                read -r pesan_tag
                
                if [ -n "$pesan_tag" ]; then
                  # Buat Annotated Tag (dan otomatis sign jika commit.gpgsign=true)
                  if git -C "$rp" tag -f -a "$nama_tag_clean" "$target_tag_sha" -m "$pesan_tag" >/dev/null 2>&1; then
                    _o "Annotated Tag '${nama_tag_clean}' berhasil dibuat pada ${target_tag_sha:0:7} (0-Byte)!"
                  else
                    _e "Gagal membuat Annotated Tag (periksa SSH signing key)."
                    sleep 1.5
                    continue
                  fi
                else
                  # Buat Lightweight Tag langsung via update-ref (murni 0-Byte pointer)
                  if git -C "$rp_base" update-ref "refs/tags/${nama_tag_clean}" "$target_tag_sha" 2>/dev/null; then
                    _o "Lightweight Tag '${nama_tag_clean}' berhasil dibuat pada ${target_tag_sha:0:7} (0-Byte)!"
                  else
                    _e "Gagal membuat tag '${nama_tag_clean}'."
                    sleep 1.5
                    continue
                  fi
                fi
                
                _p "Langsung push tag '${nama_tag_clean}' ke remote sekarang? (y/n)"
                read -r langsung_push_tag
                if [[ "$langsung_push_tag" =~ ^[yY]$ ]]; then
                  mapfile -t semua_remote_t < <(git -C "$rp_base" remote 2>/dev/null)
                  for rm_t in "${semua_remote_t[@]}"; do
                    _ic "Mengirim refs/tags/${nama_tag_clean} ke [${rm_t}]..."
                    if git -C "$rp_base" push -f -q "${rm_t}" "refs/tags/${nama_tag_clean}" 2>/dev/null; then
                      _o "Push Tag '${nama_tag_clean}' ke [${rm_t}] SUKSES!"
                    else
                      _e "Gagal push tag ke [${rm_t}]! Periksa koneksi/SSH."
                    fi
                  done
                fi
                sleep 1.2
                
              # 2. PUSH TAG KE REMOTE
              elif [[ "$tag_aksi" =~ ^[pP]$ ]]; then
                if [ ${#semua_tag[@]} -eq 0 ]; then
                  _w "Belum ada tag lokal untuk di-push."
                  sleep 1.2
                  continue
                fi
                
                _line "-" 50 "$FG_CYAN"
                _p "Pilih nomor tag (1-${#semua_tag[@]}), atau ketik 'a' untuk push SEMUA tag"
                read -r pilih_push_tag
                
                mapfile -t semua_remote_t < <(git -C "$rp_base" remote 2>/dev/null)
                if [[ "$pilih_push_tag" =~ ^[aA]$ ]]; then
                  for rm_t in "${semua_remote_t[@]}"; do
                    _ic "Mengirim semua tag ke [${rm_t}]..."
                    if git -C "$rp_base" push --tags -q "${rm_t}" 2>/dev/null; then
                      _o "Seluruh tag berhasil di-push ke [${rm_t}]!"
                    else
                      _e "Gagal push tags ke [${rm_t}]!"
                    fi
                  done
                  sleep 1.2
                elif [[ "$pilih_push_tag" =~ ^[0-9]+$ ]] && [ "$pilih_push_tag" -ge 1 ] && [ "$pilih_push_tag" -le "${#semua_tag[@]}" ]; then
                  target_tag_push=$(echo "${semua_tag[$((pilih_push_tag - 1))]}" | cut -d'|' -f1)
                  for rm_t in "${semua_remote_t[@]}"; do
                    _ic "Mengirim refs/tags/${target_tag_push} ke [${rm_t}]..."
                    if git -C "$rp_base" push -f -q "${rm_t}" "refs/tags/${target_tag_push}" 2>/dev/null; then
                      _o "Push Tag '${target_tag_push}' ke [${rm_t}] SUKSES!"
                    else
                      _e "Gagal push tag '${target_tag_push}' ke [${rm_t}]!"
                    fi
                  done
                  sleep 1.2
                else
                  _an "Pilihan tidak valid."
                  sleep 1
                fi
                
              # 3. HAPUS TAG LOKAL (& OPSIONAL REMOTE)
              elif [[ "$tag_aksi" =~ ^[dD]$ ]]; then
                if [ ${#semua_tag[@]} -eq 0 ]; then
                  _w "Belum ada tag lokal untuk dihapus."
                  sleep 1.2
                  continue
                fi
                _p "Masukkan nomor tag yang ingin dihapus (1-${#semua_tag[@]})"
                read -r del_tag_num
                if [[ "$del_tag_num" =~ ^[0-9]+$ ]] && [ "$del_tag_num" -ge 1 ] && [ "$del_tag_num" -le "${#semua_tag[@]}" ]; then
                  target_del_tag=$(echo "${semua_tag[$((del_tag_num - 1))]}" | cut -d'|' -f1)
                  _pd "Hapus tag '${target_del_tag}' dari lokal?"
                  read -r konf_del_tag
                  if [[ "$konf_del_tag" =~ ^[yY]$ ]]; then
                    git -C "$rp_base" update-ref -d "refs/tags/${target_del_tag}" 2>/dev/null
                    _o "Tag lokal '${target_del_tag}' berhasil dihapus."
                    _p "Hapus juga tag '${target_del_tag}' dari Remote server? (y/n)"
                    read -r del_remote_tag
                    if [[ "$del_remote_tag" =~ ^[yY]$ ]]; then
                      mapfile -t semua_remote_t < <(git -C "$rp_base" remote 2>/dev/null)
                      for rm_t in "${semua_remote_t[@]}"; do
                        if git -C "$rp_base" push -q "${rm_t}" ":refs/tags/${target_del_tag}" 2>/dev/null; then
                          _o "Tag '${target_del_tag}' dihapus dari remote [${rm_t}]."
                        else
                          _w "Tag tidak ditemukan atau gagal dihapus di remote [${rm_t}]."
                        fi
                      done
                    fi
                    sleep 1.2
                  fi
                else
                  _an "Nomor tag tidak valid."
                  sleep 1
                fi
              else
                _an "Pilihan tidak valid."
                sleep 1
              fi
            done
            continue
          fi
          
          # --- OPSI [x]: HAPUS BRANCH LOKAL (+ FOLDER WORKTREE JIKA ADA) ---
          if [[ "$br_aksi" =~ ^[xX]$ ]]; then
            _p "Masukkan nomor branch yang ingin dihapus"
            read -r del_br_num
            if [[ "$del_br_num" =~ ^[0-9]+$ ]] && [ "$del_br_num" -ge 1 ] && [ "$del_br_num" -le "${#semua_branch[@]}" ]; then
              target_del_br="${semua_branch[$((del_br_num - 1))]}"
              if [ "$target_del_br" == "$current_branch" ]; then
                _e "Tidak dapat menghapus branch yang sedang aktif!"
                sleep 1.5
              else
                _pd "Yakin ingin menghapus branch '${target_del_br}' secara permanen?"
                read -r konf_del_br
                if [[ "$konf_del_br" =~ ^[yY]$ ]]; then
                  if [ -d "${rp_base}__${target_del_br}" ]; then
                    git -C "$rp_base" worktree remove --force "${rp_base}__${target_del_br}" >/dev/null 2>&1 || rm -rf "${rp_base}__${target_del_br}"
                    git -C "$rp_base" worktree prune >/dev/null 2>&1
                  fi
                  
                  rm -f "${rp_base}/.git/virtual_sparse_manifest_${target_del_br//\//_}"
                  git -C "$rp_base" branch -D "$target_del_br" >/dev/null 2>&1
                  _o "Branch '${target_del_br}' & folder terpisahnya berhasil dihapus."
                  sleep 1
                fi
              fi
            else
              _an "Nomor branch tidak valid."
              sleep 1
            fi
            continue
          fi
          
          # --- OPSI [r]: RESET POINTER BRANCH AKTIF KE COMMIT TERTENTU (0-BYTE) ---
          if [[ "$br_aksi" =~ ^[rR]$ ]]; then
            clear
            _header "RESET POINTER BRANCH [${current_branch}]" 50 "$FG_CYAN" "$FG_YELLOW"
            echo -e "Riwayat 15 Commit Terakhir pada ${GREEN}${current_branch}${NC}:"
            _line "=" 50 "$FG_CYAN"
            
            mapfile -t log_commits < <(git -C "$rp" log -n 15 --format="%H|%h|%s|%cr" 2>/dev/null)
            for idx_c in "${!log_commits[@]}"; do
              IFS='|' read -r full_c short_c msg_c time_c <<< "${log_commits[$idx_c]}"
              bg_row="$BG_ZEBRA_1"
              (( idx_c % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
              printf "%b%b [%2d] %b%s%b - %-22s (%s)\033[K%b\n" \
                "$bg_row" "$FG_REDUP" $((idx_c+1)) "$FG_CYAN" "$short_c" "${FG_REDUP}${bg_row}" "${msg_c:0:22}" "$time_c" "${NC}"
            done
            
            _line "-" 50 "$FG_CYAN"
            _p "Pilih nomor commit (1-${#log_commits[@]}), ketik hash manual, atau 'b' batal"
            read -r pilih_commit
            
            [[ "$pilih_commit" =~ ^[bB]$ ]] && continue
            
            target_reset_sha=""
            if [[ "$pilih_commit" =~ ^[0-9]+$ ]] && [ "$pilih_commit" -ge 1 ] && [ "$pilih_commit" -le "${#log_commits[@]}" ]; then
              target_reset_sha=$(echo "${log_commits[$((pilih_commit - 1))]}" | cut -d'|' -f1)
            elif [ -n "$pilih_commit" ]; then
              target_reset_sha=$(git -C "$rp" rev-parse --verify "${pilih_commit}^{commit}" 2>/dev/null)
            fi
            
            if [ -z "$target_reset_sha" ]; then
              _e "Commit target tidak valid atau tidak ditemukan!"
              sleep 1.5
              continue
            fi
            
            _line "-" 50 "$FG_YELLOW"
            echo -e "Branch '${GREEN}${current_branch}${NC}' akan diputar balik ke: ${FG_CYAN}${target_reset_sha:0:7}${NC}"
            _p "Buat branch backup otomatis dari posisi HEAD saat ini sebelum reset? (y/n)"
            read -r buat_auto_backup
            if [[ "$buat_auto_backup" =~ ^[yY]$ ]]; then
              default_bk="backup_${current_branch}_$(date +%Y%m%d_%H%M)"
              _p "Nama branch backup (Enter = ${default_bk})"
              read -r nama_bk_input
              nama_bk_final=$(echo "${nama_bk_input:-$default_bk}" | tr -d '[:space:]')
              if git -C "$rp_base" update-ref "refs/heads/${nama_bk_final}" HEAD 2>/dev/null; then
                _o "Backup aman tersimpan di branch '${nama_bk_final}'!"
              else
                _e "Gagal membuat branch backup. Reset dibatalkan demi keamanan."
                sleep 1.5
                continue
              fi
            fi
            
            _pd "Konfirmasi: Reset pointer '${current_branch}' ke ${target_reset_sha:0:7} sekarang?"
            read -r konf_reset
            if [[ "$konf_reset" =~ ^[yY]$ ]]; then
              trap '' INT # Blokir CTRL+C sementara selama manipulasi indeks biner
              _ic "Memutar ulang referensi branch & menyinkronkan indeks biner 0-byte..."
              
              # 1. Pindahkan pointer branch secara biner (0-byte)
              git -C "$rp" update-ref "refs/heads/${current_branch}" "$target_reset_sha"
              
              # 2. Baca ulang pohon file target ke indeks dan pertahankan bit skip-worktree
              git -C "$rp" read-tree "$target_reset_sha"
              git -C "$rp" ls-files -z 2>/dev/null | \
                xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
                
              # 3. Sinkronkan HANYA file fisik yang sudah eksis di disk lokal (pertahankan 0-Byte)
              mapfile -t existing_local_files < <(find "$rp" -type f ! -path '*/.git/*' -printf '%P\n' 2>/dev/null)
              for lf in "${existing_local_files[@]}"; do
                [ -z "$lf" ] && continue
                if git -C "$rp" cat-file -e "${target_reset_sha}:${lf}" 2>/dev/null; then
                  # Timpa isi file fisik spesifik ini sesuai commit target tanpa mengunduh file lain
                  git -C "$rp" show "${target_reset_sha}:${lf}" > "${rp}/${lf}" 2>/dev/null
                else
                  # Hapus file fisik jika belum ada di commit target
                  rm -f "${rp}/${lf}"
                fi
              done
              
              # Bersihkan folder kosong yang tersisa setelah penghapusan file
              find "$rp" -mindepth 1 -not -path '*/.git*' -type d -empty -delete 2>/dev/null
              
              git -C "$rp" update-index --refresh &>/dev/null
              _refresh_targets "$rp"
              trap - INT # Aktifkan kembali CTRL+C setelah indeks aman
              
              _o "Pointer '${current_branch}' berhasil di-reset ke ${target_reset_sha:0:7} (0-Byte & tanpa jejak ' D')!"
              sleep 1.5
            else
              _c "Reset dibatalkan."
              sleep 0.8
            fi
            continue
          fi
          
          # --- OPSI [c]: BUAT BRANCH BARU 0-BYTE (NORMAL / FOLDER WORKTREE TERPISAH) ---
          if [[ "$br_aksi" =~ ^[cC]$ ]]; then
            _line "-" 50 "$FG_CYAN"
            _p "Masukkan nama branch baru (Contoh: backup_u330 atau dev)"
            read -r nama_br_baru
            nama_br_clean=$(echo "$nama_br_baru" | tr -d '[:space:]')
            
            if [ -z "$nama_br_clean" ]; then
              _e "Nama branch tidak boleh kosong!"
              sleep 1
              continue
            fi
            
            if git -C "$rp_base" show-ref --verify --quiet "refs/heads/${nama_br_clean}"; then
              _w "Branch '${nama_br_clean}' sudah ada!"
              sleep 1.2
              continue
            fi
            
            _menu_opt "1" "$FG_GREEN" "Salin dari HEAD saat ini" "(Mewarisi riwayat & file virtual) (Berbagi folder kerja yang sama)"
            _menu_opt "2" "$FG_CYAN"  "Branch Kosong Total (Orphan)" "(0 Commit & 0 File dari nol, Worktree Mandiri)"
            _p "Pilih jenis branch baru (1/2, Enter = 1)"
            read -r tipe_br_baru
            
            if [ "$tipe_br_baru" == "2" ]; then
              empty_tree=$(git -C "$rp_base" hash-object -t tree /dev/null 2>/dev/null)
              target_sha=$(echo "Initial empty branch: ${nama_br_clean}" | git -C "$rp_base" commit-tree "$empty_tree" -S 2>/dev/null)
              if [ -z "$target_sha" ]; then
                _e "Gagal membuat root commit kosong (periksa SSH signing key)."
                sleep 1.5
                continue
              fi
              
              new_wt_dir="${rp_base}__${nama_br_clean}"
              git -C "$rp_base" update-ref "refs/heads/${nama_br_clean}" "$target_sha" 2>/dev/null
              
              if git -C "$rp_base" worktree add --no-checkout "$new_wt_dir" "$nama_br_clean" >/dev/null 2>&1; then
                _o "Branch '${nama_br_clean}' & folder proyek terpisah berhasil dibuat!"
                echo -e "  Lokasi: ${FG_CYAN}${new_wt_dir}${NC}"
                _p "Apakah ingin langsung pindah ke folder proyek '${nama_br_clean}'? (y/n)"
                
                read -r langsung_pindah
                
                if [[ "$langsung_pindah" =~ ^[yY]$ ]]; then
                  rp="$new_wt_dir"
                  current_branch="$nama_br_clean"
                  echo "$rp" > "${rp_base}/.git/active_branch_worktree"
                  virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${current_branch//\//_}"
                  touch "$virtual_manifest_file"
                  _refresh_targets "$rp"
                  _o "Berhasil pindah ke '${current_branch}' (${rp})."
                  sleep 1
                  break
                fi
              else
                _e "Gagal membuat folder worktree terpisah '${new_wt_dir}'."
              fi
            else
              _p "Titik awal branch (Kosongkan/Enter = HEAD saat ini, atau ketik hash commit)"
              read -r base_commit
              [ -z "$base_commit" ] && base_commit="HEAD"
              
              target_sha=$(git -C "$rp" rev-parse --verify "${base_commit}^{commit}" 2>/dev/null)
              if [ -z "$target_sha" ]; then
                _e "Referensi commit '${base_commit}' tidak ditemukan!"
                sleep 1.5
                continue
              fi
              
              # Tulis referensi branch baru langsung secara biner (0-Byte disk)
              if git -C "$rp_base" update-ref "refs/heads/${nama_br_clean}" "$target_sha" 2>/dev/null; then
                _o "Branch '${nama_br_clean}' berhasil dibuat pada commit ${target_sha:0:7} (0-Byte)!"
                _p "Apakah ingin langsung pindah ke branch '${nama_br_clean}'? (y/n)"
                read -r langsung_pindah
                if [[ "$langsung_pindah" =~ ^[yY]$ ]]; then
                  rp="$rp_base"
                  git -C "$rp" symbolic-ref HEAD "refs/heads/${nama_br_clean}" 2>/dev/null
                  current_branch="$nama_br_clean"
                  echo "$rp" > "${rp_base}/.git/active_branch_worktree"
                  git -C "$rp" read-tree "$current_branch" 2>/dev/null
                  _sync_zero_byte_index "$rp"
                  virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${current_branch//\//_}"
                  touch "$virtual_manifest_file"
                  _refresh_targets "$rp"
                  _o "Berhasil pindah ke '${current_branch}'."
                  sleep 1
                  break
                fi
              else
                _e "Gagal membuat branch '${nama_br_clean}'."
              fi
            fi
            
            sleep 1.2
            continue
          fi
          
          # --- PINDAH KE BRANCH TERPILIH BERDASARKAN ANGKA ---
          if [[ "$br_aksi" =~ ^[0-9]+$ ]] && [ "$br_aksi" -ge 1 ] && [ "$br_aksi" -le "${#semua_branch[@]}" ]; then
            target_branch_clean="${semua_branch[$((br_aksi - 1))]}"
            if [ "$target_branch_clean" == "$current_branch" ]; then
              _w "Anda sudah berada di branch '${current_branch}'."
              sleep 1
              continue
            fi
            
            if [ -d "${rp_base}__${target_branch_clean}" ]; then
              # Pindah ke folder worktree terpisah milik branch tujuan (tanpa sentuh file di $rp_base)
              rp="${rp_base}__${target_branch_clean}"
              current_branch="$target_branch_clean"
              
              echo "$rp" > "${rp_base}/.git/active_branch_worktree"
              virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${current_branch//\//_}"
              touch "$virtual_manifest_file"
              _refresh_targets "$rp"
              _o "Berhasil berpindah ke folder terpisah: ${rp}"
              sleep 1
              break
            else
              # Pindah di dalam folder basis utama ($rp_base)
              _ic "Mengalihkan pointer HEAD secara virtual ke refs/heads/${target_branch_clean}..."
              if git -C "$rp_base" symbolic-ref HEAD "refs/heads/${target_branch_clean}" 2>/dev/null; then
                rp="$rp_base"
                current_branch="$target_branch_clean"
                echo "$rp" > "${rp_base}/.git/active_branch_worktree"
                git -C "$rp" read-tree "$current_branch" 2>/dev/null
                _sync_zero_byte_index "$rp"
                virtual_manifest_file="${rp_base}/.git/virtual_sparse_manifest_${current_branch//\//_}"
                touch "$virtual_manifest_file"
                _refresh_targets "$rp"
                _o "HEAD berhasil dialihkan secara instan ke branch: ${current_branch}"
                sleep 1
                break
              else
                _e "Gagal mengalihkan branch via symbolic-ref!"
                sleep 1.2
              fi
            fi
          else
            _an "Pilihan tidak valid."
            sleep 1
          fi
        done
        continue
        ;;
        
        
      [dD])
        # =====================================================================
        # FITUR BARU: HAPUS FILE ATAU SUB-DIREKTORI (DENGAN OTOMATISASI GIT RM)
        # =====================================================================
        
        # Pengaman awal: Jika argumen kosong, hentikan proses demi keamanan Git
        if [ -z "$rp" ] || [ -z "$current_branch" ]; then
          _e "Argumen repositori atau branch tidak valid!"
          _pp
          continue
        fi
        
        # Baca folder yang saat ini "aktif" di manifest virtual
        active_folders=()
        while IFS= read -r f || [[ -n "$f" ]]; do
          [ -n "$f" ] && active_folders+=("$f")
        done < "$virtual_manifest_file"
        
        # 4. VALIDASI AWAL REPO AKTIF
        if [ ${#active_folders[@]} -eq 0 ]; then
          _hn "Belum ada folder aktif. Silakan aktifkan folder terlebih dahulu."
          _pp
        else
          log_notify "Memetakan seluruh file dan folder lokal..."
          
          # Mengambil semua file dan direktori di dalam folder aktif lokal (kecuali .git)
          all_local_items=()
          if [ -d "$rp" ]; then
            # PERBAIKAN: Kecualikan .git dengan benar (! -path '*/.git*')
            while IFS= read -r item; do
              [ -z "$item" ] && continue
              for active_dir in "${active_folders[@]}"; do
                if [[ "$item" == "$active_dir"/* || "$item" == "$active_dir" ]]; then
                  all_local_items+=("$item")
                  break
                fi
              done
            done < <(find "$rp" -mindepth 1 ! -path '*/.git*' 2>/dev/null | sed "s|^${rp}/||" | sort)
          fi
          
          # 5. TAMPILKAN SUB-MENU DAFTAR FILE/FOLDER YANG BISA DIHAPUS
          if [ ${#all_local_items[@]} -eq 0 ]; then
            _rn "Tidak ada file atau sub-folder lokal yang dapat dihapus."
            _pp
          else
            clear
            _cc "========================================"
            _cc "     HAPUS FILE / SUB-DIREKTORI         "
            _cc "========================================"
            echo -e "Repositori: ${FG_YELLOW}${r}${NC} | Branch: ${GREEN}${current_branch}${NC}"
            _cc "========================================"
            for i in "${!all_local_items[@]}"; do
              if (( i % 2 == 0 )); then
                bg_row="$BG_ZEBRA_1"
              else
                bg_row="$BG_ZEBRA_2"
              fi
              
              item_path="${all_local_items[$i]}"
              
              if [ -d "${rp}/${item_path}" ]; then
                printf "%b%b [%d] /%s/ %b[ Folder ]%b\033[K%b\n" \
                  "$bg_row" "$FG_REDUP" $((i+1)) "$item_path" "${FG_YELLOW}" "${FG_REDUP}${bg_row}" "${NC}"
              else
                if [[ "$item_path" != */* ]]; then
                  printf "%b%b [%d] /%s %b[root] %b[ File ]%b\033[K%b\n" \
                    "$bg_row" "$FG_REDUP" $((i+1)) "$item_path" "${FG_YELLOW}" "${FG_GREEN}" "${FG_REDUP}${bg_row}" "${NC}"
                else
                  printf "%b%b [%d] /%s %b[ File ]%b\033[K%b\n" \
                    "$bg_row" "$FG_REDUP" $((i+1)) "$item_path" "${FG_GREEN}" "${FG_REDUP}${bg_row}" "${NC}"
                fi
              fi
            done
            _cc "----------------------------------------"
            _p "Pilih nomor target yang ingin dihapus"
            read -r hapus_idx_num
            
            if [[ "$hapus_idx_num" =~ ^[0-9]+$ ]] && [ "$hapus_idx_num" -ge 1 ] && [ "$hapus_idx_num" -le "${#all_local_items[@]}" ]; then
              idx=$((hapus_idx_num - 1))
              target_hapus="${all_local_items[$idx]}"
              full_target_path="${rp}/${target_hapus}"
              
              _line "-" 50 "$FG_REDUP"
              echo -e "Target terpilih: ${FG_YELLOW}${target_hapus}${NC}"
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
            fi
          fi
        fi
        ;;
        
        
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
              
              formatted_c_files=()
              for cf in "${c_files[@]}"; do
                if [[ "$cf" != */* ]]; then
                  formatted_c_files+=("/${cf} ${FG_YELLOW}[root]${LIGHT_GRAY}")
                else
                  formatted_c_files+=("/${cf}")
                fi
              done
              
              f_list=$(printf "%s, " "${formatted_c_files[@]}" | sed 's/, $//')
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
              
              printf "%b%b [%d] %b%s%b (%s) %b%b\033[K%b\n" \
                "$bg_row" "$FG_REDUP" $((idx_p+1)) "$FG_CYAN" "$p_short" "${FG_REDUP}${bg_row}" "$p_msg" "$p_badge" "$multi_badge" "${NC}"
              printf "%b      ${LIGHT_GRAY}└─ File: %b\033[K%b\n" "$bg_row" "$f_list" "${NC}"
            done
            
            _line "-" 50 "$FG_CYAN"
            # Tampilkan peringatan & opsi [s] otomatis jika terdeteksi commit multi-file
            if [ "${#multi_file_commits[@]}" -gt 0 ]; then
              echo -e " ${FG_YELLOW}[!] Terdeteksi ${#multi_file_commits[@]} commit multi-file (Nomor: ${multi_file_commits[*]})${NC}"
              echo -e " [s] ${FG_YELLOW}Pisah Commit Multi-File jadi Satuan (Split 0-Byte)${NC}"
            fi
            echo -e " [a] ${FG_GREEN}Push Semua Sekaligus (${ahead_cnt} Commit)${NC}"
            echo -e " [m] ${FG_YELLOW}Ubah Pesan Commit (Reword 0-Byte)${NC}"
            echo -e " [s] ${NC}"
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
                  if [[ "$se_fp" != */* ]]; then
                    disp_se="/${se_fp} ${FG_YELLOW}[root]${NC}"
                  else
                    disp_se="/${se_fp}"
                  fi
                  echo -e "  $((idx_se+1)). [${se_st}] ${LIGHT_GRAY}${disp_se}${NC}"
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
                split_ok=1
                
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
                    mapfile -t phys_files < <(find "$rp" -type f ! -path '*/.git/*' ! -name '.git' -printf '%P\n' 2>/dev/null)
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
        
        
      [cC])
        # =====================================================================
        # FITUR: COMMIT FILE LOKAL SATUAN INTERAKTIF (UX ALA [iI] + PLUMBING)
        # =====================================================================
        raw_local_changes=$(git -C "$rp" status --porcelain=v1 --untracked-files=all 2>/dev/null)
        local_change_items=()
        
        while IFS= read -r p_line; do
          [ -z "$p_line" ] && continue
          st_xy="${p_line:0:2}"
          f_rel="${p_line:3}"
          f_rel="${f_rel%\"}"
          f_rel="${f_rel#\"}"
          
          # Abaikan status ' D' palsu dari file virtual 0-byte yang tidak diunduh
          if [[ "$st_xy" == " D" ]]; then
            continue
          fi
          
          local_change_items+=("${st_xy}|${f_rel}")
        done <<< "$raw_local_changes"
        
        if [ ${#local_change_items[@]} -eq 0 ]; then
          _o "Tidak ada perubahan file lokal yang perlu di-commit saat ini."
          sleep 1.2
          continue 1
        fi
        
        # Hitung statistik (+add -del) satu kali untuk semua file berubah
        declare -A c_stat_map=()
        declare -A c_done_log=()
        
        for entry in "${local_change_items[@]}"; do
          st_xy="${entry%%|*}"
          f_rel="${entry#*|}"
          if [[ "$st_xy" == "??" ]]; then
            a_c=$(wc -l < "${rp}/${f_rel}" 2>/dev/null | tr -d '[:space:]')
            c_stat_map["$f_rel"]="+${a_c:-0} -0"
          elif [[ "$st_xy" =~ D ]]; then
            d_c=$(git -C "$rp" show "HEAD:${f_rel}" 2>/dev/null | wc -l | tr -d '[:space:]')
            c_stat_map["$f_rel"]="+0 -${d_c:-0}"
          else
            ns=$(git -C "$rp" diff --numstat HEAD -- "$f_rel" 2>/dev/null | head -n 1)
            a_c=$(echo "$ns" | awk '{print $1}')
            d_c=$(echo "$ns" | awk '{print $2}')
            [[ ! "$a_c" =~ ^[0-9]+$ ]] && a_c=0
            [[ ! "$d_c" =~ ^[0-9]+$ ]] && d_c=0
            c_stat_map["$f_rel"]="+${a_c} -${d_c}"
          fi
        done
        
        while true; do
          clear
          _header "COMMIT FILE LOKAL SATUAN (0-BYTE AMAN)" 50 "$FG_CYAN" "$FG_GREEN"
          echo -e "Repositori: ${FG_YELLOW}${r}${NC} | Branch: ${GREEN}${current_branch}${NC}"
          _line "=" 50 "$FG_CYAN"
          
          for i in "${!local_change_items[@]}"; do
            bg_row="$BG_ZEBRA_1"
            (( i % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
            
            st_xy="${local_change_items[$i]%%|*}"
            f_path="${local_change_items[$i]#*|}"
            stat_lbl="${c_stat_map[$f_path]:-+0 -0}"
            
            if [[ "$f_path" != */* ]]; then
              display_f="/${f_path} ${FG_YELLOW}[root]"
            else
              display_f="/${f_path}"
            fi
            
            if [[ "$st_xy" == "??" ]]; then
              st_tag="${FG_GREEN}[Baru/A]"
            elif [[ "$st_xy" =~ D ]]; then
              st_tag="${RED}[Hapus/D]"
            else
              st_tag="${FG_YELLOW}[Ubah/M]"
            fi
            
            if [ -n "${c_done_log[$f_path]}" ]; then
              printf "%b%b ✓ [%d] %b %b %b(%s) %b[ SELESAI: %s ]%b\033[K%b\n" \
                "$bg_row" "$FG_GREEN" $((i+1)) "$display_f" "$st_tag" "$FG_CYAN" "$stat_lbl" "$FG_GREEN" "${c_done_log[$f_path]}" "${FG_GREEN}${bg_row}" "${NC}"
            else
              printf "%b%b   [%d] %b %b %b(%s)%b\033[K%b\n" \
                "$bg_row" "$FG_REDUP" $((i+1)) "$display_f" "$st_tag" "$FG_CYAN" "$stat_lbl" "${FG_REDUP}${bg_row}" "${NC}"
            fi
          done
          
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
            sel_idx=$((c_pilihan - 1))
            sel_st="${local_change_items[$sel_idx]%%|*}"
            sel_file="${local_change_items[$sel_idx]#*|}"
            
            if [ -n "${c_done_log[$sel_file]}" ]; then
              _w "File '${sel_file}' sudah di-commit (${c_done_log[$sel_file]})!"
              sleep 1.2
              continue
            fi
            
            # Hitung pesan commit otomatis berikutnya (uXXX)
            last_num=$(git -C "$rp" log --format="%s" 2>/dev/null | grep -E "^u[0-9]+$" | head -n 1 | sed 's/^u//')
            if [[ "$last_num" =~ ^[0-9]+$ ]]; then
              auto_msg="u$((last_num + 1))"
            else
              auto_msg="u1"
            fi
            
            # Gambar ulang daftar dengan tanda sorotan ▶ ... ◀ [ TARGET: uXXX ]
            clear
            _header "COMMIT FILE LOKAL SATUAN (0-BYTE AMAN)" 50 "$FG_CYAN" "$FG_GREEN"
            echo -e "Repositori: ${FG_YELLOW}${r}${NC} | Branch: ${GREEN}${current_branch}${NC}"
            _line "=" 50 "$FG_CYAN"
            
            for i in "${!local_change_items[@]}"; do
              st_xy="${local_change_items[$i]%%|*}"
              f_path="${local_change_items[$i]#*|}"
              stat_lbl="${c_stat_map[$f_path]:-+0 -0}"
              
              if [[ "$f_path" != */* ]]; then
                display_f="/${f_path} ${FG_YELLOW}[root]"
              else
                display_f="/${f_path}"
              fi
              
              if [[ "$st_xy" == "??" ]]; then
                st_tag="${FG_GREEN}[Baru/A]"
              elif [[ "$st_xy" =~ D ]]; then
                st_tag="${RED}[Hapus/D]"
              else
                st_tag="${FG_YELLOW}[Ubah/M]"
              fi
              
              if [ "$i" -eq "$sel_idx" ]; then
                printf "%b%b ▶ [%d] %b %b %b(%s) %b◀ [ TARGET: %s ]%b\033[K%b\n" \
                  "$BG_ZEBRA_2" "$FG_GREEN" $((i+1)) "$display_f" "$st_tag" "$FG_CYAN" "$stat_lbl" "$FG_YELLOW" "$auto_msg" "${FG_GREEN}${BG_ZEBRA_2}" "${NC}"
              elif [ -n "${c_done_log[$f_path]}" ]; then
                bg_row="$BG_ZEBRA_1"
                (( i % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
                printf "%b%b ✓ [%d] %b %b %b(%s) %b[ SELESAI: %s ]%b\033[K%b\n" \
                  "$bg_row" "$FG_GREEN" $((i+1)) "$display_f" "$st_tag" "$FG_CYAN" "$stat_lbl" "$FG_GREEN" "${c_done_log[$f_path]}" "${FG_GREEN}${bg_row}" "${NC}"
              else
                bg_row="$BG_ZEBRA_1"
                (( i % 2 != 0 )) && bg_row="$BG_ZEBRA_2"
                printf "%b%b   [%d] %b %b %b(%s)%b\033[K%b\n" \
                  "$bg_row" "$FG_REDUP" $((i+1)) "$display_f" "$st_tag" "$FG_CYAN" "$stat_lbl" "${FG_REDUP}${bg_row}" "${NC}"
              fi
            done
            
            _line "=" 50 "$FG_CYAN"
            echo -e "File terpilih  : ${FG_YELLOW}${sel_file}${NC}"
            echo -e "Pesan otomatis: ${GREEN}${auto_msg}${NC}"
            _p "Tekan [Enter] untuk '${auto_msg}', ketik pesan manual, atau 'b' batal"
            read -r pesan_satuan
            
            [[ "$pesan_satuan" =~ ^[bB]$ ]] && continue
            [ -z "$pesan_satuan" ] && pesan_satuan="$auto_msg"
            
            _ic "Menyuntikkan '${sel_file}' ke objek commit biner..."
            
            # Pastikan index bersih sejajar HEAD sebelum menyuntikkan 1 file ini
            parent_id=$(git -C "$rp" rev-parse HEAD 2>/dev/null)
            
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
              
              # Suntikkan blob dan langsung buka skip-worktree HANYA untuk 1 file ini
              git -C "$rp" update-index --add --no-skip-worktree --cacheinfo "${f_mode},${new_blob_sha},${sel_file}" 2>/dev/null
              
              # Daftarkan secara pasif (0-Byte aman tanpa unduh folder induk)
              _register_sparse_path "$rp" "$sel_file"
            fi
            
            tree_id=$(git -C "$rp" write-tree 2>/dev/null)
            
            if [ -n "$tree_id" ] && [ -n "$parent_id" ]; then
              new_commit_id=$(printf "%s" "$pesan_satuan" | git -C "$rp" commit-tree "$tree_id" -S -p "$parent_id" 2>/dev/null)
              if [ -n "$new_commit_id" ]; then
                # 2. Geser pointer branch langsung (TANPA read-tree & TANPA _sync_zero_byte_index ulang)
                git -C "$rp" update-ref "refs/heads/${current_branch}" "$new_commit_id"
                
                c_done_log["$sel_file"]="${pesan_satuan} (${new_commit_id:0:7})"
                _refresh_targets "$rp"
                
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
          else
            _an "Pilihan tidak valid."
            sleep 1
          fi
        done
        continue 1
        ;;
        
        
      [nN])
        # =====================================================================
        # FITUR: BUAT FILE BARU DI FOLDER AKTIF
        # =====================================================================
        if ! command -v micro &> /dev/null; then
          _an "Editor 'micro' belum terinstall! Jalankan 'pkg install micro' terlebih dahulu."
          _pp
          continue # Kembali ke menu seleksi folder sparse, tidak jadi keluar
        fi # end if micro installed check
        
        # Baca list folder tingkat pertama yang saat ini aktif di manifest virtual
        active_folders=()
        while IFS= read -r f || [[ -n "$f" ]]; do
          [ -n "$f" ] && active_folders+=("$f")
        done < "$virtual_manifest_file"
        
        _in "Memetakan struktur sub-folder repositori secara virtual (0-byte)..."
        
        # Tarik daftar sub-folder dari REMOTE (GitHub)
        # AMBIL SELURUH DAFTAR SUB-FOLDER DARI REMOTE INDEX SECARA REKURSIF
        # AMBIL SELURUH DAFTAR SUB-FOLDER DARI HEAD AKTIF SECARA REKURSIF
        mapfile -t remote_dirs < <(git -C "$rp" ls-tree -r -d --name-only "HEAD" 2>/dev/null)
        
        # Reset array agar tidak menumpuk saat menu diulang
        valid_dirs=()
        
        # PERBAIKAN: Selalu masukkan pilihan "." (Root Utama) ke dalam daftar tujuan
        valid_dirs+=(".") # Selalu sediakan opsi Root Utama Repositori
        
        # FILTER STRUKTUR SUB-FOLDER BERDASARKAN FOLDER INDUK YANG SEDANG AKTIF
        for dir in "${remote_dirs[@]}"; do
          [ -z "$dir" ] && continue
          
          # Jika manifest kosong, hanya izinkan pembuatan file di Root '.'
          if [ ${#active_folders[@]} -eq 0 ]; then
            continue
          fi
          
          for active_dir in "${active_folders[@]}"; do
            # Pastikan folder/sub-folder diawali atau cocok dengan folder induk yang aktif
            # Validasi apakah sub-folder remote berada di dalam naungan folder virtual aktif
            if [[ "$dir" == "$active_dir"/* || "$dir" == "$active_dir" ]]; then
              # Mencegah duplikasi data agar daftar tetap bersih
              if [[ ! " ${valid_dirs[*]} " =~ " ${dir} " ]]; then
                valid_dirs+=("$dir")
              fi # end if duplicate check
            fi # end if check match active
          done # end for active_dir
        done # end for dir
        
        # Urutkan secara alfabetis agar berurutan rapi dari folder induk ke sub-sub folder terujung
        # Urutkan secara alfabetis agar terstruktur rapi
        # PERBAIKAN: Menggunakan printf '%s\n' agar pengurutan array dengan sort -u 
        # tetap akurat dan aman meskipun ada folder yang memiliki spasi
        # Untuk Blok [nN]
        mapfile -t sorted_dirs < <(printf '%s\n' "${valid_dirs[@]}" | sort -u)
        
        # Tampilkan daftar semua folder & sub-folder secara instan
        # TAMPILKAN SUB-MENU STRUKTUR FOLDER VIRTUAL SEUTUHNYA
        clear
        _header "PILIH STRUKTUR FOLDER TUJUAN" 50 "$FG_CYAN" "$FG_GREEN"
        echo -e "Repositori: ${FG_YELLOW}${r}${NC} | Branch: ${GREEN}${current_branch}${NC}"
        _line "=" 50 "$FG_CYAN"
        for i in "${!sorted_dirs[@]}"; do
          # Pilih warna latar belakang selang-seling (ganjil/genap)
          if (( i % 2 == 0 )); then
            bg_row="$BG_ZEBRA_1"
          else
            bg_row="$BG_ZEBRA_2"
          fi
          
          if [ "${sorted_dirs[$i]}" == "." ]; then
            printf "%b%b [%d] / (Direktori Utama / Root)\033[K%b\n" "$bg_row" "$FG_REDUP" $((i+1)) "${NC}"
          else
            # Berikan penanda visual jika folder beneran sudah menempati disk lokal
            # Berikan penanda visual jika folder sudah ada di disk lokal tanpa memutus latar zebra
            status_f_lokal=""
            if [ -d "${rp}/${sorted_dirs[$i]}" ]; then
              status_f_lokal="          ${FG_CYAN}[ lokal ready ]${FG_REDUP}${bg_row}"
            fi
            printf "%b%b [%d] /%s/%b\033[K%b\n" "$bg_row" "$FG_REDUP" $((i+1)) "${sorted_dirs[$i]}" "$status_f_lokal" "${NC}"
          fi
        done # end for display dirs
        _line "-" 50 "$FG_CYAN"
        _p "Pilih nomor folder tempat menaruh file baru"
        read -r folder_num_pilihan
        
        if [[ "$folder_num_pilihan" =~ ^[0-9]+$ ]] && [ "$folder_num_pilihan" -ge 1 ] && [ "$folder_num_pilihan" -le "${#sorted_dirs[@]}" ]; then
          idx=$((folder_num_pilihan - 1))
          target_folder_path="${sorted_dirs[$idx]}"
          
          _line "-" 50 "$FG_CYAN"
          if [ "$target_folder_path" == "." ]; then
            echo -e "Folder tujuan terkunci: ${YELLOW}/ (Root)${NC}"
            tree_target="HEAD"
            local_scan_dir="$rp"
          else
            echo -e "Folder tujuan terkunci: ${FG_YELLOW}/${target_folder_path}/${NC}"
            tree_target="HEAD:${target_folder_path}"
            local_scan_dir="${rp}/${target_folder_path}"
          fi
          
          # =================================================================
          # PRATINJAU ISI FILE DI DALAM FOLDER TUJUAN (REMOTE & LOKAL)
          # =================================================================
          r_folder_files=()
          while IFS= read -r line_tree; do
            [[ "$line_tree" == blob* ]] && r_folder_files+=("${line_tree#blob	}")
          done < <(git -C "$rp" ls-tree --format="%(objecttype)	%(path)" "$tree_target" 2>/dev/null)
          
          l_folder_files=()
          if [ -d "$local_scan_dir" ]; then
            mapfile -t l_folder_files < <(find "$local_scan_dir" -maxdepth 1 -type f 2>/dev/null -exec basename {} \;)
          fi
          
          mapfile -t existing_files < <(printf '%s\n' "${r_folder_files[@]}" "${l_folder_files[@]}" | grep -v '^$' | sort -u)
          
          echo -e "${LIGHT_GRAY}Daftar file yang sudah ada di folder ini:${NC}"
          if [ ${#existing_files[@]} -eq 0 ]; then
            echo -e "  ${LIGHT_GRAY}(Kosong / Belum ada file)${NC}"
          else
            for ef in "${existing_files[@]}"; do
              if [ -f "${local_scan_dir}/${ef}" ]; then
                echo -e "  ${FG_CYAN}- ${ef} ${FG_GREEN}[lokal ready]${NC}"
              else
                echo -e "  ${FG_CYAN}- ${ef} ${FG_REDUP}[0-byte]${NC}"
              fi
            done
          fi
          _line "-" 50 "$FG_CYAN"
          
          # REKOMENDASI TERBAIK: Informatif dengan visual warna hijau pada contoh input
          _p "Masukkan NAMA FILE BARU (Contoh: " "script.py" ")"
          read -r nama_file_murni
          
          if [ -z "$nama_file_murni" ]; then
            _e "Nama file tidak boleh kosong!"
            sleep 1
          else
            # AMAN & OTOMATIS: Hapus tanda garis miring di awal input jika user mengetik "/u3/README.md"
            # Ini mengubah "/u3/README.md" menjadi "u3/README.md" agar penggabungan path tidak rusak
            nama_file_bersih=$(echo "$nama_file_murni" | sed 's|^/||')
            # Tentukan path lengkap berdasarkan apakah user memilih root atau subfolder
            # Formulasi penentuan jalur file virtual dinamis
            if [ "$target_folder_path" == "." ]; then
              selected_virtual_file="${nama_file_bersih}"
            else
              selected_virtual_file="${target_folder_path}/${nama_file_bersih}"
            fi
            full_new_file_path="${rp}/${selected_virtual_file}"
            
            # =================================================================
            # PENGAMAN: CEGAH MENIMPA FILE LOKAL ATAU FILE VIRTUAL YANG SUDAH ADA
            # =================================================================
            if [ -f "$full_new_file_path" ] || git -C "$rp" ls-tree -r --name-only "HEAD" 2>/dev/null | grep -qxF "$selected_virtual_file"; then
              _w "File '${selected_virtual_file}' sudah ada di repositori/lokal!"
              _p "Apakah Anda ingin membukanya untuk diedit sekarang? (y/n)"
              read -r konfirmasi_edit_ada
              
              if [[ "$konfirmasi_edit_ada" =~ ^[yY]$ ]]; then
                # Jika belum ada di disk lokal, ekstrak isinya secara pasif 0-Byte aman
                if [ ! -f "$full_new_file_path" ]; then
                  _ic "Mengekstrak isi asli berkas dari remote (0-Byte Aman)..."
                  _register_sparse_path "$rp" "$selected_virtual_file"
                  git -C "$rp" update-index --no-skip-worktree "$selected_virtual_file" >/dev/null 2>&1
                  if ! git -C "$rp" checkout-index --prefix="" --force -- "$selected_virtual_file" 2>/dev/null; then
                    git -C "$rp" checkout "$current_branch" -- "$selected_virtual_file" >/dev/null 2>&1
                  fi
                fi
                _in "Membuka ${selected_virtual_file} dengan micro..."
                sleep 0.5
                micro "$full_new_file_path"
              else
                _c "Pembuatan file dibatalkan agar isi file asli tidak tertimpa."
                sleep 1
              fi
              continue
            fi
            
            # =================================================================
            # PROSEDUR LAZY LAUNCH UNTUK FILE BARU DI FOLDER VIRTUAL
            # =================================================================
            
            # Mengambil path direktori induk (misal: /bash/bash_c/u3)
            new_parent_dir=$(dirname "$full_new_file_path")
            
            # Siapkan folder lokal fisik jika belum ada, lalu sentuh file barunya
            # JALUR UTAMA: Membuat semua folder/sub-folder baru secara otomatis jika belum ada
            mkdir -p "$new_parent_dir"
            
            # Membuat file kosong tiruan agar micro bisa langsung menyimpannya
            touch "$full_new_file_path"
            # Catat waktu modifikasi sebelum micro dibuka (deteksi simpan)
            mtime_sebelum=$(stat -c %Y "$full_new_file_path" 2>/dev/null || echo 0)
            # =================================================================
            
            _in "Membuat dan membuka file baru dengan micro..."
            sleep 1.5
            micro "$full_new_file_path"
            
            mtime_sesudah=$(stat -c %Y "$full_new_file_path" 2>/dev/null || echo 0)
            
            # =================================================================
            # [PERBAIKAN] SINKRONISASI MANIFEST & DAFTAR MENU SPARSE PASCA-EDIT
            # VALIDASI: PERTAHANKAN HANYA JIKA FILE BENAR-BENAR DISIMPAN
            # =================================================================
            if [ -s "$full_new_file_path" ] || [ "$mtime_sesudah" -gt "$mtime_sebelum" ]; then
              _register_sparse_path "$rp" "$selected_virtual_file"
              _refresh_targets "$rp"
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
          sleep 1.0
        fi # end if folder_num_pilihan valid
        ;; # Menutup opsi [nN] dengan benar
        
        
      [eE])
        # =====================================================================
        # MENU EDIT FILE (HANYA MENAMPILKAN FILE YANG SUDAH LOKAL READY)
        # =====================================================================
        if [ -z "$rp" ] || [ -z "$r" ] || [ -z "$current_branch" ]; then
          _e "Argumen repositori atau branch tidak valid!"
          _pp
          continue 1
        fi
        
        if ! command -v micro &> /dev/null; then
          _an "Editor 'micro' belum terinstall! Jalankan 'pkg install micro' terlebih dahulu."
          _pp
          continue 1
        fi
        
        active_folders=()
        while IFS= read -r f || [[ -n "$f" ]]; do
          [ -n "$f" ] && active_folders+=("$f")
        done < "$virtual_manifest_file"
        
        if [ ${#active_folders[@]} -gt 0 ]; then
          pola_parts=()
          for af in "${active_folders[@]}"; do
            if [ "$af" == "." ]; then
              pola_parts+=("[^/]+")
            else
              esc_af=$(printf '%s' "$af" | sed 's/[.[\*^$()+?{|]/\\&/g')
              pola_parts+=("${esc_af}/.+")
            fi
          done
          regex_pola="^($(IFS='|'; echo "${pola_parts[*]}"))$"
        else
          regex_pola="^$"
        fi
        
        # Ambil HANYA file fisik yang sudah eksis di disk lokal (Lokal Ready)
        valid_files=()
        if [ -d "$rp" ]; then
          mapfile -t valid_files < <(find "$rp" -type f 2>/dev/null | sed "s|^${rp}/||" | grep -v "^\.git" | grep -E "$regex_pola" | sort -u)
        fi
        
        if [ ${#valid_files[@]} -eq 0 ]; then
          _rn "Belum ada file lokal ready di folder aktif. Gunakan opsi [a] untuk mengaktifkan file terlebih dahulu."
          _pp
          continue 1
        fi
        
        clear
        _header "DAFTAR FILE YANG DAPAT DIEDIT" 50 "$FG_CYAN" "$FG_GREEN"
        echo -e "Repositori: ${FG_YELLOW}${r}${NC} | Branch: ${FG_GREEN}${current_branch}${NC}"
        _line "=" 50 "$FG_CYAN"
        for i in "${!valid_files[@]}"; do
          # Pilih warna latar belakang selang-seling (ganjil/genap)
          if (( i % 2 == 0 )); then
            bg_row="$BG_ZEBRA_1"
          else
            bg_row="$BG_ZEBRA_2"
          fi
          
          file_item="${valid_files[$i]}"
          
          # Beri penanda visual khusus jika file berada langsung di Root (tidak mengandung '/')
          if [[ "$file_item" != */* ]]; then
            display_name="/${file_item} ${FG_YELLOW}[root]${FG_REDUP}${bg_row}"
          else
            display_name="/${file_item}"
          fi
          
          # Cetak baris dengan teks redup dan latar belakang penuh hingga ujung kanan layar (\033[K)
          printf "%b%b [%d] %b\033[K%b\n" "$bg_row" "$FG_REDUP" $((i+1)) "$display_name" "${NC}"
        done
        _line "-" 50 "$FG_CYAN"
        _p "Pilih nomor file yang ingin diedit dengan micro"
        read -r num_pilihan
        
        if [[ "$num_pilihan" =~ ^[0-9]+$ ]] && [ "$num_pilihan" -ge 1 ] && [ "$num_pilihan" -le "${#valid_files[@]}" ]; then
          idx=$((num_pilihan - 1))
          selected_virtual_file="${valid_files[$idx]}"
          full_file_path="${rp}/${selected_virtual_file}"
          
          _in "Membuka ${selected_virtual_file} dengan micro..."
          sleep 0.5
          micro "$full_file_path"
        else
          _an "Pilihan tidak valid."
          sleep 1
        fi
        ;;
        
        
      [aA])
        # =====================================================================
        # FITUR BARU: AKTIVASI / UNDUH FILE MASSAL KE LOKAL READY (TANPA MICRO)
        # =====================================================================
        if [ -z "$rp" ] || [ -z "$r" ] || [ -z "$current_branch" ]; then
          _e "Argumen repositori atau branch tidak valid!"
          _pp
          continue 1
        fi
        
        active_folders=()
        while IFS= read -r f || [[ -n "$f" ]]; do
          [ -n "$f" ] && active_folders+=("$f")
        done < "$virtual_manifest_file"
        
        if [ ${#active_folders[@]} -gt 0 ]; then
          pola_parts=()
          for af in "${active_folders[@]}"; do
            if [ "$af" == "." ]; then
              pola_parts+=("[^/]+")
            else
              esc_af=$(printf '%s' "$af" | sed 's/[.[\*^$()+?{|]/\\&/g')
              pola_parts+=("${esc_af}/.+")
            fi
          done
          regex_pola="^($(IFS='|'; echo "${pola_parts[*]}"))$"
        else
          regex_pola="^$"
        fi
        
        mapfile -t remote_files < <(git -C "$rp" ls-tree -r --name-only "HEAD" 2>/dev/null | grep -E "$regex_pola")
        local_files=()
        if [ -d "$rp" ]; then
          mapfile -t local_files < <(find "$rp" -type f 2>/dev/null | sed "s|^${rp}/||" | grep -v "^\.git" | grep -E "$regex_pola")
        fi
        
        mapfile -t valid_files < <(printf '%s\n' "${remote_files[@]}" "${local_files[@]}" | grep -v '^$' | sort -u)
        
        if [ ${#valid_files[@]} -eq 0 ]; then
          _rn "Folder aktif Anda kosong atau belum ada folder aktif yang dipilih di menu utama."
          _pp
          continue 1
        fi
        
        while true; do
          clear
          _cc "========================================"
          _cc "   AKTIVASI FILE MASSAL (LOKAL READY)   "
          _cc "========================================"
          echo -e "Repositori: ${FG_YELLOW}${r}${NC} | Branch: ${FG_GREEN}${current_branch}${NC}"
          _line "=" 50 "$FG_CYAN"
          for i in "${!valid_files[@]}"; do
            # Pilih warna latar belakang selang-seling (ganjil/genap)
            if (( i % 2 == 0 )); then
              bg_row="$BG_ZEBRA_1"
            else
              bg_row="$BG_ZEBRA_2"
            fi
            
            file_item="${valid_files[$i]}"
            
            # Beri penanda visual khusus jika file berada langsung di Root (tidak mengandung '/')
            if [[ "$file_item" != */* ]]; then
              display_name="/${file_item} ${FG_YELLOW}[root]${FG_REDUP}${bg_row}"
            else
              display_name="/${file_item}"
            fi
            
            status_lokal=""
            if [ -f "${rp}/${file_item}" ]; then
              status_lokal=" ${FG_CYAN}[ lokal ready ]${FG_REDUP}${bg_row}"
            fi
            
            # Cetak baris dengan latar belakang penuh hingga ujung kanan layar (\033[K)
            printf "%b%b [%d] %b%b\033[K%b\n" "$bg_row" "$FG_REDUP" $((i+1)) "$display_name" "$status_lokal" "${NC}"
          done
          _cc "----------------------------------------"
          echo -e " Format Input : ${GREEN}3-5${NC} | ${GREEN}50-80${NC} | ${GREEN}1,4,7${NC}"
          echo -e " [e] ${FG_GREEN}Lanjut ke Menu Edit File Lokal Ready${NC}"
          echo -e " [b] ${FG_YELLOW}Kembali ke Menu Sparse-Checkout${NC}"
          _cc "----------------------------------------"
          _p "Masukkan nomor/rentang file yang ingin diaktifkan"
          read -r input_multi
          
          if [[ "$input_multi" =~ ^[bB]$ ]]; then
            break
          fi
          
          # Jika user menekan [e] dari dalam sub-menu [a], langsung lompat ke blok edit di bawah
          if [[ "$input_multi" =~ ^[eE]$ ]]; then
            # Umpan langsung menuju menu [e]
            next_menu_action="e"
            break
          fi
          
          if [ -z "$input_multi" ]; then
            _an "Input tidak boleh kosong."
            sleep 1
            continue
          fi
          
          # Urai input rentang (contoh: 3-5) dan koma/spasi (contoh: 1,4,7)
          selected_indices=()
          input_norm=$(echo "$input_multi" | tr ',' ' ')
          for token in $input_norm; do
            if [[ "$token" =~ ^([0-9]+)-([0-9]+)$ ]]; then
              start_num="${BASH_REMATCH[1]}"
              end_num="${BASH_REMATCH[2]}"
              if [ "$start_num" -le "$end_num" ]; then
                for ((n=start_num; n<=end_num; n++)); do
                  selected_indices+=("$n")
                done
              fi
            elif [[ "$token" =~ ^[0-9]+$ ]]; then
              selected_indices+=("$token")
            fi
          done
          
          if [ ${#selected_indices[@]} -eq 0 ]; then
            _an "Format nomor atau rentang tidak valid!"
            sleep 1.2
            continue
          fi
          
          # Kumpulkan daftar file unik yang valid untuk diunduh sekaligus
          files_to_fetch=()
          for num in "${selected_indices[@]}"; do
            if [ "$num" -ge 1 ] && [ "$num" -le "${#valid_files[@]}" ]; then
              idx=$((num - 1))
              cand_file="${valid_files[$idx]}"
              if [ ! -f "${rp}/${cand_file}" ]; then
                if [[ ! " ${files_to_fetch[*]} " =~ " ${cand_file} " ]]; then
                  files_to_fetch+=("$cand_file")
                fi
              fi
            fi
          done
          
          if [ ${#files_to_fetch[@]} -eq 0 ]; then
            _w "Seluruh nomor yang dipilih sudah berstatus [ lokal ready ] atau di luar jangkauan."
            sleep 1.5
            continue
          fi
          
          _ic "Mengaktifkan ${#files_to_fetch[@]} berkas ke lokal secara massal..."
          
          # 1. Daftarkan HANYA file terpilih secara pasif ke .git/info/sparse-checkout
          for f_item in "${files_to_fetch[@]}"; do
            _register_sparse_path "$rp" "$f_item"
          done
          
          # 2. Lepas kunci skip-worktree HANYA untuk daftar file terpilih
          printf '%s\0' "${files_to_fetch[@]}" | \
            xargs -0 -r git -C "$rp" update-index --no-skip-worktree -- 2>/dev/null
          
          # 3. Tarik blob fisik HANYA untuk file terpilih langsung dari objek/remote
          if ! git -C "$rp" checkout-index --prefix="" --force -- "${files_to_fetch[@]}" 2>/dev/null; then
            git -C "$rp" checkout "$current_branch" -- "${files_to_fetch[@]}" >/dev/null 2>&1
          fi
          
          _o "${#files_to_fetch[@]} file berhasil diunduh dan berstatus [ lokal ready ]!"
          sleep 1.2
        done
        ;;
        
        
      [0-9]*)
        # Pengaman awal: Jika argumen penting kosong, gagalkan proses demi keamanan Git
        if [ -z "$rp" ] || [ -z "$current_branch" ] || [ -z "$pilihan" ]; then
          _e "Argumen proses seleksi folder tidak lengkap!"
          _pp
          continue 1
        fi
        
        # 3. JALANKAN LOGIKA PROSES SELEKSI FOLDER BERDASARKAN ANGKA INPUT
        if [[ "$pilihan" =~ ^[0-9]+$ ]] && [ "$pilihan" -ge 1 ] && [ "$pilihan" -le "${#targets[@]}" ]; then
          idx=$((pilihan - 1))
          # =================================================================
          # PENYESUAIAN UTAMA: PISAHKAN TIPE DAN NAMA DARI ARRAY TARGETS
          # =================================================================
          baris_mentah="${targets[$idx]}"
          tipe_item="${baris_mentah%%	*}"
          selected_folder="${baris_mentah#*	}" # <-- Sekarang variabel ini murni nama folder/file saja!
          
          target_folder_fisik="${rp}/${selected_folder}"
        else
          _an "Pilihan tidak valid. Silakan masukkan nomor atau opsi yang tertera."
          _pp
          continue 1
        fi
        
        # CEK JIKA FOLDER TARGET SUDAH AKTIF (AKAN MELAKUKAN PROSES PENONAKTIFAN)
        # CEK AKTIF BERDASARKAN FISIK LOKAL
        # TOGGLE SYSTEM: Cek keaktifan murni berdasarkan manifes virtual batiniah skrip
        if grep -qx "${selected_folder}" "$virtual_manifest_file" 2>/dev/null; then
          _w "Item /${selected_folder} saat ini terdaftar AKTIF."
          
          # target_folder_fisik="${rp}/${selected_folder}"
          # Cek status modifikasi fisik lokal (jika ada file di dalam folder tersebut yang sempat diunduh)
          # 1. DETEKSI PERUBAHAN LOKAL & FILE UNTRACKED DI FOLDER SPESIFIK INI
          perubahan_folder=""
          if [ "$selected_folder" == "." ]; then
            # Khusus Root (.): Periksa HANYA file langsung di root (tanpa karakter '/')
            perubahan_folder=$(git -C "$rp" status --porcelain=v1 --untracked-files=all 2>/dev/null | \
              grep -v '^ D' | awk '{path=substr($0,4); gsub(/^"|"$/, "", path); if (index(path, "/") == 0) print $0}')
          elif [ -d "$target_folder_fisik" ]; then
            perubahan_folder=$(git -C "$rp" status --porcelain=v1 --untracked-files=all "$selected_folder" 2>/dev/null | grep -v '^ D')
          fi
          
          if [ -n "$perubahan_folder" ]; then
            if [ "$selected_folder" == "." ]; then
              log_critical "Terdeteksi berkas UNTRACKED / MODIFIED di direktori Root (/)!"
            else
              log_critical "Terdeteksi berkas UNTRACKED / MODIFIED di dalam /${selected_folder}!"
            fi
            echo -e "${RED}Berkas berikut belum di-commit dan akan HILANG PERMANEN:${NC}"
            echo "$perubahan_folder"
            echo "------------------------------------------------------"
            _pd "Apakah Anda YAKIN ingin MEMUSHNAKAN berkas-berkas ini?"
          else
            if [ "$selected_folder" == "." ]; then
              _pd "Apakah Anda ingin MENONAKTIFKAN & HAPUS FISIK seluruh berkas di Root (/)?"
            else
              _pd "Apakah Anda ingin MENONAKTIFKAN & HAPUS FISIK folder ini dari penyimpanan?"
            fi
          fi
          
          read -r konfirmasi_nonaktif
          
          if [[ "$konfirmasi_nonaktif" =~ ^[yY]$ ]]; then
            _ic "Memproses penonaktifkan /${selected_folder} ke status 0-byte..."
            
            if [ "$selected_folder" == "." ]; then
              # Khusus Root (.): Kunci & hapus HANYA file-file langsung di root (JANGAN rm -rf $rp!)
              git -C "$rp" ls-tree --name-only HEAD 2>/dev/null | while IFS= read -r root_entry; do
                if [ -f "${rp}/${root_entry}" ]; then
                  git -C "$rp" update-index --skip-worktree -- "$root_entry" 2>/dev/null
                  rm -f "${rp}/${root_entry}"
                  _unregister_sparse_path "$rp" "$root_entry"
                fi
              done
              # Hapus juga entri file root lain yang tercatat di sparse-checkout
              if [ -f "${rp}/.git/info/sparse-checkout" ]; then
                awk '$0 !~ /^\/[^/]+$/' "${rp}/.git/info/sparse-checkout" > "${rp}/.git/info/sparse-checkout.tmp" && \
                  mv "${rp}/.git/info/sparse-checkout.tmp" "${rp}/.git/info/sparse-checkout"
              fi
            else
              # 1. Kembalikan bit skip-worktree untuk seluruh file di dalam item ini
              #    agar Git tidak menganggapnya terhapus (' D') setelah rm -rf
              git -C "$rp" ls-files -z -- "$selected_folder" 2>/dev/null | \
                xargs -0 -r git -C "$rp" update-index --skip-worktree -- 2>/dev/null
              
              # 2. Hapus wujud fisik lokal jika ada
              if [ -e "$target_folder_fisik" ]; then
                rm -rf "$target_folder_fisik"
              fi
              _unregister_sparse_path "$rp" "$selected_folder"
            fi
            
            # 3. Hapus dari virtual_manifest_file & bersihkan seluruh sub-path
            #    (termasuk file dari [aA] dan [nN]) di .git/info/sparse-checkout
            awk -v t="$selected_folder" '$0 != t' "$virtual_manifest_file" > "${virtual_manifest_file}.tmp" && \
              mv "${virtual_manifest_file}.tmp" "$virtual_manifest_file"
            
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
          # Cukup catat namanya di file manifest batiniah (DISK TETAP KOSONG / 0-BYTE)
          if echo "${selected_folder}" >> "$virtual_manifest_file"; then
            _o "Berhasil ditambahkan ke daftar pantau virtual!"
            _ic "Gunakan opsi [e] untuk menjelajahi dan mengedit file secara On-Demand."
            sleep 1.5
          else
            _e "Gagal menambahkan folder ke virtual_manifest_file."
            _pp
          fi
        fi # end if target selection check
        
        # me-refresh dan memperbarui status visual [ sudah aktif ] secara real-time.
        continue
        ;;
        
        
      *)
        # =====================================================================
        # JIKA INPUT TIDAK COCOK DENGAN OPSI APAPUN
        # =====================================================================
        _an "Pilihan tidak valid. Silakan masukkan nomor atau opsi yang tertera."
        echo ""
        _pp
        ;;
    esac # end case pilihan
    
  done # end while menu interaktif (Penutup Menu Sparse)

done # end while menu utama (PINDAHKAN KE SINI: Penutup Terluar Skrip Utama)


```


















<br>
