@echo off
setlocal
title HaifengHelper - Unlink
powershell.exe -NoLogo -NoProfile -STA -ExecutionPolicy RemoteSigned -File "%~dp0Bridge.ps1" -Mode Unlink
if errorlevel 1 (
  echo See README.txt for installation help.
  pause
  exit /b 1
)
pause
exit /b 0
