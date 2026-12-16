#!/usr/bin/env bash
set -euo pipefail

MOUNT_POINT="${MOUNT_POINT:-/mnt/swap}"
SWAPFILE_NAME="${SWAPFILE_NAME:-swapfile}"
LOOP_STATE_FILE="/run/auto-swap.loop"

GIB_BYTES=$((1024 * 1024 * 1024))

calc_swapfile_size() {
  local target_dir="$1"
  local avail_bytes avail_gib

  avail_bytes="$(df -B1 --output=avail "${target_dir}" | awk 'NR==2 {print $1}')"
  if [[ -z "${avail_bytes}" || ! "${avail_bytes}" =~ ^[0-9]+$ ]]; then
    echo "錯誤: 無法取得 ${target_dir} 的剩餘空間。" >&2
    return 1
  fi

  avail_gib=$((avail_bytes / GIB_BYTES))

  if (( avail_gib < 6 )); then
    echo "剩餘可用空間不足 6G（目前約 ${avail_gib}G，最小4G，保留空間2G），取消建立 swapfile。" >&2
    return 2
  elif (( avail_gib < 10 )); then
    echo "4G"
  elif (( avail_gib < 18 )); then
    echo "8G"
  else
    echo "16G"
  fi
}

cleanup_existing_swap() {
  local sw_path="$1"
  local loop_dev=""

  loop_dev="$(losetup -j "${sw_path}" 2>/dev/null | awk -F: 'NR==1{print $1}')"

  if [[ -n "${loop_dev}" ]] && swapon --show=NAME --noheadings | grep -qx "${loop_dev}"; then
    echo "正在停用現有 swap (${loop_dev})..."
    swapoff "${loop_dev}"
  fi

  if swapon --show=NAME --noheadings | grep -qx "${sw_path}"; then
    echo "正在停用現有 swap (${sw_path})..."
    swapoff "${sw_path}"
  fi

  if [[ -n "${loop_dev}" ]]; then
    echo "正在釋放 loop 裝置 (${loop_dev})..."
    losetup -d "${loop_dev}" 2>/dev/null || true
  fi

  rm -f "${LOOP_STATE_FILE}"

  if [[ -e "${sw_path}" ]]; then
    echo "正在移除舊的 ${sw_path}..."
    rm -f "${sw_path}"
  fi
}

if [[ "${EUID}" -ne 0 ]]; then
  echo "請使用 root 權限執行此腳本" >&2
  exit 1
fi

target_dev=""
target_fstype=""
target_mount=""

# 1. 先比對 /dev/disk/by-label/（不分大小寫）
if [[ -d /dev/disk/by-label ]]; then
  shopt -s nullglob nocasematch
  for link in /dev/disk/by-label/*; do
    base="${link##*/}"
    if [[ "${base}" == "swap" ]]; then
      target_dev="$(readlink -f "${link}")"
      break
    fi
  done
  shopt -u nullglob nocasematch
fi

# 2. 沒抓到再掃 lsblk 的 LABEL / PARTLABEL
if [[ -z "${target_dev}" ]]; then
  while read -r line; do
    [[ -z "${line}" ]] && continue
    PATH_VAL=""
    FSTYPE_VAL=""
    LABEL_VAL=""
    PARTLABEL_VAL=""
    eval "${line}"

    if [[ "${LABEL_VAL,,}" == "swap" || "${PARTLABEL_VAL,,}" == "swap" ]]; then
      target_dev="${PATH_VAL}"
      target_fstype="${FSTYPE_VAL}"
      break
    fi
  done < <(lsblk -P -o PATH,FSTYPE,LABEL,PARTLABEL)
fi

if [[ -z "${target_dev}" ]]; then
  echo "未偵測到標籤為 swap 的磁碟，腳本終止。"
  exit 0
fi

