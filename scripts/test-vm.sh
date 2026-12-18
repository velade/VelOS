#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

BOOT_ONLY=false
BOOT_USB=false
WITH_USB=false
USB_SIZE="64G"
DO_CLEAN=true
DO_CONFIG_SYNC=true
DO_REPO_UPDATE=true
DO_BUILD=true
KEEP_DISK=false
WINDOWED=false

usage() {
    cat <<'EOF'
用法: ./scripts/test-vm.sh [選項]

預設流程：
  清理舊測試暫存（保留 local-repo）→ 同步本機配置 → 增量更新 local-repo → 打包測試版 ISO → 全螢幕啟動 QEMU

選項：
  --boot              直接從現有虛擬硬碟開機（跳過清理、同步、建置與掛載 ISO）
  --boot-usb          直接從現有虛擬 USB 隨身碟開機（驗證 Ventoy 與 Portable 隨身系統啟動）
  --with-usb          附加一顆虛擬 USB 隨身碟 (.vm-test/velos-test-usb.qcow2) 供測試 Portable 模式
  --usb-size <SIZE>   指定虛擬 USB 隨身碟容量（預設 64G，例如 64G / 128G / 256G）
  --no-clean          跳過清理舊暫存檔（.vm-test / .build-work / .build-aur / out）
  --keep-disk         保留現有虛擬磁碟與虛擬 USB（不重建）
  --no-config-sync    跳過 ./scripts/sync-from-host.sh（非原版 VelOS 環境測試打包時建議使用）
  --no-repo-update    跳過 ./scripts/build-test-repo.sh（不更新 local-repo）
  --no-build          跳過 ISO 打包（自動啟用 --no-clean），直接使用 out/ 中最新的 ISO
  --windowed          以視窗模式啟動 QEMU（顯示視窗與選單列，預設為全螢幕隱藏選單列）
  -h, --help          顯示此說明訊息
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --boot)           BOOT_ONLY=true ;;
        --boot-usb)       BOOT_USB=true ;;
        --with-usb)       WITH_USB=true ;;
        --usb-size)
            shift
            USB_SIZE="${1:-256G}"
            WITH_USB=true
            ;;
        --no-clean)       DO_CLEAN=false ;;
        --keep-disk)      KEEP_DISK=true ;;
        --no-config-sync) DO_CONFIG_SYNC=false ;;
        --no-repo-update) DO_REPO_UPDATE=false ;;
        --no-build)       DO_BUILD=false; DO_CLEAN=false ;;
        --windowed)       WINDOWED=true ;;
        -h|--help)        usage; exit 0 ;;
        *)
            echo "未知選項: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
    shift
done

USB_ARGS=()

if [[ "$BOOT_USB" == true ]]; then
    if [[ ! -f .vm-test/velos-test-usb.qcow2 ]]; then
        echo "錯誤：找不到 .vm-test/velos-test-usb.qcow2，請先使用 --with-usb 安裝測試。" >&2
        exit 1
    fi
    ISO_ARGS=()
    USB_ARGS=(
        -device qemu-xhci,id=xhci
        -drive if=none,id=usbdisk,file=.vm-test/velos-test-usb.qcow2,format=qcow2
        -device usb-storage,drive=usbdisk,bus=xhci.0,bootindex=1
    )
elif [[ "$BOOT_ONLY" == true ]]; then
    if [[ ! -f .vm-test/velos-test-disk.qcow2 ]]; then
        echo "錯誤：找不到 .vm-test/velos-test-disk.qcow2，無法使用 --boot 直接開機。" >&2
        exit 1
    fi
    ISO_ARGS=()
