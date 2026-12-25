@echo off
setlocal
title HaifengHelper - Watch
powershell.exe -NoLogo -NoProfile -STA -ExecutionPolicy RemoteSigned -File "%~dp0Bridge.ps1" -Mode Watch
if errorlevel 1 (
  echo See README.txt for installation help.
  pause
  exit /b 1
)
exit /b 0
