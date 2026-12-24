# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

HISTFILE=~/.histfile
HISTSIZE=10000
SAVEHIST=10000
bindkey -e

zstyle :compinstall filename "$HOME/.zshrc"
autoload -Uz compinit
compinit

export LANG=zh_TW.UTF-8
export EDITOR=dux-edit
source ~/.zshthemes/powerlevel10k/powerlevel10k.zsh-theme
setopt nonomatch
setopt interactivecomments
# ==== CYBERPUNK 系統資訊函數 (中文版) ====

# 核心顯示函數，會被 setproxy 和 unsetproxy 呼叫
# 接受一個參數 $1 來決定顯示的代理狀態
system_info() {
    # 1. 定義顏色代碼
    local CYAN='\e[1;36m'
    local GREEN='\e[1;32m'
    local RED='\e[1;31m'
    local YELLOW='\e[1;33m'
    local MAGENTA='\e[1;35m'
    local GREY='\e[90m'
    local WHITE='\e[1;37m'
    local RESET='\e[0m'

    # 2. 獲取系統資訊
    local USER_ID=$(whoami)
    local HOST_NODE=$(uname -n)
    local KERNEL_S=$(uname -s)
    local KERNEL_R=$(uname -r)
    local KERNEL_M=$(uname -m)
    local SESSION_UP=$(uptime -p | sed 's/up //')

    # 3. 根據傳入的參數 $1 決定代理狀態的顯示
    local PROXY_DISPLAY=""
    if [[ "$1" == "On" ]]; then
        # 如果是 'On'，顯示為 網路連線 : 代理 (綠色)
        PROXY_DISPLAY="${MAGENTA}  網路連線${RESET} : ${GREEN}代理${RESET}"
    elif [[ "$1" == "Off" ]]; then
        # 如果是 'Off'，顯示為 網路連線 : 直連 (白色)
        PROXY_DISPLAY="${MAGENTA}  網路連線${RESET} : ${WHITE}直連${RESET}"
    fi

    # 4. 渲染 Cyberpunk 風格的輸出 (全中文)
    printf "\n${CYAN}:: 節點同步中...\n${RESET}"
    printf "${GREEN}:: 操作員身份確認. [${WHITE}%s${GREEN}]\n${RESET}" "$USER_ID"
    printf "${GREY}--------------------------------------------------\n${RESET}"
    
    printf "${MAGENTA}  主機節點${RESET} : ${WHITE}%s${RESET}\n" "$HOST_NODE"
    printf "${MAGENTA}  會話類型${RESET} : ${WHITE}%s${RESET}\n" "$XDG_SESSION_TYPE"
    printf "${MAGENTA}  系統核心${RESET} : ${WHITE}%s %s${RESET} [${YELLOW}%s${RESET}]\n" "$KERNEL_S" "$KERNEL_R" "$KERNEL_M"
    printf "${MAGENTA}  上線時間${RESET} : ${WHITE}%s${RESET} [${GREEN}穩定${RESET}]\n" "$SESSION_UP"
    
    # 僅在 PROXY_DISPLAY 有內容時才列印
    if [[ -n "$PROXY_DISPLAY" ]]; then
        printf "%b\n" "$PROXY_DISPLAY"
    fi
    
    printf "${GREY}--------------------------------------------------\n${RESET}"
}

# 啟用代理的函數
setproxy() {
    # 設置所有代理環境變數
    export https_proxy=http://127.0.0.1:7890
    export http_proxy=http://127.0.0.1:7890
    export all_proxy=http://127.0.0.1:7890
    export HTTP_PROXY=http://127.0.0.1:7890
    export HTTPS_PROXY=http://127.0.0.1:7890
    export ALL_PROXY=http://127.0.0.1:7890
    
    # 呼叫 system_info 函數，並傳入 "On" 參數
    system_info "On"
}

# 關閉代理的函數
unsetproxy() {
    # 清空所有代理環境變數
    export https_proxy=
    export http_proxy=
    export all_proxy=
    export HTTP_PROXY=
    export HTTPS_PROXY=
    export ALL_PROXY=
    unset http_proxy
    unset https_proxy
    unset all_proxy
    unset HTTP_PROXY
    unset HTTPS_PROXY
    unset ALL_PROXY
    
    # 呼叫 system_info 函數，並傳入 "Off" 參數
    system_info "Off"
}

# 同步最新代理狀態至 VELOS_PROXY（環境變數不存在時視為 Off）
_velos_proxy_env=""
if [[ -r "${XDG_RUNTIME_DIR:-/run/user/$UID}/velos-proxy.env" && -r /run/velos-proxy.env ]]; then
    if [[ "${XDG_RUNTIME_DIR:-/run/user/$UID}/velos-proxy.env" -nt /run/velos-proxy.env ]]; then
        _velos_proxy_env="${XDG_RUNTIME_DIR:-/run/user/$UID}/velos-proxy.env"
    else
        _velos_proxy_env="/run/velos-proxy.env"
    fi
elif [[ -r "${XDG_RUNTIME_DIR:-/run/user/$UID}/velos-proxy.env" ]]; then
    _velos_proxy_env="${XDG_RUNTIME_DIR:-/run/user/$UID}/velos-proxy.env"
elif [[ -r /run/velos-proxy.env ]]; then
    _velos_proxy_env="/run/velos-proxy.env"
fi
[[ -n "$_velos_proxy_env" ]] && source "$_velos_proxy_env"
unset _velos_proxy_env

if [[ "${VELOS_PROXY:-Off}" == "On" ]]; then
    system_info "On"
else
    system_info "Off"
fi

