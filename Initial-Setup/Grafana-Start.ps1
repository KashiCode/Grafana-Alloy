http://localhost:12345   - check grafana is running. 

up{instance="SERVERNAME"} - check grafana is reporting from dashboard. 

# 3. Lock the file and start
icacls "C:\Program Files\GrafanaLabs\Alloy\config.alloy" /inheritance:r /grant "SYSTEM:F" "Administrators:F"
Restart-Service Alloy
