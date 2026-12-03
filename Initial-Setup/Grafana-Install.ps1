# 1. Install Alloy
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'
Invoke-WebRequest "https://github.com/grafana/alloy/releases/latest/download/alloy-installer-windows-amd64.exe" -OutFile "$env:TEMP\alloy-installer.exe"
& "$env:TEMP\alloy-installer.exe" /S


Restart-Service Alloy - after every config changes. 