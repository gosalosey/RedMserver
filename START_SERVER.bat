@echo off
rem Starts the txAdmin panel, and the panel starts the RedM server. Panel: http://localhost:40120
cd /d "%~dp0"
set "TXHOST_DATA_PATH=%~dp0txData"
set TXHOST_TXA_PORT=40120
"%~dp0artifacts\FXServer.exe"
echo.
echo Server stopped.
pause
