# Output: C:\Program Files\GrafanaLabs\Alloy\textfile_inputs\hpe_drives.prom

# ---- Per-server settings ----
$ilo    = "ILO_IP_HERE"          # the iLO address of the server being checked
$server = "SERVERNAME_HERE"      # the server those drives belong to (becomes the server="" label)
$user   = 'ILO_READONLY_USER'    # read-only iLO account
$pass   = 'PASSWORD_HERE'
$dir    = "C:\Program Files\GrafanaLabs\Alloy\textfile_inputs"

# iLO uses a self-signed certificate, so skip validation for this script only
Add-Type @"
using System.Net; using System.Security.Cryptography.X509Certificates;
public class IloTrustAll : ICertificatePolicy {
  public bool CheckValidationResult(ServicePoint sp, X509Certificate c, WebRequest r, int p) { return true; }
}
"@
[Net.ServicePointManager]::CertificatePolicy = New-Object IloTrustAll
[Net.ServicePointManager]::SecurityProtocol  = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls

$auth = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("${user}:${pass}"))
$head = @{ Authorization = "Basic $auth" }
function Get-Ilo($path)     { Invoke-RestMethod -Uri "https://$ilo$path" -Headers $head -TimeoutSec 30 }
function Get-Code($health)  { switch ("$health") { 'OK' {0} 'Warning' {1} 'Critical' {2} default {3} } }
function Get-Label($text)   { ("$text" -replace '["\\]', '').Trim() }

$drives   = @()
$logicals = @()
$ok = 1
try {
  $controllers = (Get-Ilo "/redfish/v1/Systems/1/SmartStorage/ArrayControllers/").Members
  foreach ($c in $controllers) {
    $base = $c.'@odata.id'.TrimEnd('/')
    $id   = ($base -split '/')[-1]

    # Physical drives: one line per drive bay
    try {
      foreach ($d in (Get-Ilo "$base/DiskDrives/").Members) {
        $x = Get-Ilo $d.'@odata.id'
        $drives += 'hpe_drive_health{server="' + $server + '",bay="' + (Get-Label $x.Location) + '",model="' + (Get-Label $x.Model) + '",serial="' + (Get-Label $x.SerialNumber) + '"} ' + (Get-Code $x.Status.Health)
      }
    } catch { Write-Output "Controller ${id}: no physical drive list ($($_.Exception.Message))" }

    # Logical drives: one line per RAID array
    try {
      foreach ($l in (Get-Ilo "$base/LogicalDrives/").Members) {
        $x = Get-Ilo $l.'@odata.id'
        $logicals += 'hpe_logical_drive_health{server="' + $server + '",controller="' + $id + '",drive="' + (Get-Label $x.LogicalDriveNumber) + '",raid="' + (Get-Label $x.Raid) + '"} ' + (Get-Code $x.Status.Health)
      }
    } catch { Write-Output "Controller ${id}: no logical drive list ($($_.Exception.Message))" }
  }
  if ($drives.Count -eq 0) { $ok = 0; Write-Output "iLO answered but listed no physical drives." }
} catch {
  $ok = 0
  Write-Output "iLO request failed: $($_.Exception.Message)"
}

# Always write the success flag, so Grafana can tell "iLO not answering" from "drives healthy"
$lines  = @($drives) + @($logicals)
$lines += 'hpe_ilo_scrape_success{server="' + $server + '"} ' + $ok

New-Item -ItemType Directory -Path $dir -Force | Out-Null
$tmp = Join-Path $dir "hpe_drives.tmp"
[IO.File]::WriteAllText($tmp, ($lines -join "`n") + "`n")
Move-Item $tmp (Join-Path $dir "hpe_drives.prom") -Force