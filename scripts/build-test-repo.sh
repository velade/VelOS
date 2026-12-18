#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOCAL_REPO="$REPO_ROOT/local-repo"
BUILD_TMP="$REPO_ROOT/.build-aur"
trap 'rm -rf "$BUILD_TMP"' EXIT

INCLUDE_OPTIONAL=false
for arg in "$@"; do
    case "$arg" in
        --clean)
            echo "==> [全量重建模式] 清理舊的 local-repo..."
            rm -rf "$LOCAL_REPO"
            ;;
        --include-optional)
            INCLUDE_OPTIONAL=true
            ;;
    esac
done

mkdir -p "$LOCAL_REPO" "$BUILD_TMP"

echo "==> 1. 取得本機所有非官方源 (AUR) 套件清單..."
FOREIGN_PKGS=$(pacman -Qmq | sort -u)

echo "==> 2. 遞迴解析 packages/core/aur.txt$( [[ "$INCLUDE_OPTIONAL" == "true" ]] && echo ' 與 optional-components' ) 的完整依賴樹..."
OPT_AUR=""
if [[ "$INCLUDE_OPTIONAL" == "true" && -f "$REPO_ROOT/optional-components/manifest.json" ]]; then
    OPT_AUR=$(jq -r '.components[] | (.aur // [])[]' "$REPO_ROOT/optional-components/manifest.json" 2>/dev/null | sort -u || true)
fi

RAW_AUR=$(
    {
        grep -vE '^\s*#|^\s*$' "$REPO_ROOT/packages/core/aur.txt" || true
        if [[ -n "$OPT_AUR" ]]; then
            printf '%s\n' "$OPT_AUR"
        fi
    } | sort -u
)

ALL_NEEDED_AUR=$(
    {
        echo "yay-bin"
        if [[ -n "$RAW_AUR" ]]; then
            printf '%s\n' "$RAW_AUR"
        fi
    } | while read -r pkg; do
        pactree -u "$pkg" 2>/dev/null || echo "$pkg"
    done | sort -u | comm -12 - <(echo "$FOREIGN_PKGS")
)

# 加上不在本機安裝但寫在清單裡的新增套件
TARGET_PKGS=$(printf "%s\n%s\nyay-bin\n" "$ALL_NEEDED_AUR" "$RAW_AUR" | sed '/^\s*$/d' | sort -u)

echo "==> 共解析出 $(echo "$TARGET_PKGS" | wc -l) 個全量 AUR 套件（含所有深層依賴）。"

