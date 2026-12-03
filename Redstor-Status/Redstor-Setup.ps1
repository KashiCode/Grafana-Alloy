# check backup names first 

$log = 'C:\ProgramData\Redstor Pro\Backup Client ESE\logs'
Get-ChildItem $log | Sort-Object LastWriteTime -Descending | Select-Object -First 10 LastWriteTime, Length, Name



powershell -NoProfile -ExecutionPolicy Bypass -File C:\Scripts\redstor-status.ps1
Get-Content "C:\Program Files\GrafanaLabs\Alloy\textfile_inputs\redstor.prom"

$action   = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -ExecutionPolicy Bypass -File "C:\Scripts\redstor-status.ps1"'
$trigger  = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 15)
$settings = New-ScheduledTaskSettingsSet -Priority 4 -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName 'Grafana - Redstor status' -Action $action -Trigger $trigger -Settings $settings -User 'SYSTEM' -RunLevel Highest