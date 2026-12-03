# Online tile per server (1 = sending data)
max by (instance) (up{site="SITE-NAME", job="integrations/windows"})

# One named server, showing 0 instead of blank when it stops reporting
max(up{site="SITE-NAME", job="integrations/windows", instance="SERVERNAME"}) or vector(0)

# Percentage of the last 7 days each server was reporting
100 * max by (instance) (avg_over_time(up{site="SITE-NAME", job="integrations/windows"}[7d]))

# Windows edition and build per server (use a Table panel; the detail is in the labels)
windows_os_info{site="SITE-NAME"}

# Percentage of RAM in use
100 * (1 - max by (instance) (windows_memory_available_bytes{site="SITE-NAME"})
         / max by (instance) (windows_memory_physical_total_bytes{site="SITE-NAME"}))

# GB of RAM free
max by (instance) (windows_memory_available_bytes{site="SITE-NAME"}) / 1024^3

# Committed memory as a percentage of the limit (RAM plus page file)
100 * max by (instance) (windows_memory_committed_bytes{site="SITE-NAME"})
    / max by (instance) (windows_memory_commit_limit{site="SITE-NAME"})

    # Percentage free per drive
100 * max by (instance, volume) (windows_logical_disk_free_bytes{site="SITE-NAME"})
    / max by (instance, volume) (windows_logical_disk_size_bytes{site="SITE-NAME"})

# GB free per drive
max by (instance, volume) (windows_logical_disk_free_bytes{site="SITE-NAME"}) / 1024^3

# Forecast: GB free in 30 days, based on the last 7 days' trend (negative = will fill)
max by (instance, volume) (predict_linear(windows_logical_disk_free_bytes{site="SITE-NAME"}[7d], 30 * 86400)) / 1024^3

# How busy each drive is, as a percentage of time
100 * (1 - max by (instance, volume) (rate(windows_logical_disk_idle_seconds_total{site="SITE-NAME"}[5m])))

# Running tile per watched service on one server
max by (name) (windows_service_state{site="SITE-NAME", instance="SERVERNAME", state="running"})

# Only the services that are stopped
max by (instance, name) (windows_service_state{site="SITE-NAME", state="running"}) == 0

# Stopped services that are set to start automatically (the ones that matter)
(max by (instance, name) (windows_service_state{site="SITE-NAME", state="running"}) == 0)
  and on (instance, name)
(max by (instance, name) (windows_service_start_mode{site="SITE-NAME", start_mode="auto"}) == 1)

# Services that stopped or started in the last 24 hours, with how many times
max by (instance, name) (changes(windows_service_state{site="SITE-NAME", state="running"}[24h])) > 0

# Minutes since each check script last wrote its file (catches a dead scheduled task)
(time() - max by (instance, file) (windows_textfile_mtime_seconds{site="SITE-NAME"})) / 60

# Any collector that is failing
windows_exporter_collector_success{site="SITE-NAME"} == 0


# Several services at once, one result each
max by (name) (windows_service_state{site="SITE-NAME", name=~"DHCPServer|WDSServer", state="running"})

# Partial match (everything starting with InVentry)
max by (name) (windows_service_state{site="SITE-NAME", name=~"InVentry.*", state="running"})

# Ignore upper and lower case
max by (name) (windows_service_state{site="SITE-NAME", name=~"(?i)dhcpserver", state="running"})

# Find it by the friendly display name instead
max by (instance, name) (windows_service_state{site="SITE-NAME", state="running"})
  * on (instance, name) group_left (display_name)
max by (instance, name, display_name) (windows_service_info{site="SITE-NAME", display_name=~"(?i).*data gateway.*"})