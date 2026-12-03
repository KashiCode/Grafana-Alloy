New-Item -ItemType Directory -Path C:\Scripts -Force | Out-Null
notepad C:\Scripts\hpe-drive-health.ps1

icacls C:\Scripts\hpe-drive-health.ps1 /inheritance:r /grant "SYSTEM:F" "Administrators:F"

$action   = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -ExecutionPolicy Bypass -File "C:\Scripts\hpe-drive-health.ps1"'
$trigger  = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 15)
$settings = New-ScheduledTaskSettingsSet -Priority 4 -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName 'Grafana - HPE drive health' -Action $action -Trigger $trigger -Settings $settings -User 'SYSTEM' -RunLevel Highest