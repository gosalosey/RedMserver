@echo off
setlocal EnableDelayedExpansion
cd /d "%~dp0"
echo Saves the whole database (characters, items, buildings) into copper_creek_database.sql
echo.
call :find
if not defined BIN (echo MariaDB was not found on this computer. & pause & exit /b 1)
set "PW="
for /f "tokens=3 delims=:@" %%a in ('findstr /c:"mysql://vorp:" server-data\secrets.cfg') do set "PW=%%a"
if not defined PW (echo Could not read the database login from server-data\secrets.cfg. & pause & exit /b 1)
set "OUT=copper_creek_database.sql"
set "MYSQL_PWD=!PW!"
"!BIN!\mysqldump.exe" -u vorp -h 127.0.0.1 -P 3306 --single-transaction --skip-add-drop-table --default-character-set=utf8mb4 vorpv2 > "%OUT%.part"
if errorlevel 1 (echo FAILED - see the error above. Your older save, if any, was kept. & del "%OUT%.part" & pause & exit /b 1)
> "%OUT%.new" (
  echo CREATE DATABASE IF NOT EXISTS vorpv2 CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
  echo CREATE USER IF NOT EXISTS 'vorp'@'localhost' IDENTIFIED BY '!PW!';
  echo CREATE USER IF NOT EXISTS 'vorp'@'127.0.0.1' IDENTIFIED BY '!PW!';
  echo GRANT ALL PRIVILEGES ON vorpv2.* TO 'vorp'@'localhost';
  echo GRANT ALL PRIVILEGES ON vorpv2.* TO 'vorp'@'127.0.0.1';
  echo USE vorpv2;
)
copy /b "%OUT%.new"+"%OUT%.part" "%OUT%" >nul
del "%OUT%.new" "%OUT%.part"
echo Saved: %~dp0%OUT%
echo It is PRIVATE: it holds player data and the database login.
if not defined CC_NOPAUSE pause
exit /b 0

:find
set "BIN="
for %%r in ("%ProgramFiles%" "%ProgramFiles(x86)%") do for /d %%d in ("%%~r\MariaDB*") do if exist "%%d\bin\mysqldump.exe" set "BIN=%%d\bin"
exit /b 0
