#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WHITELIST="$REPO_ROOT/scripts/sync-whitelist.txt"

echo "==> 1. 開始根據完整白名單同步配置至 VelOS 倉庫..."
while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" || "$line" =~ ^# ]] && continue
    TYPE="${line%%:*}"
    REL_PATH="${line#*:}"
    if [[ "$TYPE" == "USER" ]]; then
        SRC="$HOME/$REL_PATH"; DEST="$REPO_ROOT/configs/user/$REL_PATH"
    elif [[ "$TYPE" == "SYS" ]]; then
        SRC="/$REL_PATH"; DEST="$REPO_ROOT/configs/system/$REL_PATH"
    else
        continue
    fi
    if [[ -d "$SRC" ]]; then
        mkdir -p "$DEST"
        if [[ "$REL_PATH" == ".config/dms" ]]; then
            rsync -a --delete \
                --exclude='*.log' --exclude='*.bak' --exclude='*.backup*' \
                "$SRC/" "$DEST/"
        elif [[ "$REL_PATH" == ".config/niri" ]]; then
            # 保留倉庫內的 vel-loader-startup-list.json 模板，不被本機設定覆蓋
            rsync -a --delete \
                --exclude='*.log' --exclude='*.bak' --exclude='*.backup*' \
                --exclude='configs/vel-loader-startup-list.json' \
                "$SRC/" "$DEST/"
        elif [[ "$REL_PATH" == ".var/app/it.mijorus.gearlever/config" ]]; then
            # 保留倉庫內的 gearlever.conf 模板，不被本機設定覆蓋
            rsync -a --delete \
                --exclude='*.log' --exclude='*.bak' --exclude='*.backup*' \
                --exclude='gearlever.conf' \
                "$SRC/" "$DEST/"
        elif [[ "$REL_PATH" == ".local/share/applications" ]]; then
            # 僅保留指定的桌面快捷方式，清除其他無關項目
            rm -rf "$DEST" && mkdir -p "$DEST"
            for app_file in "YouTube.desktop" "YouTube Music.desktop" "yazi.desktop" "Gemini.desktop"; do
                [[ -f "$SRC/$app_file" ]] && cp -a "$SRC/$app_file" "$DEST/"
            done
        elif [[ "$REL_PATH" == ".local/share/icons" ]]; then
            # 徹底排除動態生成的 dux-icons-dms-* 主題目錄（交由首次登入官方 IPC 動態生成）
            rsync -a --delete --delete-excluded \
                --exclude='dux-icons-dms-*' \
                --exclude='.git' --exclude='*.log' \
                "$SRC/" "$DEST/"
        else
            rsync -a --delete --delete-excluded \
                --exclude='.git' --exclude='*.log' --exclude='*.bak' --exclude='*.backup*' \
                --exclude='cache/' --exclude='Cache/' \
                "$SRC/" "$DEST/"
        fi
    elif [[ -f "$SRC" || -L "$SRC" ]]; then
        mkdir -p "$(dirname "$DEST")"
        rsync -a "$SRC" "$DEST"
    fi
done < "$WHITELIST"

# 2. 同步並淨化 session.json（清空隱私/硬體鍵值，保留鎖屏密碼框佈局座標，移除動態圖示雜湊紀錄）
for state_rel in ".local/state/session.json" ".local/state/DankMaterialShell/session.json" ".local/state/dms/session.json"; do
    if [[ -f "$HOME/$state_rel" ]]; then
        mkdir -p "$(dirname "$REPO_ROOT/configs/user/$state_rel")"
        jq '
            del(.lastAppliedIconTheme) |
            (if has("weatherLocation") then .weatherLocation = "" else . end) |
            (if has("weatherCoordinates") then .weatherCoordinates = "" else . end) |
            (if has("launcherLastQuery") then .launcherLastQuery = "" else . end) |
            (if has("launcherQueryHistory") then .launcherQueryHistory = [] else . end) |
            (if has("recentColors") then .recentColors = [] else . end) |
            (if has("activeDisplayProfileModes") then .activeDisplayProfileModes = {} else . end) |
            (if has("islandFreePositions") then .islandFreePositions = {} else . end) |
            (if has("wallpaperPath") then .wallpaperPath = "/usr/share/backgrounds/velos/default.jpg" else . end) |
            (if has("wallpaperPathLight") then .wallpaperPathLight = "/usr/share/backgrounds/velos/default.jpg" else . end) |
            (if has("wallpaperPathDark") then .wallpaperPathDark = "/usr/share/backgrounds/velos/default.jpg" else . end) |
            (if has("wallpaperFolders") then .wallpaperFolders = [] else . end) |
            (if has("useAutoLocation") then .useAutoLocation = true else . end) |
            (if (.dockPins? | has("dock")) then .dockPins.dock |= map(select(. != "codium" and . != "wechat")) else . end)
        ' "$HOME/$state_rel" > "$REPO_ROOT/configs/user/$state_rel"
        echo "[淨化] 已同步並淨化 session.json: $state_rel"
    fi
