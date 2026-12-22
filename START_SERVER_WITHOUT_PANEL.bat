@echo off
cd /d "%~dp0server-data"
"%~dp0artifacts\FXServer.exe" +set gamename rdr3 +set onesync on +exec server.cfg
echo.
echo Server stopped.
pause
