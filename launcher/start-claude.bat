@echo off
setlocal
rem Start the isolated DSH workbench without a visible console window.
powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0start-claude.ps1"
if errorlevel 1 (
  echo [Claude DSH] Launch failed. Check the message above.
  pause
  exit /b 1
)
endlocal
exit /b 0
