if command -v systemctl >/dev/null 2>&1 && systemctl --user is-active --quiet 2>/dev/null; then
  while IFS= read -r line; do
    key="${line%%=*}"
    val="${line#*=}"
    [ -n "$key" ] && export "$key=$val"
  done < <(systemctl --user show-environment 2>/dev/null)
fi
