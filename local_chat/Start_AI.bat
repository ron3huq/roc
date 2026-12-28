@echo off
setlocal
cd /d "%~dp0"
where ollama >nul 2>&1 || (echo Install Ollama first.& goto end)
ollama list >nul 2>&1
if errorlevel 1 (
    start "" /min ollama serve
    timeout /t 5 /nobreak >nul
)
ollama show qwen3:4b >nul 2>&1
if errorlevel 1 (
    ollama show qwen2.5:3b >nul 2>&1 || (echo Start Ollama and run ollama pull qwen2.5:3b first.& goto end)
)
where py >nul 2>&1
if errorlevel 1 (
    python -X utf8 launcher.py
) else (
    py -3 -X utf8 launcher.py
)
:end
pause
