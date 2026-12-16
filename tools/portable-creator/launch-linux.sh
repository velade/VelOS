#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE"

if ! python3 -c "import PySide6" 2>/dev/null; then
    python3 -m venv "$HERE/.venv"
    "$HERE/.venv/bin/pip" install --upgrade pip PySide6
    exec "$HERE/.venv/bin/python3" "$HERE/app.py"
fi
exec python3 "$HERE/app.py"
