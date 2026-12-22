# Copper Creek updater. UPDATE_SERVER.bat downloads the newest copy of this script and runs it.
# Brings the server's files up to date from GitHub. Never touches: the database contents (only adds new items or tables
# an update needs), secrets.cfg, local.cfg, txData, saved data files, backups, the server program.
param([Parameter(Mandatory = $true)][string]$Root, [switch]$Yes, [string]$Repo = 'https://github.com/gosalosey/RedMserver.git')
$ErrorActionPreference = 'Continue'   # native programs print warnings; every step checks its own result
$Root = (Resolve-Path -LiteralPath $Root).Path.TrimEnd('\')
Set-Location -LiteralPath $Root
function Say($t, $c = 'Gray') { Write-Host $t -ForegroundColor $c }
function Stop-Here($t) { Say ''; Say $t 'Red'; Say 'Nothing more was changed.' 'Red'; exit 1 }
function Ask($q) { if ($Yes) { return $true }; return (Read-Host "$q (Y/N)") -match '^[Yy]' }
function Invoke-Git { $o = @(& git.exe @args 2>&1 | ForEach-Object { "$_" }); if ($LASTEXITCODE -ne 0) { throw "git $($args -join ' ') failed: $o" }; $o }

Say '== Copper Creek update ==' 'Cyan'
Say "Server folder: $Root"
if (-not (Test-Path 'server-data\server.cfg')) { Stop-Here 'This is not the server folder (no server-data\server.cfg). Put UPDATE_SERVER.bat next to START_SERVER.bat.' }

# --- Git (downloads the changes) ---
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Say 'Git is needed to download updates and is not installed.' 'Yellow'
    if ((Get-Command winget -ErrorAction SilentlyContinue) -and (Ask 'Install Git now (about 60 MB)?')) {
        winget install --id Git.Git -e --source winget --accept-package-agreements --accept-source-agreements
        $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
    }
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Stop-Here 'Install Git from https://git-scm.com/download/win , then run UPDATE_SERVER.bat again.' }
}
git config --global --add safe.directory ($Root -replace '\\', '/') 2>$null | Out-Null

# --- Database login (from secrets.cfg) and MariaDB ---
$secrets = Get-Content -LiteralPath 'server-data\secrets.cfg' -Raw -ErrorAction SilentlyContinue
if ($secrets -notmatch 'mysql://([^:]+):([^@]*)@([^:/"]+):?(\d*)/([^?"]+)') { Stop-Here 'Could not read the database login from server-data\secrets.cfg.' }
$db = @{ user = $Matches[1]; pass = $Matches[2]; host = $Matches[3]; port = $(if ($Matches[4]) { $Matches[4] } else { '3306' }); name = $Matches[5] }
$bin = @(Get-ChildItem "$env:ProgramFiles\MariaDB*", "${env:ProgramFiles(x86)}\MariaDB*" -Directory -ErrorAction SilentlyContinue |
        Where-Object { Test-Path "$($_.FullName)\bin\mysql.exe" } | Sort-Object Name -Descending | ForEach-Object { "$($_.FullName)\bin" })[0]
if (-not $bin) { Stop-Here 'MariaDB was not found on this computer.' }
$env:MYSQL_PWD = $db.pass
$dbArgs = @('-u', $db.user, '-h', $db.host, '-P', $db.port, '--default-character-set=utf8mb4')
function Sql($query) { $o = @(& "$bin\mysql.exe" @dbArgs -N -e $query $db.name 2>&1 | ForEach-Object { "$_" } | Where-Object { $_ -notmatch "^WARNING: option" }); if ($LASTEXITCODE -ne 0) { throw "database: $o" }; $o }
try { Sql 'SELECT 1' | Out-Null } catch { Stop-Here "Could not reach the database. Is MariaDB running?`n$_" }

# --- 1. A safety copy of the whole database first ---
$stamp = Get-Date -Format 'yyyy-MM-dd_HHmm'
New-Item -ItemType Directory -Force 'backups\updates' | Out-Null
$dump = "backups\updates\database_before_update_$stamp.sql"
& "$bin\mysqldump.exe" @dbArgs --single-transaction --skip-add-drop-table $db.name 2>$null | Out-File -LiteralPath $dump -Encoding utf8
if ($LASTEXITCODE -ne 0 -or (Get-Item $dump).Length -lt 1000) { Stop-Here 'Could not make the safety copy of the database.' }
Say "Safety copy of the database: $dump" 'Green'
Get-ChildItem 'backups\updates\database_before_update_*.sql' | Sort-Object Name -Descending | Select-Object -Skip 10 | Remove-Item -Force

