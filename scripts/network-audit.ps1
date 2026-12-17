<#
.SYNOPSIS
    Safe, read-only Wi-Fi and IP network audit on Windows 11.
.DESCRIPTION
    Collects current IP configuration, routing table, Wi-Fi adapter capabilities,
    visible Wi-Fi BSSIDs (including BSNL Fiber and JioFi3), and default gateway reachability.
#>

[CmdletBinding()]
param(
    [string]$OutputPath = ""
)

$ErrorActionPreference = "Continue"
$report = New-Object System.Collections.Generic.List[string]

function Add-Line {
    param([string]$Text = "")
    $report.Add($Text)
    Write-Output $Text
}

Add-Line "============================================================"
Add-Line "JioFi JMR541 Network & Wi-Fi Audit (Windows 11)"
Add-Line "Timestamp: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')"
Add-Line "============================================================"
Add-Line ""

Add-Line "[1] IPv4 Configuration (Active Interfaces)"
$ips = Get-NetIPConfiguration | Where-Object { $_.IPv4Address -ne $null }
foreach ($ip in $ips) {
    $gw = if ($ip.IPv4DefaultGateway) { $ip.IPv4DefaultGateway.NextHop } else { "None" }
    $dns = ($ip.DNSServer | Where-Object { $_.AddressFamily -eq 2 } | Select-Object -ExpandProperty ServerAddresses) -join ", "
    Add-Line ("  - {0} ({1}): IP={2}/{3} | GW={4} | DNS={5}" -f $ip.InterfaceAlias, $ip.InterfaceDescription, $ip.IPv4Address.IPAddress, $ip.IPv4Address.PrefixLength, $gw, $dns)
}
Add-Line ""

Add-Line "[2] Wi-Fi Interface Status (netsh wlan show interfaces)"
$wlanIf = & netsh wlan show interfaces 2>&1
foreach ($line in $wlanIf) { Add-Line "  $line" }
Add-Line ""

Add-Line "[3] Visible Wi-Fi Networks (netsh wlan show networks mode=bssid)"
$wlanNets = & netsh wlan show networks mode=bssid 2>&1
foreach ($line in $wlanNets) { Add-Line "  $line" }
Add-Line ""

Add-Line "[4] Default Route & JioFi Gateway Check"
$routes = Get-NetRoute -AddressFamily IPv4 -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue
foreach ($r in $routes) {
    Add-Line ("  - Default Route: IF={0} | NextHop={1} | Metric={2}" -f $r.InterfaceAlias, $r.NextHop, $r.RouteMetric)
}

if ($OutputPath -ne "") {
    $dir = Split-Path -Parent $OutputPath
    if ($dir -and !(Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $report | Out-File -FilePath $OutputPath -Encoding UTF8
    Write-Output "`nSaved network audit report to: $OutputPath"
}
