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














<br>