target_fstype="$(blkid -s TYPE -o value "${target_dev}" 2>/dev/null || lsblk -no FSTYPE "${target_dev}" | head -n1)"
target_mount="$(lsblk -no MOUNTPOINT "${target_dev}" | awk 'NF{print; exit}')"

echo "已偵測到目標裝置: ${target_dev} (FSTYPE=${target_fstype:-unknown})"

if [[ "${target_fstype}" == "swap" ]]; then
  if swapon --show=NAME --noheadings | grep -qx "${target_dev}"; then
    echo "正在刷新現有 swap 分區 (${target_dev})..."
    swapoff "${target_dev}"
  fi
  swapon "${target_dev}"
  echo "已將 ${target_dev} 啟用為 swap。"
  exit 0
fi

if [[ -z "${target_fstype}" ]]; then
  echo "錯誤: ${target_dev} 未格式化或無法辨識檔案系統，無法直接掛載。" >&2
  exit 1
fi

if [[ -z "${target_mount}" ]]; then
  mkdir -p "${MOUNT_POINT}"
  if [[ "${target_fstype}" == "ntfs" || "${target_fstype}" == "ntfs3" ]]; then
    mount "${target_dev}" "${MOUNT_POINT}" 2>/dev/null || mount -o force "${target_dev}" "${MOUNT_POINT}"
  else
    mount "${target_dev}" "${MOUNT_POINT}"
  fi
  target_mount="${MOUNT_POINT}"
fi

swapfile_path="${target_mount%/}/${SWAPFILE_NAME}"

# 每次執行都先停用舊 swap / 釋放 loop / 刪除舊 swapfile，再依當下剩餘空間重算
cleanup_existing_swap "${swapfile_path}"

set +e
SWAPFILE_SIZE="$(calc_swapfile_size "${target_mount}")"
calc_rc=$?
set -e

if (( calc_rc == 2 )); then
  exit 0
elif (( calc_rc != 0 )); then
  exit 1
fi

if [[ "${SWAPFILE_SIZE}" == "16G" ]]; then
  show_swapfile_size="16G (MAX)"
else
  show_swapfile_size="${SWAPFILE_SIZE}"
fi

echo "正在 ${swapfile_path} 建立大小為 ${show_swapfile_size} 的 swapfile..."
if [[ "${target_fstype}" == "btrfs" ]]; then
  : > "${swapfile_path}"
  chattr +C "${swapfile_path}" 2>/dev/null || true
  truncate -s 0 "${swapfile_path}"
  fallocate -l "${SWAPFILE_SIZE}" "${swapfile_path}"
elif ! fallocate -l "${SWAPFILE_SIZE}" "${swapfile_path}" 2>/dev/null; then
  unit="${SWAPFILE_SIZE: -1}"
  num="${SWAPFILE_SIZE%?}"
  case "${unit}" in
    G|g) bs="1G" ;;
    M|m) bs="1M" ;;
    K|k) bs="1K" ;;
    *)   bs="1M"; num="${SWAPFILE_SIZE}" ;;
  esac
  dd if=/dev/zero of="${swapfile_path}" bs="${bs}" count="${num}" status=progress
fi
chmod 600 "${swapfile_path}"
mkswap "${swapfile_path}"

if swapon "${swapfile_path}" 2>/dev/null; then
  echo "已直接啟用 swapfile: ${swapfile_path}"
  exit 0
fi

echo "直接 swapon 失敗（常見於 NTFS/exFAT 等檔案系統），改用 loop 裝置掛載..."
loop_dev="$(losetup --find --show "${swapfile_path}")"

if swapon "${loop_dev}"; then
  printf '%s\t%s\n' "${loop_dev}" "${swapfile_path}" > "${LOOP_STATE_FILE}"
  echo "已透過 ${loop_dev} 成功啟用 swapfile: ${swapfile_path}"
else
  losetup -d "${loop_dev}" 2>/dev/null || true
  echo "錯誤: 無法透過 loop 裝置啟用 ${swapfile_path}" >&2
  exit 1
fi