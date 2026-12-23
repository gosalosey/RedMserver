@echo off
rem Starts the txAdmin panel on port 40121 (use this when another server already has 40120). Panel: http://localhost:40121
cd /d "%~dp0"
set "TXHOST_DATA_PATH=%~dp0txData"
set TXHOST_TXA_PORT=40121
"%~dp0artifacts\FXServer.exe"
echo.
echo Server stopped.
pause