done

# 2.5 淨化 dms/plugin_settings.json 中的個人帳號、藍牙 MAC 地址與配對裝置 ID
PLUGIN_CFG="$REPO_ROOT/configs/user/.config/dms/plugin_settings.json"
if [[ -f "$PLUGIN_CFG" ]]; then
    jq '
        (if has("dankKDEConnect") then
            .dankKDEConnect.selectedDeviceId = "" |
            .dankKDEConnect.deviceTypeMap = "{}" |
            .dankKDEConnect.preferredDeviceId = ""
        else . end) |
        (if has("mailChecker") then
            .mailChecker.enabled = false |
            .mailChecker.imapHost = "" |
            .mailChecker.username = "" |
            .mailChecker.passwordCommand = ""
        else . end) |
        (if has("orbitBluetooth") then
            .orbitBluetooth.glyphOverrides = {} |
            .orbitBluetooth.hiddenDevices = {} |
            .orbitBluetooth.togetherHabits = {} |
            .orbitBluetooth.favouriteDevices = {}
        else . end)
    ' "$PLUGIN_CFG" > "${PLUGIN_CFG}.tmp" && mv "${PLUGIN_CFG}.tmp" "$PLUGIN_CFG"
fi

# 2.6 在 DMS settings.json 中僅啟用自動定位
for dms_set in "$REPO_ROOT/configs/user/.config/DankMaterialShell/settings.json" "$REPO_ROOT/configs/user/.config/dms/settings.json"; do
    if [[ -f "$dms_set" ]]; then
        jq '(if has("useAutoLocation") then .useAutoLocation = true else . end)' "$dms_set" > "${dms_set}.tmp" && mv "${dms_set}.tmp" "$dms_set"
    fi
done