else
    if [[ "$DO_CLEAN" == true ]]; then
        echo "==> 1. 清理舊的測試暫存檔（保留 local-repo）..."
        CLEAN_TARGETS=(.build-work .build-aur out iso-builder/profile/airootfs/opt/velos-installer /tmp/velos-install.log /tmp/velos-install.json)
        [[ "$KEEP_DISK" == false ]] && CLEAN_TARGETS+=(.vm-test)
        rm -rf "${CLEAN_TARGETS[@]}" 2>/dev/null || true
        if ls -d "${CLEAN_TARGETS[@]}" >/dev/null 2>&1; then
            if sudo -n true 2>/dev/null; then
                sudo rm -rf "${CLEAN_TARGETS[@]}"
            else
                pkexec rm -rf "${CLEAN_TARGETS[@]}"
            fi
        fi
    else
        echo "==> 1. [已跳過] 清理舊測試暫存檔 (--no-clean)"
    fi

    if [[ "$DO_CONFIG_SYNC" == true ]]; then
        echo "==> 2. 同步本機配置..."
        ./scripts/sync-from-host.sh
    else
        echo "==> 2. [已跳過] 同步本機配置 (--no-config-sync)"
    fi

    if [[ "$DO_REPO_UPDATE" == true ]]; then
        echo "==> 3. 增量更新 local-repo（補齊缺失與更新新版套件）..."
        ./scripts/build-test-repo.sh
    else
        echo "==> 3. [已跳過] 增量更新 local-repo (--no-repo-update)"
    fi

    if [[ "$DO_BUILD" == true ]]; then
        echo "==> 4. 打包測試版 ISO..."
        if sudo -n true 2>/dev/null; then
            sudo ./iso-builder/build-iso.sh
        else
            pkexec "$REPO_ROOT/iso-builder/build-iso.sh"
        fi
    else
        echo "==> 4. [已跳過] 打包測試版 ISO (--no-build)"
    fi

    mkdir -p .vm-test
    if [[ "$KEEP_DISK" == false || ! -f .vm-test/velos-test-disk.qcow2 ]]; then
        qemu-img create -f qcow2 .vm-test/velos-test-disk.qcow2 40G
    fi
    if [[ ! -f .vm-test/OVMF_VARS.fd ]]; then
        cp /usr/share/edk2/x64/OVMF_VARS.4m.fd .vm-test/OVMF_VARS.fd
    fi

    if [[ "$WITH_USB" == true ]]; then
        if [[ "$KEEP_DISK" == false || ! -f .vm-test/velos-test-usb.qcow2 ]]; then
            echo "==> 建立虛擬 USB 隨身碟 (${USB_SIZE}，稀疏映像)..."
            qemu-img create -f qcow2 .vm-test/velos-test-usb.qcow2 "$USB_SIZE"
        fi
        USB_ARGS=(
            -device qemu-xhci,id=xhci
            -drive if=none,id=usbdisk,file=.vm-test/velos-test-usb.qcow2,format=qcow2
            -device usb-storage,drive=usbdisk,bus=xhci.0
        )
    fi

    LATEST_ISO="$(ls -t out/*.iso 2>/dev/null | head -n1 || true)"
    if [[ -z "$LATEST_ISO" ]]; then
        echo "錯誤：out/ 目錄中找不到 ISO 映像檔。" >&2
        exit 1
    fi
    ISO_ARGS=(-cdrom "$LATEST_ISO" -boot d)
fi

if [[ "$WINDOWED" == true ]]; then
    DISPLAY_ARGS=(-display "gtk,gl=on,show-menubar=on")
    MODE_DESC="視窗模式"
else
    DISPLAY_ARGS=(-display "gtk,gl=on,show-menubar=off" -full-screen)
    MODE_DESC="全螢幕、隱藏選單列"
fi

echo "==> 5. 啟動 QEMU 測試（${MODE_DESC}）..."
exec qemu-system-x86_64 \
    -enable-kvm -cpu host -m 8192 -smp 4 \
    -drive if=pflash,format=raw,readonly=on,file=/usr/share/edk2/x64/OVMF_CODE.4m.fd \
    -drive if=pflash,format=raw,file=.vm-test/OVMF_VARS.fd \
    -drive file=.vm-test/velos-test-disk.qcow2,if=virtio,format=qcow2 \
    "${USB_ARGS[@]}" \
    "${ISO_ARGS[@]}" \
    -device virtio-vga-gl \
    "${DISPLAY_ARGS[@]}" \
    -netdev user,id=net0 -device virtio-net-pci,netdev=net0
