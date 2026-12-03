
# Ensure Ilo scrape sucess is working.  
hpe_ilo_scrape_success{site="SITE-NAME"}

# Health of every drive, one result per bay
max by (server, bay) (hpe_drive_health{site="SITE-NAME"})

# Only drives that are not healthy
max by (server, bay, model, serial) (hpe_drive_health{site="SITE-NAME"}) > 0

# Only drives that have failed outright
max by (server, bay, model, serial) (hpe_drive_health{site="SITE-NAME"}) == 2

# Worst drive state per server (a single 0 to 3 figure for a summary tile)
max by (server) (hpe_drive_health{site="SITE-NAME"})

# One server only
max by (bay) (hpe_drive_health{site="SITE-NAME", server="SERVERNAME"})

# One bay only (bay 3, whichever port and box it is on)
max(hpe_drive_health{site="SITE-NAME", server="SERVERNAME", bay=~".*:3"})

# Model and serial number of every drive (use a Table panel; the detail is in the labels)
hpe_drive_health{site="SITE-NAME"}

# Number of drives the iLO reports per server
count by (server) (hpe_drive_health{site="SITE-NAME"})

# Number of drives per model
count by (server, model) (hpe_drive_health{site="SITE-NAME"})

# Health of every array
max by (server, controller, drive, raid) (hpe_logical_drive_health{site="SITE-NAME"})

# Only arrays that are degraded or failed
max by (server, controller, drive, raid) (hpe_logical_drive_health{site="SITE-NAME"}) > 0

# Number of arrays per server
count by (server) (hpe_logical_drive_health{site="SITE-NAME"})

# 1 if the iLO answered on the last run
max by (server) (hpe_ilo_scrape_success{site="SITE-NAME"})

# Servers whose iLO is not answering
max by (server) (hpe_ilo_scrape_success{site="SITE-NAME"}) == 0

# Percentage of the last 24 hours the iLO answered
100 * max by (server) (avg_over_time(hpe_ilo_scrape_success{site="SITE-NAME"}[24h]))

# Minutes since the script last wrote its file (catches a dead scheduled task)
(time() - max by (instance) (windows_textfile_mtime_seconds{site="SITE-NAME", file="hpe_drives.prom"})) / 60

# Worst state each drive reached in the last 7 days (shows a fault that has since cleared)
max by (server, bay) (max_over_time(hpe_drive_health{site="SITE-NAME"}[7d]))

# Drives that were unhealthy at any point in the last 7 days
max by (server, bay) (max_over_time(hpe_drive_health{site="SITE-NAME"}[7d])) > 0

# A drive has gone missing: fewer drives reported now than 24 hours ago
count by (server) (hpe_drive_health{site="SITE-NAME"})
  < count by (server) (hpe_drive_health{site="SITE-NAME"} offset 1d)

# A drive was swapped: a bay that has reported more than one serial number in 7 days
count by (server, bay) (count_over_time(hpe_drive_health{site="SITE-NAME"}[7d])) > 1