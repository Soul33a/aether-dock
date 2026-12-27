@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0AetherDock.ps1"
if errorlevel 1 (
  echo Aether Dock did not start.
  echo Right-click this file, choose Properties, and tick Unblock if you see it.
  pause
)
