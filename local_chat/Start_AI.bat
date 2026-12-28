@echo off
setlocal
cd /d "%~dp0"
where ollama >nul 2>&1 || (echo Install Ollama first.& goto end)
ollama list >nul 2>&1
if errorlevel 1 (
    start "" /min ollama serve
    timeout /t 5 /nobreak >nul
)
where py >nul 2>&1
if errorlevel 1 (
    python -X utf8 launcher.py
) else (
    py -3 -X utf8 launcher.py
)
:end
pause
