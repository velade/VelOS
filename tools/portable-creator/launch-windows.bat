@echo off
cd /d "%~dp0"
python -c "import PySide6" 2>nul
if errorlevel 1 (
    python -m venv .venv
    .venv\Scripts\pip.exe install --upgrade pip PySide6
    .venv\Scripts\python.exe app.py
    exit /b
)
python app.py
