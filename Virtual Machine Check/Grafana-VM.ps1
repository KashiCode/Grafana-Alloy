

@'
$file = 'C:\Program Files\GrafanaLabs\Alloy\textfile_inputs\hyperv_vms.prom'
$skip = @()   # VMs that are allowed to be off, e.g. @('ICT-PC')

$lines = @(
  '# HELP hyperv_vm_running 1 if the VM is running, 0 if not'
  '# TYPE hyperv_vm_running gauge'
)
$lines += Get-VM | Where-Object { $_.Name -notin $skip } | ForEach-Object {
  'hyperv_vm_running{vm="' + $_.Name + '"} ' + [int]($_.State -eq 'Running')
}

$lines | Set-Content -Encoding ascii "$file.tmp"
Move-Item "$file.tmp" $file -Force
'@ | Set-Content -Encoding ascii 'C:\Scripts\hyperv-vms.ps1'