# --- 2. This computer's own settings (ports, admins) live in server-data\local.cfg, which updates never touch ---
if (-not (Test-Path 'server-data\local.cfg')) {
    $cfg = Get-Content -LiteralPath 'server-data\server.cfg'
    $own = @($cfg | Where-Object { $_ -match '^\s*(endpoint_add_(tcp|udp)|add_principal\s+identifier\.)' })
    if (-not ($own -match 'endpoint_add_tcp')) { $own = @('endpoint_add_tcp "0.0.0.0:30120"', 'endpoint_add_udp "0.0.0.0:30120"') + $own }
    $text = @('# THIS computer only. Updates never change this file.', '# The ports players connect to:') + ($own -match '^\s*endpoint') +
            @('', '# Admins: add_principal identifier.steam:<your steam hex> group.admin') + ($own -match 'add_principal')
    Set-Content -LiteralPath 'server-data\local.cfg' -Value $text -Encoding ascii
    Say 'Made server-data\local.cfg with this computer''s ports and admins.' 'Green'
}

# --- 3. Download and apply the files ---
$first = -not (Test-Path '.git')
if ($first) {
    Say 'First update on this computer: linking the folder to GitHub (nothing is deleted).' 'Yellow'
    Invoke-Git init -q -b main | Out-Null
    Invoke-Git remote add origin $Repo | Out-Null
}
Invoke-Git config core.autocrlf false | Out-Null
Invoke-Git fetch -q origin main | Out-Null
$old = if ($first) { $null } else { (Invoke-Git rev-parse HEAD) }
$new = Invoke-Git rev-parse origin/main
if ($old -eq $new) { Say 'The files are already up to date.' 'Green' }
else {
    # keep a copy of any server file that differs (changed by hand on this computer) before it is replaced
    if ($first) { Invoke-Git reset -q origin/main | Out-Null }       # compare the folder with GitHub without changing any file yet
    $changed = @(Invoke-Git -c core.quotepath=off status --porcelain --untracked-files=no | Where-Object { $_ -match '^.M|^M' } | ForEach-Object { $_.Substring(3).Trim('"') })
    $keep = "backups\updates\files_before_update_$stamp"
    $n = 0
    foreach ($f in $changed) {
        $dest = Join-Path $keep $f
        New-Item -ItemType Directory -Force (Split-Path $dest) | Out-Null
        Copy-Item -LiteralPath $f -Destination $dest -Force
        $n++
    }
    if ($n) { Say "Copied $n server files as they were into $keep (in case you had changed one by hand)." }
    Invoke-Git reset -q --hard origin/main | Out-Null
    if ($old) {
        Say 'Changes in this update:' 'Cyan'
        Invoke-Git log --format='  - %s' "$old..$new" | ForEach-Object { Say $_ }
    }
    Say 'Files updated.' 'Green'
}

# --- 4. New items or tables an update needs (each one only once; nothing is deleted) ---
Sql 'CREATE TABLE IF NOT EXISTS cc_updates (name VARCHAR(190) PRIMARY KEY, applied_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP)' | Out-Null
$done = @(Sql 'SELECT name FROM cc_updates')
foreach ($f in (Get-ChildItem 'updates\sql\*.sql' -ErrorAction SilentlyContinue | Sort-Object Name)) {
    if ($done -contains $f.Name) { continue }
    Say "Database: adding $($f.Name)"
    $o = Get-Content -LiteralPath $f.FullName -Raw | & "$bin\mysql.exe" @dbArgs $db.name 2>&1
    if ($LASTEXITCODE -ne 0) { Stop-Here "The database step $($f.Name) failed:`n$o`nThe safety copy is $dump" }
    Sql "INSERT INTO cc_updates (name) VALUES ('$($f.Name -replace "'", "''")')" | Out-Null
}
Remove-Item Env:MYSQL_PWD

# --- 5. Restart so the update takes effect ---
$running = @(Get-CimInstance Win32_Process -Filter "Name='FXServer.exe'" | Where-Object { $_.ExecutablePath -like "$Root\*" })
Say ''
if ($running.Count -and ($old -ne $new) -and (Ask 'Restart the server now so the update takes effect? Players are sent off first so they save.')) {
    & (Join-Path $Root 'tools\restart_server.ps1')
    Say 'Server restarting.' 'Green'
} elseif ($old -ne $new) { Say 'Restart the server (or start it) for the update to take effect.' 'Yellow' }
Say 'Update finished.' 'Green'
