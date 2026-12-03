# Windows Server Backup status check -> Grafana Alloy textfile
# Asks Windows Server Backup for its last result, and the event log for how that run ended.
# Run with powershell.exe, as SYSTEM, from a scheduled task every 15 minutes.
# Output: C:\Program Files\GrafanaLabs\Alloy\textfile_inputs\wsb_backup.prom
#         C:\Program Files\GrafanaLabs\Alloy\textfile_inputs\backup_pause.prom

# ---- Per-server settings ----
$dir         = "C:\Program Files\GrafanaLabs\Alloy\textfile_inputs"
$pauseForWsb = $true    # skip this check for the first 30 minutes of a backup job (recommended)

New-Item -ItemType Directory -Path $dir -Force | Out-Null

# ---- Backup-start guard ----
# This check talks to the backup engine, so it stays out of the way while a job is starting.
# The pause state is published so the dashboard can show "Paused" instead of a stale reading.
$paused = 0
if ($pauseForWsb) {
  $wsbStart = Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Backup'; Id = 1 } -MaxEvents 1 -ErrorAction SilentlyContinue
  $paused   = [int]($wsbStart -and ((Get-Date) - $wsbStart.TimeCreated).TotalMinutes -lt 30)
}
$pauseFile = Join-Path $dir 'backup_pause'
[IO.File]::WriteAllText("$pauseFile.tmp", "checks_paused_for_backup $paused`n")
Move-Item "$pauseFile.tmp" "$pauseFile.prom" -Force

if ($paused) {
  # Keep the output file's timestamp fresh so the "check stopped" alert stays quiet, then stop.
  $prom = Join-Path $dir 'wsb_backup.prom'
  if (Test-Path $prom) { (Get-Item $prom).LastWriteTime = Get-Date }
  exit 0
}

# ---- Read the backup status ----
$lines = @()
$ok    = 1

try {
  $s  = Get-WBSummary -ErrorAction Stop

  # When the last GOOD backup started (Windows records the start time, not the finish)
  $ts = ([DateTimeOffset]$s.LastSuccessfulBackupTime).ToUnixTimeSeconds()
  $lines += "wsb_last_success_timestamp_seconds $ts"

  # 0 = the last attempt worked, 1 = it failed
  $lines += "wsb_last_result $([int]($s.LastBackupResultHR -ne 0))"

  # 1 while a backup is in progress (idle reads NoOperationInProgress)
  $lines += "wsb_running $([int]("$($s.CurrentOperationStatus)" -ne 'NoOperationInProgress'))"

  # Event 4 = finished successfully, event 7 = completed with errors or warnings
  $e = Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-Backup'; Id = 4, 7 } -MaxEvents 1 -ErrorAction SilentlyContinue
  if ($e) { $lines += "wsb_last_warning $([int]($e.Id -eq 7))" }

  # When the previous job finished and how long it took
  $j = Get-WBJob -Previous 1 -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($j -and $j.StartTime -and $j.EndTime -and ($j.EndTime -gt $j.StartTime)) {
    $lines += "wsb_last_finish_timestamp_seconds $(([DateTimeOffset]$j.EndTime).ToUnixTimeSeconds())"
    $lines += "wsb_last_duration_seconds $([int]($j.EndTime - $j.StartTime).TotalSeconds)"
  }
} catch { $ok = 0; Write-Output $_.Exception.Message }

# ---- Always write the read flag, so Grafana can tell "could not ask" from "backup fine" ----
$lines += "wsb_scrape_success $ok"

$tmp = Join-Path $dir "wsb_backup.tmp"
[IO.File]::WriteAllText($tmp, ($lines -join "`n") + "`n")
Move-Item $tmp (Join-Path $dir "wsb_backup.prom") -Force