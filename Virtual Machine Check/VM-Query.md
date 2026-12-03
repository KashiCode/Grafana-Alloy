


max by (vm) (hyperv_vm_running{site="SITE-NAME"})   - Query to get one VM. 

# Every VM and its current state (1 = running, 0 = not)
max by (vm) (hyperv_vm_running{site="christ-church"})

# Only the VMs that are off
max by (vm) (hyperv_vm_running{site="christ-church"}) == 0

# How many VMs are running
count(max by (vm) (hyperv_vm_running{site="christ-church"}) == 1)

# Percentage of the last 24 hours each VM was running
100 * max by (vm) (avg_over_time(hyperv_vm_running{site="christ-church"}[24h]))

# One specific VM
max(hyperv_vm_running{site="christ-church", vm="INT-SRV-01"})