if [[ -z $DISPLAY && -z $WAYLAND_DISPLAY && $(tty) == /dev/tty1 ]]; then
    # Rescue / CLI maintenance mode selected from bootloader (velos_cli=1)
    if grep -qw velos_cli /proc/cmdline 2>/dev/null; then
        echo ""
        echo "[VelOS] 已進入命令列維護模式 / Rescue Mode (CLI)"
        echo "        網路設定 / Network: nmtui   重啟 / Reboot: systemctl reboot"
        echo ""
        return 0 2>/dev/null || true
    fi

    clear 2>/dev/null || true
    export XDG_RUNTIME_DIR="/run/user/$(id -u)"
    mkdir -p "$XDG_RUNTIME_DIR" && chmod 700 "$XDG_RUNTIME_DIR"

    export LIBSEAT_BACKEND=seatd
    export WLR_LIBINPUT_NO_DEVICES=1
    export WLR_NO_HARDWARE_CURSORS=1
    export XCURSOR_THEME=Bibata-Material-Deep-Blue
    export XCURSOR_SIZE=24
    export QT_QPA_PLATFORM=wayland
    export QT_WAYLAND_DISABLE_WINDOWDECORATION=1
    export QT_AUTO_SCREEN_SCALE_FACTOR=0

    # Auto-compute QT_SCALE_FACTOR from physical monitor size (EDID) and active framebuffer
    # Target logical widths: <=24" -> 1080p, 24-36" -> 2K, 36-50" -> 4K, >50" -> 8K
    # Fallback (no EDID, e.g. simpledrm/VM): 4K=1.5, 5K/6K=2, 8K=3, 16K=6
    VELOS_SCALE=$(python3 - <<'PY' 2>/dev/null || echo "1"
import glob, math, os

fb_w, fb_h = 0, 0
try:
    with open("/sys/class/graphics/fb0/virtual_size") as f:
        parts = f.read().strip().split(",")
        if len(parts) == 2:
            fb_w, fb_h = int(parts[0]), int(parts[1])
except Exception:
    pass

if fb_w <= 0:
    for mp in sorted(glob.glob("/sys/class/drm/card*-*/modes")):
        status_path = os.path.join(os.path.dirname(mp), "status")
        try:
            if os.path.isfile(status_path) and open(status_path).read().strip() != "connected":
                continue
            first = open(mp).readline().strip()
            if "x" in first:
                w_s, h_s = first.split("x", 1)
                fb_w, fb_h = int(w_s), int(h_s)
                break
        except Exception:
            continue

diag_in = 0.0
for ep in sorted(glob.glob("/sys/class/drm/card*-*/edid")):
    status_path = os.path.join(os.path.dirname(ep), "status")
    try:
        if os.path.isfile(status_path) and open(status_path).read().strip() != "connected":
            continue
        edid = open(ep, "rb").read()
        if len(edid) >= 23 and edid[21] > 0 and edid[22] > 0:
            diag_in = math.hypot(edid[21], edid[22]) / 2.54
            break
    except Exception:
        continue

def compute_scale(w, diag):
    if w <= 0:
        return 1.0
    if diag > 0:
        if diag <= 24.0:
            target_w = 1920.0
        elif diag <= 36.0:
            target_w = 2560.0
        elif diag <= 50.0:
            target_w = 3840.0
        else:
            target_w = 7680.0
        raw = w / target_w
        snapped = round(raw * 4.0) / 4.0
        return max(1.0, min(8.0, snapped))
    if w >= 14000:
        return 6.0
    if w >= 7000:
        return 3.0
    if w >= 5000:
        return 2.0
    if w >= 3200:
        return 1.5
    if w >= 2400:
        return 1.25
    return 1.0

s = compute_scale(fb_w, diag_in)
print(f"{s:g}")
PY
)
    export QT_SCALE_FACTOR="${VELOS_SCALE:-1}"

    # Wait briefly for seatd socket to avoid racing seatd.service on fast NVMe boots
    if [[ "$LIBSEAT_BACKEND" == "seatd" && ! -S /run/seatd.sock ]]; then
        for _ in {1..50}; do
            [[ -S /run/seatd.sock ]] && break
            sleep 0.1
        done
    fi

    LOG_FILE="/tmp/velos-gui.log"

    run_gui_hw() {
        VELOS_LIVE_ISO=1 cage -s -- python3 /opt/velos-installer/installer/main.py > "$LOG_FILE" 2>&1
    }

    run_gui_sw() {
        env \
            WLR_RENDERER=pixman \
            WLR_NO_HARDWARE_CURSORS=1 \
            WLR_DRM_NO_MODIFIERS=1 \
            LIBGL_ALWAYS_SOFTWARE=1 \
            QT_QUICK_BACKEND=software \
            QTWEBENGINE_CHROMIUM_FLAGS="--disable-gpu --disable-gpu-compositing" \
            VELOS_LIVE_ISO=1 cage -s -- python3 /opt/velos-installer/installer/main.py > "$LOG_FILE" 2>&1
    }

    use_sw=0
    if grep -qw nomodeset /proc/cmdline 2>/dev/null; then
        use_sw=1
    fi

    # NVIDIA GPUs (especially RTX 50-series / Blackwell) without either the proprietary
    # nvidia module or an explicitly enabled nouveau module should go straight to safe
    # software rendering on the Live ISO.
    if [[ $use_sw -eq 0 && ! -d /sys/module/nvidia && ! -d /sys/module/nouveau ]]; then
        for vendor_file in /sys/bus/pci/devices/*/vendor(N); do
            if [[ "$(cat "$vendor_file" 2>/dev/null)" == "0x10de" ]]; then
                use_sw=1
                break
            fi
        done
    fi

    # If only a generic framebuffer (simpledrm / efifb / vesafb) is active, use software rendering.
    if [[ $use_sw -eq 0 ]]; then
        has_real_drm=0
        for card in /sys/class/drm/card[0-9]*(N); do
            [[ -L "$card/device/driver" ]] || continue
            drv=$(basename "$(readlink -f "$card/device/driver" 2>/dev/null)")
            case "$drv" in
                simple-framebuffer|simpledrm|efifb|vesafb) ;;
                *) has_real_drm=1; break ;;
            esac
        done
        if [[ $has_real_drm -eq 0 ]]; then
            use_sw=1
        fi
    fi

    rc=0
    if [[ $use_sw -eq 1 ]]; then
        run_gui_sw
        rc=$?
    else
        run_gui_hw
        rc=$?
        if [[ $rc -ne 0 ]]; then
            echo ""
            echo "[VelOS] Hardware rendering failed (exit $rc). Retrying with safe software rendering..."
            run_gui_sw
            rc=$?
        fi
    fi

    if [[ $rc -ne 0 ]]; then
        echo ""
        echo "============================================================"
        echo "  [VelOS] Graphical installer failed to start (exit $rc)."
        echo "  Full log: $LOG_FILE"
        echo "  Last 25 lines of log:"
        echo "------------------------------------------------------------"
        tail -n 25 "$LOG_FILE" 2>/dev/null || true
        echo "------------------------------------------------------------"
        echo "  Dropping to root shell."
        echo "  Tip: try rebooting into 'Safe Graphics Mode' from the boot menu."
        echo "============================================================"
        echo ""
    fi
fi
