@echo off
setlocal
cd /d "%~dp0"
echo Sets up the Copper Creek database on this computer.
echo.
if not exist copper_creek_database.sql (
  echo copper_creek_database.sql is missing. Run SAVE_DATABASE.bat on the OLD computer
  echo and copy copper_creek_database.sql into this folder: %~dp0
  goto :bad
)
set "BIN="
for %%r in ("%ProgramFiles%" "%ProgramFiles(x86)%") do for /d %%d in ("%%~r\MariaDB*") do if exist "%%d\bin\mysql.exe" set "BIN=%%d\bin"
if not defined BIN for /f "delims=" %%p in ('where mysql.exe 2^>nul') do if not defined BIN set "BIN=%%~dpp."
if not defined BIN (
  echo MariaDB is not installed on this computer. The server needs it.
  echo   1. Get it from https://mariadb.org/download/  ^(Windows, MSI^)
  echo   2. Install it. Choose a root password and write it down. Keep port 3306.
  echo   3. Run this file again.
  goto :bad
)
echo Using: %BIN%
if not defined CC_ROOT set "CC_ROOT=-u root -p -P 3306"
echo Type the MariaDB ROOT password you chose when installing it. Nothing shows while you type.
"%BIN%\mysql.exe" %CC_ROOT% -h 127.0.0.1 --default-character-set=utf8mb4 < copper_creek_database.sql
if errorlevel 1 (
  echo.
  echo FAILED - see the error above.
  echo  "Access denied"   = wrong root password, try again.
  echo  "Can't connect"   = MariaDB is not running. Restart the computer and try again.
  echo  "Unknown collation" = MariaDB here is too old. Install version 11.6 or newer.
  echo  "already exists"  = the database is already set up here. Nothing was changed.
  goto :bad
)
if exist txData\default\config.json powershell -NoProfile -ExecutionPolicy Bypass -Command "$f=(Resolve-Path 'txData\default\config.json').Path; $d=(Get-Location).Path.Replace('\','/').TrimEnd('/')+'/server-data/'; $t=[IO.File]::ReadAllText($f); $t=[regex]::Replace($t,'[A-Za-z]:[\w\W]*?/server-data/',{$d}); [IO.File]::WriteAllText($f,$t)"
if errorlevel 1 (echo The database is ready, but the panel setting could not be changed. & goto :bad)
echo.
echo Database ready. Now run START_SERVER.bat
if not defined CC_NOPAUSE pause
exit /b 0
:bad
echo.
if not defined CC_NOPAUSE pause
exit /b 1
