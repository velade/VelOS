# 載入外部全域環境變數設定
GLOBAL_ENV_FILE="$HOME/.config/niri/configs/global_envs.env"

if [[ -r "$GLOBAL_ENV_FILE" ]]; then
    set -a
    source "$GLOBAL_ENV_FILE"
    set +a
fi

unset GLOBAL_ENV_FILE
# 確保 PATH 陣列中的路徑唯一且不重複
typeset -U path PATH