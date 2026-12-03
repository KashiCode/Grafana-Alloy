New-Item -ItemType Directory -Path C:\Scripts -Force | Out-Null
notepad C:\Scripts\wsb-backup.ps1

powershell -NoProfile -ExecutionPolicy Bypass -File C:\Scripts\wsb-backup.ps1
Get-Content "C:\Program Files\GrafanaLabs\Alloy\textfile_inputs\wsb_backup.prom"
Get-Content "C:\Program Files\GrafanaLabs\Alloy\textfile_inputs\backup_pause.prom"

$action   = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -ExecutionPolicy Bypass -File "C:\Scripts\wsb-backup.ps1"'
$trigger  = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 15)
$settings = New-ScheduledTaskSettingsSet -Priority 4 -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName 'Grafana - Windows Server Backup' -Action $action -Trigger $trigger -Settings $settings -User 'SYSTEM' -RunLevel Highest

#confirm in grafana 

wsb_scrape_success{site="SITE-NAME"}