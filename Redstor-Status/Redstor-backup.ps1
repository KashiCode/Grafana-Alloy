
# Output: C:\Program Files\GrafanaLabs\Alloy\textfile_inputs\redstor.prom

# ---- Per-server settings ----
$log         = 'C:\ProgramData\Redstor Pro\Backup Client ESE\logs'
$dir         = "C:\Program Files\GrafanaLabs\Alloy\textfile_inputs"
$pauseForWsb = $false   # set to $true only on a server that also runs Windows Server Backup

# ---- Optional guard for servers running Windows Server Backup ----
# Skips this run during the first 30 minutes of a Windows Server Backup job, and keeps the
# output file's timestamp fresh so the "check stopped" alert stays quiet.
if ($pauseForWsb) {
  $wsbStart = Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Backup'; Id = 1 } -MaxEvents 1 -ErrorAction SilentlyContinue
  if ($wsbStart -and ((Get-Date) - $wsbStart.TimeCreated).TotalMinutes -lt 30) {
    $prom = Join-Path $dir 'redstor.prom'
    if (Test-Path $prom) { (Get-Item $prom).LastWriteTime = Get-Date }
    exit 0
  }
}

New-Item -ItemType Directory -Path $dir -Force | Out-Null

$lines = @()
$ok    = 0

# ---- Last backup: read the newest summary file that contains a final status ----
# A backup that is still running has no "Backup Status" line yet, so it is skipped
# and the previous night's result stays on the dashboard until the new one finishes.
$summaries = @(Get-ChildItem $log -Filter 'Backup*.log_summary' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 5)
foreach ($f in $summaries) {
  $text   = @(Get-Content $f.FullName)
  $status = $null
  foreach ($l in $text) { if ($l -match 'Backup Status:\s*(.+)$') { $status = $Matches[1].Trim() } }
  if (-not $status) { continue }

  # 0 = clean, 1 = finished with warnings or errors, 2 = anything else (failed, cancelled, unrecognised)
  $result = 2
  if ($status -match '^(Completed|Successful)') { $result = 0; if ($status -match 'warning|error') { $result = 1 } }
  $errors   = @($text | Where-Object { $_ -match '^\s*ERROR' }).Count
  $warnings = @($text | Where-Object { $_ -match '^\s*WARN' }).Count
  $when     = ([DateTimeOffset]$f.LastWriteTimeUtc).ToUnixTimeSeconds()

  $lines += 'redstor_last_backup_timestamp_seconds ' + $when
  $lines += 'redstor_last_backup_result ' + $result
  $lines += 'redstor_last_backup_errors ' + $errors
  $lines += 'redstor_last_backup_warnings ' + $warnings
  $lines += 'redstor_last_backup_info{status="' + ($status -replace '["\\]', '') + '"} 1'
  $ok = 1
  break
}

# ---- Last scan: did the post-backup scan analysis succeed ----
$scan = Get-ChildItem $log -Filter 'Scan*.log' -ErrorAction SilentlyContinue | Where-Object { $_.Extension -eq '.log' } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($scan) {
  $scanOk = [int][bool](Select-String -Path $scan.FullName -Pattern 'Scan analysis status:\s*Successful' -Quiet)
  $lines += 'redstor_last_scan_ok ' + $scanOk
}

# ---- Always write the read flag, so Grafana can tell "could not read the logs" from "backup fine" ----
$lines += 'redstor_status_read_ok ' + $ok

$tmp = Join-Path $dir "redstor.tmp"
[IO.File]::WriteAllText($tmp, ($lines -join "`n") + "`n")
Move-Item $tmp (Join-Path $dir "redstor.prom") -Force