# 備份配置檔案
backupconfig() (
    local dotfile_dir="$HOME/Applications/Dotfile"
    cd -- "$dotfile_dir" || return 1

    local items=(
        # Dotfile 根目錄下的整體項（排除 .git 和 .gitignore）
        ".fonts"
        ".ssh"
        ".zshthemes"
        ".bash_profile"
        ".bashrc"
        ".p10k.zsh"
        ".zprofile"
        ".zshrc"
        ".zshenv"
        ".gtkrc-2.0"

        # .local 下的選定項
        ".local/bin"
        ".local/share/dankcal"
        ".local/share/fcitx5"
        ".local/share/icons"
        ".local/share/nwg-look"

        # .config 下的選定項
        ".config/autostart"
        ".config/dankcal"
        ".config/dfiles"
        ".config/dms"
        ".config/environment.d"
        ".config/fcitx"
        ".config/fcitx5"
        ".config/fontconfig"
        ".config/gtk-3.0"
        ".config/gtk-4.0"
        ".config/kitty"
        ".config/Kvantum"
        ".config/niri"
        ".config/nwg-look"
        ".config/qt5ct"
        ".config/qt6ct"
        ".config/VSCodium"
        ".config/wireplumber"
        ".config/yazi"
        ".config/mimeapps.list"
        ".config/user-dirs.dirs"
        ".config/user-dirs.locale"
        ".config/matugen"
        ".config/fastfetch"
        ".config/neofetch"
    )

    echo "1. 從當前用戶上傳"
    echo "2. 下載到當前用戶"
    echo "3. 僅上傳"
    echo "4. 僅下載"
    printf "請選擇 [1-4]: "
    local choice
    read -r choice

    case "$choice" in
        1)
            # 從當前用戶複製到倉庫（排除 .git 與 .gitignore 定義的忽略項，完全同步並刪除已移除的檔案）
            local gitignore="$dotfile_dir/.gitignore"
            local exclude_args=(--exclude='.git')
            if [[ -f "$gitignore" ]]; then
                exclude_args+=(--exclude-from="$gitignore")
            fi

            for item in "${items[@]}"; do
                local src="$HOME/$item"
                local dst="$dotfile_dir/$item"
                if [[ -d "$src" ]]; then
                    # 完全同步目錄，刪除目標端多餘檔案，並清理已忽略的快取檔案
                    rsync -a --delete --delete-excluded \
                        "${exclude_args[@]}" \
                        -R "$HOME/./$item/" "$dotfile_dir/"
                elif [[ -f "$src" || -L "$src" ]]; then
                    mkdir -p "$(dirname "$dst")"
                    rsync -a \
                        "${exclude_args[@]}" \
                        -R "$HOME/./$item" "$dotfile_dir/"
                else
                    # 本地已不存在該項目，若倉庫中存在則同步刪除
                    if [[ -e "$dst" || -L "$dst" ]]; then
                        echo "\033[31m[同步刪除] 本地已刪除，同步移除倉庫內容: $item\033[0m"
                        rm -rf "$dst"
                    else
                        echo "\033[33m[跳過] 來源不存在: ~/$item\033[0m"
                    fi
                fi
            done

            git add .

            local default_msg="$(date +'%Y-%m-%d %H:%M:%S')"
            local input_msg=""
            printf "Commit message [%s]: " "$default_msg"
            read -r input_msg

            git commit -m "${input_msg:-$default_msg}"
            git pull --rebase -X theirs
            git push
            ;;
        2)
            # 從遠程下載並覆蓋到當前用戶
            git fetch --all && git reset --hard @{u} || return 1

            local gitignore="$dotfile_dir/.gitignore"
            local exclude_args=(--exclude='.git')
            if [[ -f "$gitignore" ]]; then
                exclude_args+=(--exclude-from="$gitignore")
            fi

            for item in "${items[@]}"; do
                local src="$dotfile_dir/$item"
                local dst="$HOME/$item"
                if [[ -d "$src" ]]; then
                    # 倉庫同步到本地，刪除已在倉庫被移除的檔案，但保留本地被 .gitignore 忽略的私有/快取檔案
                    rsync -a --delete \
                        "${exclude_args[@]}" \
                        -R "$dotfile_dir/./$item/" "$HOME/"
                elif [[ -f "$src" || -L "$src" ]]; then
                    mkdir -p "$(dirname "$dst")"
                    rsync -a \
                        "${exclude_args[@]}" \
                        -R "$dotfile_dir/./$item" "$HOME/"
                else
                    # 倉庫中已不存在該項目，若本地存在則同步刪除
                    if [[ -e "$dst" || -L "$dst" ]]; then
                        echo "\033[31m[同步刪除] 倉庫已刪除，同步移除本地檔案: $item\033[0m"
                        rm -rf "$dst"
                    else
                        echo "\033[33m[跳過] 倉庫中不存在: $item\033[0m"
                    fi
                fi
            done
            ;;
        3)
            # 僅執行 Git 提交流程
            git add .

            local default_msg="$(date +'%Y-%m-%d %H:%M:%S')"
            local input_msg=""
            printf "Commit message [%s]: " "$default_msg"
            read -r input_msg

            git commit -m "${input_msg:-$default_msg}"
            git pull --rebase -X theirs
            git push
            ;;
        4)
            # 僅執行 git pull
            git fetch --all && git reset --hard @{u} || return 1
            ;;
        *)
            echo "無效選項"
            return 1
            ;;
    esac
)

resetnetwork() {
    sudo systemctl restart NetworkManager
    sleep 1
    dms restart
}

export GTK_IM_MODULE=fcitx
export QT_IM_MODULE=fcitx
export XMODIFIERS="@im=fcitx"

alias updatedms="curl -fsSL https://install.duxlabs.dev | sh"

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh




source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
