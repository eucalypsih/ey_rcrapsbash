#!/usr/bin/env bash
set -e

OUT_DIR="${1:-patches}"
PREFIX="02_amtm_v2015_a1_3a_remove_lua"

# 1. Pastikan patches/ dan export_patches.sh terdaftar di .gitignore
touch .gitignore
for ignore_entry in "export_patches.sh" "$OUT_DIR/"; do
    if ! grep -qxF "$ignore_entry" .gitignore; then
        echo "$ignore_entry" >> .gitignore
    fi
done

rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR"

# 2. Daftarkan perubahan file dilacak & file baru tanpa menyentuh .git maupun file di .gitignore
git add -u
git ls-files --others --exclude-standard | while IFS= read -r untracked; do
    [[ "$untracked" == ".git" || "$untracked" == .git/* ]] && continue
    git add -- "$untracked"
done

# Helper untuk membentuk slug nama patch (mendukung awalan dot_ untuk file/folder bertitik)
make_slug() {
    local target="$1"
    local is_dir=false
    if [[ "$target" == */ ]]; then
        is_dir=true
        target="${target%/}"
    fi

    local dir_part
    dir_part=$(dirname "$target")
    local base_part
    base_part=$(basename "$target")

    # Ubah awalan titik menjadi dot_ (mis. .gitignore -> dot_gitignore, .config -> dot_config)
    if [[ "$base_part" == .* ]]; then
        base_part="dot_${base_part#.}"
    fi
    base_part="${base_part//./_}"

    local slug=""
    if [[ "$dir_part" == "." ]]; then
        slug="$base_part"
    else
        local short_dir=""
        IFS='/' read -ra parts <<< "$dir_part"
        for p in "${parts[@]}"; do
            [[ "$p" == ".git" ]] && continue
            if [[ "$p" == .* ]]; then
                short_dir+="dot_${p:1:1}"
            else
                short_dir+="${p:0:1}"
            fi
        done
        slug="${short_dir}_${base_part}"
    fi

    if $is_dir; then
        slug="${slug}_dir"
    fi

    echo "$slug"
}

TARGETS=(
  "internal/config/plugin.go|ic_plugin_go"
  "internal/config/plugin_installer.go|ic_plugin_installer_go"
  "internal/config/plugin_manager.go|ic_plugin_manager_go"
  "internal/config/plugin_manager_test.go|ic_plugin_manager_test_go"
  "internal/config/rtfiles.go|ic_rtfiles_go"
  "internal/config/settings.go|ic_settings_go"
  "cmd/micro/initlua.go|cm_initlua_go"
  "cmd/micro/micro.go|cm_micro_go"
  "cmd/micro/clean.go|cm_clean_go"
  "internal/display/statusline.go|id_statusline_go"
  "go.mod|go_mod"
  "go.sum|go_sum"
  "internal/lua/|il_lua_dir"
  "runtime/plugins/|r_plugins_dir"
  "runtime/runtime.go|r_runtime_go"
  "internal/action/actions.go|ia_actions_go"
  "internal/action/bufpane.go|ia_bufpane_go"
  "internal/action/command.go|ia_command_go"
  "internal/action/infocomplete.go|ia_infocomplete_go"
  "internal/action/tab.go|ia_tab_go"
  "internal/util/lua.go|iu_lua_go"
  "internal/buffer/buffer.go|ib_buffer_go"
  "internal/buffer/eventhandler.go|ib_eventhandler_go"
  "internal/buffer/settings.go|ib_settings_go"
  ".gitignore|dot_gitignore"
  "internal/buffer/save.go|ib_save_go"
  "internal/util/util.go|iu_util_go"
)

# 3. Ekspor daftar target utama
for item in "${TARGETS[@]}"; do
    target="${item%%|*}"
    slug="${item##*|}"
    out_file="$OUT_DIR/${PREFIX}_${slug}.patch"

    git diff --cached -- "$target" > "$out_file"

    if [ -s "$out_file" ]; then
        echo "[OK] $target -> $out_file"
    else
        rm -f "$out_file"
    fi
done

# 4. Deteksi sisa direktori yang seluruh isinya dihapus (menghasilkan *_dir.patch)
deleted_dirs=()
while IFS= read -r d; do
    [ -z "$d" ] && continue
    [[ "$d" == ".git" || "$d" == .git/* ]] && continue

    # Lewati jika sudah tercakup di TARGETS
    covered=false
    for item in "${TARGETS[@]}"; do
        target="${item%%|*}"
        if [[ "$d/" == "$target" || "$d/" == "$target"* ]]; then
            covered=true
            break
        fi
    done
    $covered && continue

    # Jika semua file di direktori tersebut berstatus D (Deleted) dan tidak ada file tersisa di disk
    if [ ! -d "$d" ] && [ -n "$(git diff --cached --name-only -- "$d/")" ]; then
        slug=$(make_slug "$d/")
        out_file="$OUT_DIR/${PREFIX}_${slug}.patch"
        git diff --cached -- "$d/" > "$out_file"
        if [ -s "$out_file" ]; then
            echo "[AUTO-DIR] $d/ -> $out_file"
            deleted_dirs+=("$d/")
        else
            rm -f "$out_file"
        fi
    fi
done < <(git diff --cached --diff-filter=D --name-only | xargs -r -n1 dirname | sort -u)

# 5. Deteksi sisa file individual lain yang berubah
git diff --cached --name-only | while IFS= read -r changed_path; do
    [[ "$changed_path" == ".git" || "$changed_path" == .git/* ]] && continue

    covered=false
    for item in "${TARGETS[@]}"; do
        target="${item%%|*}"
        if [[ "$changed_path" == "$target" || "$changed_path" == "$target"* ]]; then
            covered=true
            break
        fi
    done
    for dd in "${deleted_dirs[@]}"; do
        if [[ "$changed_path" == "$dd"* ]]; then
            covered=true
            break
        fi
    done
    $covered && continue

    auto_slug=$(make_slug "$changed_path")
    out_file="$OUT_DIR/${PREFIX}_${auto_slug}.patch"
    git diff --cached -- "$changed_path" > "$out_file"

    if [ -s "$out_file" ]; then
        echo "[AUTO] $changed_path -> $out_file"
    else
        rm -f "$out_file"
    fi
done

git reset -q
echo -e "\nSelesai! Total file patch valid: $(ls -1 "$OUT_DIR" | wc -l)"
