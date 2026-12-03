
#create source file
New-Item -ItemType Directory -Path 'C:\Scripts' -Force | Out-Null
New-Item -ItemType Directory -Path 'C:\Program Files\GrafanaLabs\Alloy\textfile_inputs' -Force | Out-Null

#test
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Scripts\hyperv-vms.ps1
Get-Content 'C:\Program Files\GrafanaLabs\Alloy\textfile_inputs\hyperv_vms.prom'

#schedule
$action   = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -ExecutionPolicy Bypass -File C:\Scripts\hyperv-vms.ps1'
$trigger  = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes 1)
$settings = New-ScheduledTaskSettingsSet -Priority 4 -ExecutionTimeLimit (New-TimeSpan -Minutes 5) -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName 'Grafana - Hyper-V VMs' -Action $action -Trigger $trigger -Settings $settings -User 'SYSTEM' -RunLevel Highest