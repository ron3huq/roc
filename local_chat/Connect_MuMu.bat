@echo off
setlocal
cd /d "%~dp0"
set "PATH=%~dp0platform-tools;%PATH%"
where adb >nul 2>&1 || (echo Add Android SDK platform-tools to PATH first.& goto end)
adb devices
set /p "port=Enter the local ADB port shown in MuMu settings: "
powershell -NoProfile -Command "$p=$env:port; if($p -notmatch '^[0-9]{1,5}$' -or [int]$p -lt 1 -or [int]$p -gt 65535){exit 1}; $d='127.0.0.1:'+$p; adb connect $d; adb -s $d reverse tcp:18765 tcp:18765; if($LASTEXITCODE){exit 1}; adb -s $d reverse --list"
if errorlevel 1 echo Check the port and authorize only your own emulator.
:end
pause
