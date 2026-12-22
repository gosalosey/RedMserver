@echo off
rem Updates the server files from GitHub. Never touches players' items, buildings, animals or your passwords.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "try { Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/gosalosey/RedMserver/main/tools/update_server.ps1' -OutFile \"$env:TEMP\cc_update.ps1\" } catch { if (Test-Path 'tools\update_server.ps1') { Copy-Item 'tools\update_server.ps1' \"$env:TEMP\cc_update.ps1\" } else { Write-Host 'Could not download the updater. Check the internet.'; exit 1 } }; & \"$env:TEMP\cc_update.ps1\" -Root (Get-Location).Path" & pause & exit /b
