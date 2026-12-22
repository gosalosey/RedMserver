# Kick everyone (so they save), then restart the server. Works from wherever the server folder is.
$root = Split-Path -Parent $PSScriptRoot
$k = Join-Path $root 'server-data\resources\[addons]\sb_restart\kick.txt'
if (Test-Path -LiteralPath (Split-Path $k)) { Set-Content -LiteralPath $k -Value (Get-Date).Ticks -Encoding ascii; Start-Sleep 12 }
$p = Get-CimInstance Win32_Process | ? { ($_.Name -eq 'FXServer.exe' -and $_.ExecutablePath -like "$root\*") -or ($_.Name -eq 'cmd.exe' -and $_.CommandLine -like "*$(Split-Path -Leaf $root)*START_SERVER*") }
$p | sort Name | % { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep 4
Start-Process (Join-Path $root 'START_SERVER.bat') -WorkingDirectory $root