echo "==> 3. 檢查缺失或有新版本可更新的套件並打包至 local-repo/..."
declare -A REPO_VER
declare -A REPO_FILE
if compgen -G "$LOCAL_REPO/*.pkg.tar.zst" >/dev/null; then
    while read -r pname pver pfile; do
        [[ -z "$pname" ]] && continue
        if [[ -n "${REPO_VER[$pname]:-}" ]]; then
            if (( $(vercmp "$pver" "${REPO_VER[$pname]}") > 0 )); then
                rm -f "${REPO_FILE[$pname]}"
                REPO_VER[$pname]="$pver"
                REPO_FILE[$pname]="$pfile"
            else
                rm -f "$pfile"
            fi
        else
            REPO_VER[$pname]="$pver"
            REPO_FILE[$pname]="$pfile"
        fi
    done < <(
        for f in "$LOCAL_REPO"/*.pkg.tar.zst; do
            info=$(pacman -Qp "$f" 2>/dev/null || true)
            [[ -n "$info" ]] && printf '%s %s\n' "$info" "$f"
        done
    )
fi

# 一次查詢 AUR 最新版本與本機 devel (-git) 待更新清單
declare -A AUR_LATEST_VER
while read -r qname qver; do
    [[ -n "$qname" && -n "$qver" ]] && AUR_LATEST_VER[$qname]="$qver"
done < <(
    python3 - "$TARGET_PKGS" << 'PYEOF'
import json, sys, urllib.parse, urllib.request

pkgs = [p.strip() for p in sys.argv[1].split() if p.strip()]
for i in range(0, len(pkgs), 50):
    chunk = pkgs[i:i+50]
    qs = "&".join("arg[]=" + urllib.parse.quote(p) for p in chunk)
    url = f"https://aur.archlinux.org/rpc/v5/info?{qs}"
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "velos-build-test-repo/1.0"})
        with urllib.request.urlopen(req, timeout=15) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        for r in data.get("results", []):
            print(r["Name"], r["Version"])
    except Exception:
        pass
PYEOF
)

declare -A DEVEL_UPDATES
while read -r dname _arrow _old _new; do
    [[ -n "$dname" ]] && DEVEL_UPDATES[$dname]=1
done < <(yay -Qua --devel 2>/dev/null || true)

ADDED_COUNT=0
for pkg in $TARGET_PKGS; do
    cur_repo_ver="${REPO_VER[$pkg]:-}"
    need_build=0
    reason=""

    if [[ -z "$cur_repo_ver" ]]; then
        need_build=1
        reason="缺失"
    elif [[ -n "${DEVEL_UPDATES[$pkg]:-}" ]]; then
        need_build=1
        reason="上游有新版本/提交"
    else
        host_ver=$(pacman -Q "$pkg" 2>/dev/null | awk '{print $2}' || true)
        aur_ver="${AUR_LATEST_VER[$pkg]:-}"
        if [[ -n "$host_ver" ]] && (( $(vercmp "$host_ver" "$cur_repo_ver") > 0 )); then
            need_build=1
            reason="本機較新 ($cur_repo_ver -> $host_ver)"
        elif [[ -n "$aur_ver" ]] && (( $(vercmp "$aur_ver" "$cur_repo_ver") > 0 )); then
            need_build=1
            reason="AUR 有新版 ($cur_repo_ver -> $aur_ver)"
        fi
    fi

    if (( need_build )); then
        echo "---> 正在打包 ($reason): $pkg"
        old_file="${REPO_FILE[$pkg]:-}"
        YAY_SUDO_OPT=()
        if ! sudo -n true 2>/dev/null; then
            YAY_SUDO_OPT=(--sudo pkexec)
        fi
        if pacman -Qi "$pkg" >/dev/null 2>&1; then
            PKGDEST="$LOCAL_REPO" BUILDDIR="$BUILD_TMP" yay -S "${YAY_SUDO_OPT[@]}" --noconfirm --rebuild --answerdiff None --answerclean None --answeredit None --answerupgrade None "$pkg" < /dev/null || true
        else
            PKGDEST="$LOCAL_REPO" BUILDDIR="$BUILD_TMP" yay -Sw "${YAY_SUDO_OPT[@]}" --noconfirm --rebuild --answerdiff None --answerclean None --answeredit None --answerupgrade None "$pkg" < /dev/null || true
        fi

        # 確保成品包確實進入 local-repo/（例如官方源套件或 yay 快取已存在的套件）
        has_pkg=0
        for f in "$LOCAL_REPO"/*.pkg.tar.zst; do
            [[ -e "$f" ]] || continue
            pname=$(pacman -Qp "$f" 2>/dev/null | awk '{print $1}' || true)
            if [[ "$pname" == "$pkg" ]]; then
                has_pkg=1
                break
            fi
        done
        if (( ! has_pkg )); then
            if compgen -G "$HOME/.cache/yay/$pkg/*.pkg.tar.zst" >/dev/null; then
                cp -f "$HOME/.cache/yay/$pkg/"*.pkg.tar.zst "$LOCAL_REPO/"
            elif pacman -Qi "$pkg" >/dev/null 2>&1; then
                python3 "$REPO_ROOT/scripts/repack-installed.py" "$pkg" "$LOCAL_REPO"
            fi
        fi
        # 若有產生新版套件檔，移除舊版檔案避免重複
        if [[ -n "$old_file" && -f "$old_file" ]]; then
            new_count=0
            for f in "$LOCAL_REPO"/*.pkg.tar.zst; do
                pname=$(pacman -Qp "$f" 2>/dev/null | awk '{print $1}' || true)
                [[ "$pname" == "$pkg" ]] && ((new_count++)) || true
            done
            if (( new_count > 1 )); then
                rm -f "$old_file"
            fi
        fi
        ((ADDED_COUNT++)) || true
    fi
done

echo "==> 4. 重新生成 local-repo 索引資料庫..."
rm -f "$LOCAL_REPO/velos-local."*
repo-add "$LOCAL_REPO/velos-local.db.tar.gz" "$LOCAL_REPO/"*.pkg.tar.zst

rm -rf "$BUILD_TMP"
echo "==> 完成！本次新增/更新了 $ADDED_COUNT 個套件，目前倉庫共 $(ls -1 "$LOCAL_REPO/"*.pkg.tar.zst | wc -l) 個完整套件。"
