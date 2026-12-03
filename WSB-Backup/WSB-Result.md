# Did the last attempt work (0 yes, 1 no)
max by (instance) (wsb_last_result{site="SITE-NAME"})

# Servers whose last backup failed
max by (instance) (wsb_last_result{site="SITE-NAME"}) == 1

# Servers whose last backup finished with errors or warnings
max by (instance) (wsb_last_warning{site="SITE-NAME"}) == 1

# Combined into one figure: 0 succeeded, 1 succeeded with warnings, 2 failed
max by (instance) (
  clamp_max(
    2 * wsb_last_result{site="SITE-NAME"}
      + on (instance) (wsb_last_warning{site="SITE-NAME"} or on (instance) 0 * wsb_last_result{site="SITE-NAME"}),
    2)
)

# Hours since the last good backup started
(time() - max by (instance) (wsb_last_success_timestamp_seconds{site="SITE-NAME"})) / 3600

# Hours since the previous job finished (good or bad)
(time() - max by (instance) (wsb_last_finish_timestamp_seconds{site="SITE-NAME"})) / 3600

# The last good start as a date (set the panel unit to "Datetime local")
max by (instance) (wsb_last_success_timestamp_seconds{site="SITE-NAME"}) * 1000

# Did the most recent job end after the last good one started (1 = yes, the usual state)
max by (instance) (wsb_last_finish_timestamp_seconds{site="SITE-NAME"})
  > bool max by (instance) (wsb_last_success_timestamp_seconds{site="SITE-NAME"})

  # Fixed threshold: no good backup in 30 hours (suits a backup that finishes within an hour or two)
(time() - max by (instance) (wsb_last_success_timestamp_seconds{site="SITE-NAME"})) / 3600 > 30

# Self-adjusting threshold: 24 hours, plus the last run's duration, plus 4 hours of slack
(time() - max by (instance) (wsb_last_success_timestamp_seconds{site="SITE-NAME"}))
  > (86400 + max by (instance) (wsb_last_duration_seconds{site="SITE-NAME"}) + 4 * 3600)

  # 1 while a backup is in progress
max by (instance) (wsb_running{site="SITE-NAME"})

# How long the previous job took, in hours
max by (instance) (wsb_last_duration_seconds{site="SITE-NAME"}) / 3600

# Longest run in the last 7 days, in hours
max by (instance) (max_over_time(wsb_last_duration_seconds{site="SITE-NAME"}[7d])) / 3600

# Percentage of the last 24 hours spent backing up
100 * max by (instance) (avg_over_time(wsb_running{site="SITE-NAME"}[24h]))

# Good backups in the last 7 days (7 is a full week of nightly runs)
max by (instance) (changes(wsb_last_success_timestamp_seconds{site="SITE-NAME"}[7d]))

# Jobs that finished in the last 7 days, good or bad
max by (instance) (changes(wsb_last_finish_timestamp_seconds{site="SITE-NAME"}[7d]))

# Did any attempt fail in the last 7 days (1 = yes)
max by (instance) (max_over_time(wsb_last_result{site="SITE-NAME"}[7d]))

# Running state over time (State timeline panel, query Type set to Range)
max by (instance) (wsb_running{site="SITE-NAME"})

# 1 if the script could read the backup status on its last run
max by (instance) (wsb_scrape_success{site="SITE-NAME"})

# 1 while the checks are paused for a backup that is starting
max by (instance) (checks_paused_for_backup{site="SITE-NAME"})

# Minutes since the script last wrote its file (catches a dead scheduled task)
(time() - max by (instance) (windows_textfile_mtime_seconds{site="SITE-NAME", file="wsb_backup.prom"})) / 60