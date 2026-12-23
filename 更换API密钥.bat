@echo off
setlocal
set "PS1=%~dp0scripts\change-api-key.ps1"
if not exist "%PS1%" set "PS1=%~dp0..\scripts\change-api-key.ps1"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%PS1%"
if errorlevel 1 (
  echo.
  echo Failed to update the API key. Press any key to close.
  pause >nul
)
endlocal
