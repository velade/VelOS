#!/usr/bin/env bash

detect_cpu_vendor() {
    if grep -q "GenuineIntel" /proc/cpuinfo; then
        echo "intel"
    elif grep -q "AuthenticAMD" /proc/cpuinfo; then
        echo "amd"
    else
        echo "unknown"
    fi
}

detect_gpu_vendors() {
    local gpus=""
    if lspci | grep -qiE "VGA|3D|Display"; then
        lspci | grep -qi "NVIDIA" && gpus="$gpus nvidia"
        lspci | grep -qiE "AMD|ATI" && gpus="$gpus amd"
        lspci | grep -qi "Intel" && gpus="$gpus intel"
    fi
    echo "$gpus" | xargs
}

# 自動判斷 NVIDIA 顯卡世代與對應驅動分支：
# - Turing (GTX 16xx / RTX 20xx) 及更新架構 -> nvidia-open (官方 extra: nvidia-open-dkms)
# - Maxwell / Pascal / Volta (GTX 745/750/9xx/10xx, MX1xx-3xx, Titan X/V) -> nvidia-580xx (AUR: nvidia-580xx-dkms)
# - Kepler (GTX 6xx/7xx) -> nvidia-470xx (AUR: nvidia-470xx-dkms)
# - 更舊架構 (Fermi/Tesla) -> nouveau (開源 mesa)
detect_nvidia_driver() {
    local nv_lines
    nv_lines=$(lspci -nn | grep -iE "VGA|3D|Display" | grep -i "NVIDIA" || true)
    if [[ -z "$nv_lines" ]]; then
        echo "none"
        return
    fi

    # 1. Turing (GTX 16xx / RTX 20xx) 及更新架構（含 RTX 30/40/50、MX450/550/570、TU/GA/AD/GB 核心）
    if echo "$nv_lines" | grep -qiE "RTX|GTX 16|MX450|MX550|MX570|T4|T500|T600|T1000|T1200|T2000|A2000|A4000|A5000|A6000|L4|L40|TU10|TU11|GA10|AD10|GB20|GH10"; then
        echo "nvidia-open"
        return
    fi

    # 2. Maxwell / Pascal / Volta (GTX 745/750/9xx/10xx, GT 1030, MX1xx/2xx/3xx, TITAN X/Xp/V, Quadro M/P)
    if echo "$nv_lines" | grep -qiE "GTX 745|GTX 750|GTX 9|GTX 10|GT 10|MX1|MX2|MX3|TITAN X|TITAN V|Quadro M|Quadro P|GM10|GM20|GP10|GV10"; then
        echo "nvidia-580xx"
        return
    fi

    # 3. Kepler (GTX 6xx/7xx, GT 6xx/7xx, Quadro K, GK10/GK11/GK20)
    if echo "$nv_lines" | grep -qiE "GTX 6|GTX 7|GT 6|GT 7|Quadro K|GK10|GK11|GK20"; then
        echo "nvidia-470xx"
        return
    fi

    # 4. 更舊架構退回開源 nouveau / mesa
    echo "nouveau"
}
