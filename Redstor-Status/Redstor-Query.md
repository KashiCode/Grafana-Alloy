# Result of the last backup on every server
max by (instance) (redstor_last_backup_result{site="SITE-NAME"})

# Servers whose last backup was not clean
max by (instance) (redstor_last_backup_result{site="SITE-NAME"}) > 0

# Servers whose last backup failed outright
max by (instance) (redstor_last_backup_result{site="SITE-NAME"}) == 2

# One server only
max(redstor_last_backup_result{site="SITE-NAME", instance="SERVERNAME"})

# Redstor's own wording for the last result (use a Table panel; the text is in the status label)
max by (instance, status) (redstor_last_backup_info{site="SITE-NAME"})

# Hours since the last backup finished
(time() - max by (instance) (redstor_last_backup_timestamp_seconds{site="SITE-NAME"})) / 3600

# A night was missed: more than 26 hours since the last finished backup
(time() - max by (instance) (redstor_last_backup_timestamp_seconds{site="SITE-NAME"})) / 3600 > 26

# The finish time as a date (set the panel unit to "Datetime local")
max by (instance) (redstor_last_backup_timestamp_seconds{site="SITE-NAME"}) * 1000

# Number of backups that finished in the last 7 days (7 is a full week of nightly runs)
max by (instance) (changes(redstor_last_backup_timestamp_seconds{site="SITE-NAME"}[7d]))

# Errors and warnings in the last run
max by (instance) (redstor_last_backup_errors{site="SITE-NAME"})
max by (instance) (redstor_last_backup_warnings{site="SITE-NAME"})

# Servers where the scan after the backup did not succeed
max by (instance) (redstor_last_scan_ok{site="SITE-NAME"}) == 0

# Worst result on each server in the last 7 days (shows a bad night that has since been followed by a good one)
max by (instance) (max_over_time(redstor_last_backup_result{site="SITE-NAME"}[7d]))

# Result over time (State timeline panel, query Type set to Range)
max by (instance) (redstor_last_backup_result{site="SITE-NAME"})

# One result per Redstor service
max by (instance, name) (windows_service_state{site="SITE-NAME", name=~"Redstor.*|InstantDataService", state="running"})

# Only the ones that are stopped
max by (instance, name) (windows_service_state{site="SITE-NAME", name=~"Redstor.*|InstantDataService", state="running"}) == 0

# 1 if the script found a finished backup summary on its last run
max by (instance) (redstor_status_read_ok{site="SITE-NAME"})

# Minutes since the script last wrote its file (catches a dead scheduled task)
(time() - max by (instance) (windows_textfile_mtime_seconds{site="SITE-NAME", file="redstor.prom"})) / 60

# Combined Metric to collect the status on the last redstor run. 
max by (instance) (redstor_last_backup_result{site="SITE-NAME"})
  and on (instance)
((time() - max by (instance) (redstor_last_backup_timestamp_seconds{site="SITE-NAME"})) < 26 * 3600)