# 2.7 同步並淨化 Google Chrome 預設外觀設定至系統層級 initial_preferences（所有新使用者首次啟動自動套用，不含個人資料）
CHROME_PREF="$HOME/.config/google-chrome/Default/Preferences"
if [[ -f "$CHROME_PREF" ]]; then
    mkdir -p "$REPO_ROOT/configs/system/opt/google/chrome"
    jq '{
        bookmark_bar: {
            show_on_all_tabs: (if (.bookmark_bar | type) == "object" and (.bookmark_bar | has("show_on_all_tabs")) then .bookmark_bar.show_on_all_tabs else false end),
            visibility_state: (.bookmark_bar.visibility_state // 2)
        },
        browser: {
            custom_chrome_frame: (if .browser | has("custom_chrome_frame") then .browser.custom_chrome_frame else false end),
            show_home_button: (if .browser | has("show_home_button") then .browser.show_home_button else true end),
            theme: {
                color_scheme2: (.browser.theme.color_scheme2 // 0)
            }
        },
        extensions: {
            theme: {
                system_theme: (.extensions.theme.system_theme // 1)
            }
        }
    }' "$CHROME_PREF" > "$REPO_ROOT/configs/system/opt/google/chrome/initial_preferences"
fi

# 3. 導出 Gear Lever dconf 設定
if command -v dconf >/dev/null 2>&1 && dconf dump /it/mijorus/gearlever/ | grep -q .; then
    mkdir -p "$REPO_ROOT/configs/user/.config/velos-dconf"
    dconf dump /it/mijorus/gearlever/ | sed "s|/home/$USER|/home/__VELOS_USER__|g" > "$REPO_ROOT/configs/user/.config/velos-dconf/gearlever.ini"
fi

# 3.5. 強制保持 DMS 的 reduceMotion 為關閉（無論本機當下是否被意外開啟）
for dms_json in \
    "$REPO_ROOT/configs/user/.config/DankMaterialShell/settings.json" \
    "$REPO_ROOT/configs/user/.config/dms/settings.json" \
    "$REPO_ROOT/configs/user/.config/DankMaterialShell/profiles/"*/profile.json \
    "$REPO_ROOT/configs/user/.config/dms/profiles/"*/profile.json; do
    [[ -f "$dms_json" ]] || continue
    python3 - "$dms_json" << 'PYEOF'
import json, sys
from pathlib import Path

p = Path(sys.argv[1])
data = json.loads(p.read_text(encoding="utf-8"))
changed = False

def force_off(obj):
    global changed
    if isinstance(obj, dict):
        for k, v in obj.items():
            if k == "reduceMotion" and v is not False:
                obj[k] = False
                changed = True
            elif isinstance(v, (dict, list)):
                force_off(v)
    elif isinstance(obj, list):
        for item in obj:
            force_off(item)

force_off(data)
if changed:
    p.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"[淨化] 已強制關閉 reduceMotion: {p.name}")
PYEOF
done

# 3.6. 淨化 TwinDesk (MacShare) settings.json 中的個人配對裝置 ID 與藍牙 MAC
TWINDESK_CFG="$REPO_ROOT/configs/user/.config/MacShare/settings.json"
if [[ -f "$TWINDESK_CFG" ]]; then
    python3 - "$TWINDESK_CFG" << 'PYEOF'
import json, sys
from pathlib import Path

p = Path(sys.argv[1])
data = json.loads(p.read_text(encoding="utf-8"))
if isinstance(data.get("kvm"), dict):
    data["kvm"]["linkedBy"] = {}
data["pairSync"] = {}
if isinstance(data.get("drive"), dict):
    data["drive"]["phones"] = []
if isinstance(data.get("hub"), dict):
    data["hub"]["btDevices"] = {}
if isinstance(data.get("rezume"), dict):
    data["rezume"]["fileApps"] = {}
p.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
print("[淨化] 已清除 TwinDesk 個人配對裝置與藍牙 MAC: .config/MacShare/settings.json")
PYEOF
fi

# 3.7. 淨化 Gear Lever gearlever.conf，僅保留 [DEFAULT] 與 TwinDesk 的動態更新配置
GL_CONF="$REPO_ROOT/configs/user/.var/app/it.mijorus.gearlever/config/gearlever.conf"
if [[ -f "$GL_CONF" ]]; then
    python3 - "$GL_CONF" << 'PYEOF'
import configparser, sys
from pathlib import Path

p = Path(sys.argv[1])
cfg = configparser.ConfigParser(interpolation=None)
cfg.optionxform = str
cfg.read(p, encoding="utf-8")

keep_prefixes = set()
for sec in cfg.sections():
    if sec.startswith("app.") and not sec.endswith(".update_manager"):
        if cfg.get(sec, "name", fallback="").strip().lower() == "twindesk":
            keep_prefixes.add(sec)

out = configparser.ConfigParser(interpolation=None)
out.optionxform = str
for k, v in cfg.defaults().items():
    out["DEFAULT"][k] = v
for sec in cfg.sections():
    if sec in keep_prefixes or any(sec == f"{pref}.update_manager" for pref in keep_prefixes):
        new_sec = sec
        for pref in keep_prefixes:
            if sec == pref:
                new_sec = "app.__TWINDESK_APP_ID__"
            elif sec == f"{pref}.update_manager":
                new_sec = "app.__TWINDESK_APP_ID__.update_manager"
        out[new_sec] = dict(cfg.items(sec, raw=True))
        out[new_sec].pop("fetch-updates-in-background", None)

with p.open("w", encoding="utf-8") as f:
    out.write(f)
print("[淨化] 已保留 Gear Lever 中的 TwinDesk 自動更新配置: gearlever.conf")
PYEOF
fi

# 4. 泛化路徑、軟連結目標與 bookmarks.json 動態模板化
ZSHRC_CFG="$REPO_ROOT/configs/user/.zshrc"
if [[ -f "$ZSHRC_CFG" ]]; then
    sed -i -E \
        -e "s|/home/$USER|\$HOME|g" \
        -e 's/^setproxy$/unsetproxy/' \
        -e 's|^export EDITOR=.*|export EDITOR=dux-edit|' \
        -e 's|http://127\.0\.0\.1:8048|http://127.0.0.1:7890|g' \
        -e '/^export ANDROID_SDK_ROOT=/d' \
        -e '/^alias neom=/d' \
        "$ZSHRC_CFG"
    python3 - "$ZSHRC_CFG" << 'PYEOF'
import re, sys
from pathlib import Path

p = Path(sys.argv[1])
txt = p.read_text(encoding="utf-8")
txt = re.sub(r"\n?# Lazy-load Conda.*\nconda\(\) \{\n.*?\n\}\n?", "\n", txt, flags=re.S)
txt = re.sub(r"\n?## \[Completion\]\n.*?## \[/Completion\]\n?", "\n", txt, flags=re.S)
p.write_text(txt, encoding="utf-8")
PYEOF
fi

BM_CFG="$REPO_ROOT/configs/user/.config/dfiles/bookmarks.json"
if [[ -f "$BM_CFG" ]]; then
    sed -i "s|/home/$USER|/home/__VELOS_USER__|g; s|\"label\": *\"$USER\"|\"label\": \"__VELOS_USER__\"|g" "$BM_CFG"
fi

MKINITCPIO_CFG="$REPO_ROOT/configs/system/etc/mkinitcpio.conf"
if [[ -f "$MKINITCPIO_CFG" ]]; then
    sed -i -E 's/\bventoy\b *//g' "$MKINITCPIO_CFG"
fi

find "$REPO_ROOT/configs/user" -type f \( -name "*.conf" -o -name "*.json" -o -name "*.jsonc" -o -name "*.kdl" -o -name "*.toml" -o -name "*.ini" -o -name "*.desktop" -o -name "*.theme" -o -name "keyfile" \) \
    -exec sed -i "s|/home/$USER|/home/__VELOS_USER__|g" {} + 2>/dev/null || true

python3 - "$REPO_ROOT" "$USER" << 'PYEOF'
import os, sys
from pathlib import Path

repo_root = Path(sys.argv[1])
host_user = sys.argv[2]

for base_dir in [repo_root / "configs" / "user", repo_root / "configs" / "system"]:
    if not base_dir.exists():
        continue
    for root_dir, dirs, files in os.walk(base_dir):
        for name in dirs + files:
            p = Path(root_dir) / name
            if p.is_symlink():
                tgt = os.readlink(p)
                new_tgt = tgt.replace(f"/home/{host_user}/Projects/VelOS_ISO/configs/user", "/home/__VELOS_USER__")
                new_tgt = new_tgt.replace(f"{repo_root}/configs/user", "/home/__VELOS_USER__")
                new_tgt = new_tgt.replace(f"/home/{host_user}", "/home/__VELOS_USER__")
                if new_tgt != tgt:
                    p.unlink()
                    p.symlink_to(new_tgt)
PYEOF

# 5. 同步可選組件配置（optional-components/*/sync-whitelist.txt）；若本機未安裝則僅提示並略過
OPT_ROOT="$REPO_ROOT/optional-components"
OPT_MANIFEST="$OPT_ROOT/manifest.json"
if [[ -d "$OPT_ROOT" ]]; then
    for opt_wl in "$OPT_ROOT"/*/sync-whitelist.txt; do
        [[ -f "$opt_wl" ]] || continue
        comp_dir="$(dirname "$opt_wl")"
        cid="$(basename "$comp_dir")"

        # 檢查本機是否已安裝該組件套件（若 manifest 未列出套件，則檢查白名單路徑是否存在）
        installed_on_host="true"
        if [[ -f "$OPT_MANIFEST" ]] && command -v jq >/dev/null 2>&1; then
            mapfile -t req_pkgs < <(jq -r --arg id "$cid" '.components[] | select(.id == $id) | ((.packages // []) + (.aur // []))[]' "$OPT_MANIFEST" 2>/dev/null || true)
            if [[ ${#req_pkgs[@]} -gt 0 ]]; then
                for pkg in "${req_pkgs[@]}"; do
                    if ! pacman -Qi "$pkg" >/dev/null 2>&1; then
                        installed_on_host="false"
                        break
                    fi
                done
            fi
        fi

        if [[ "$installed_on_host" != "true" ]]; then
            echo "[提示] 本機未安裝可選組件 '$cid'，已略過其配置同步。"
            continue
        fi

        synced_any="false"
        while IFS= read -r line || [[ -n "$line" ]]; do
            [[ -z "$line" || "$line" =~ ^# ]] && continue
            TYPE="${line%%:*}"
            REL_PATH="${line#*:}"
            if [[ "$TYPE" == "USER" ]]; then
                SRC="$HOME/$REL_PATH"; DEST="$comp_dir/configs/user/$REL_PATH"
            elif [[ "$TYPE" == "SYS" ]]; then
                SRC="/$REL_PATH"; DEST="$comp_dir/configs/system/$REL_PATH"
            else
                continue
            fi
            if [[ -d "$SRC" ]]; then
                mkdir -p "$DEST"
                rsync -a --delete --delete-excluded \
                    --exclude='.git' --exclude='*.log' --exclude='*.bak' --exclude='*.backup*' \
                    --exclude='cache/' --exclude='Cache/' \
                    "$SRC/" "$DEST/"
                synced_any="true"
            elif [[ -f "$SRC" || -L "$SRC" ]]; then
                mkdir -p "$(dirname "$DEST")"
                rsync -a "$SRC" "$DEST"
                synced_any="true"
            fi
        done < "$opt_wl"

        if [[ "$synced_any" != "true" ]]; then
            echo "[提示] 本機未找到可選組件 '$cid' 對應的配置檔案，已略過。"
            continue
        fi

        if [[ -d "$comp_dir/configs/user" ]]; then
            find "$comp_dir/configs/user" -type f \( -name "*.conf" -o -name "*.json" -o -name "*.jsonc" -o -name "*.kdl" -o -name "*.toml" -o -name "*.ini" -o -name "*.desktop" -o -name "*.theme" -o -name "keyfile" \) \
                -exec sed -i "s|/home/$USER|/home/__VELOS_USER__|g" {} + 2>/dev/null || true
        fi
        python3 - "$comp_dir" "$USER" << 'PYEOF'
import os, sys
from pathlib import Path

comp_dir = Path(sys.argv[1])
host_user = sys.argv[2]

for base_dir in [comp_dir / "configs" / "user", comp_dir / "configs" / "system"]:
    if not base_dir.exists():
        continue
    for root_dir, dirs, files in os.walk(base_dir):
        for name in dirs + files:
            p = Path(root_dir) / name
            if p.is_symlink():
                tgt = os.readlink(p)
                new_tgt = tgt.replace(f"/home/{host_user}", "/home/__VELOS_USER__")
                if new_tgt != tgt:
                    p.unlink()
                    p.symlink_to(new_tgt)
PYEOF
        if [[ "$cid" == "win-runtime" ]]; then
            fcfg="$comp_dir/configs/user/.config/faugus-launcher/config.json"
            if [[ -f "$fcfg" ]]; then
                jq '.["steamgriddb-api-key"] = "" | .["steamgriddb-enabled"] = "False" | .playtime = "0" | .["donate-last"] = "" | .["backup-dest-dir"] = "" | .["backup-last-date"] = ""' "$fcfg" > "${fcfg}.tmp" && mv "${fcfg}.tmp" "$fcfg"
            fi
            fenv="$comp_dir/configs/user/.config/faugus-launcher/envar.json"
            if [[ -f "$fenv" ]]; then
                jq 'map(select(. != "PROTON_ENABLE_XR=1" and . != "PRESSURE_VESSEL_IMPORT_OPENXR_1_RUNTIMES=1"))' "$fenv" > "${fenv}.tmp" && mv "${fenv}.tmp" "$fenv"
            fi
        elif [[ "$cid" == "vr" ]]; then
            rm -f "$comp_dir/configs/user/.config/wivrn/cookie" \
                  "$comp_dir/configs/user/.config/wivrn/known_keys.json" \
                  "$comp_dir/configs/user/.config/wayvr/conf.d/zz-saved-state.json5"
        elif [[ "$cid" == "steam" ]]; then
            rm -rf "$comp_dir/configs/user/.local/share/Steam/config/loginusers.vdf" \
                   "$comp_dir/configs/user/.local/share/Steam/config/config.vdf" \
                   "$comp_dir/configs/user/.local/share/Steam/config/avatarcache" \
                   "$comp_dir/configs/user/.local/share/Steam/config/htmlcache" \
                   "$comp_dir/configs/user/.local/share/Steam/config/vrlink" \
                   "$comp_dir/configs/user/.local/share/Steam/config/lighthouse" \
                   "$comp_dir/configs/user/.local/share/Steam/config/chaperone_info.vrchap"
        elif [[ "$cid" == "vscodium" ]]; then
            rm -rf "$comp_dir/configs/user/.config/VSCodium/User/globalStorage" \
                   "$comp_dir/configs/user/.config/VSCodium/User/History" \
                   "$comp_dir/configs/user/.config/VSCodium/User/workspaceStorage"
        fi
        echo "[可選組件] 已同步並淨化 '$cid' 配置。"
    done
fi

echo "==> 同步與淨化全部完成！"
