@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -File "%~dp0build-apk.ps1"
pause
