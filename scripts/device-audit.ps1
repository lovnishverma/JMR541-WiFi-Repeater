<#
.SYNOPSIS
    Master read-only hardware and firmware audit for JioFi JMR541 on Windows 11.
.DESCRIPTION
    Runs USB audit, Network audit, and non-invasive HTTP inspection of the JioFi web UI
    (if connected via USB RNDIS or Wi-Fi). Does NOT attempt authentication bypass,
    brute-force, flashing, or destructive operations.
#>

[CmdletBinding()]
param(
    [string]$JioFiHost = "192.168.225.1",
    [string]$OutputFile = ""
)

$ErrorActionPreference = "Continue"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $scriptDir
if ($OutputFile -eq "") {
    $OutputFile = Join-Path $repoRoot "research\live-device-audit.txt"
}

$outDir = Split-Path -Parent $OutputFile
if (!(Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }

$log = New-Object System.Collections.Generic.List[string]
function Log-Line {
    param([string]$Text = "")
    $log.Add($Text)
    Write-Output $Text
}

Log-Line "============================================================"
Log-Line "JioFi JMR541 Master Device Audit"
Log-Line "Timestamp: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')"
Log-Line "Target JioFi Host: $JioFiHost"
Log-Line "============================================================"
Log-Line ""

Log-Line ">>> Running USB Audit..."
$usbOut = & (Join-Path $scriptDir "usb-audit.ps1")
foreach ($l in $usbOut) { $log.Add($l) }
Log-Line ""

Log-Line ">>> Running Network Audit..."
$netOut = & (Join-Path $scriptDir "network-audit.ps1")
foreach ($l in $netOut) { $log.Add($l) }
Log-Line ""

Log-Line ">>> Checking JioFi Web Interface (Read-Only via raw HTTP)..."
$pyCheck = @'
import socket, re
hosts = ["192.168.225.1", "jiofi.local.html", "192.168.1.1"]
reachable = None
for h in hosts:
    try:
        s = socket.create_connection((h, 80), timeout=3)
        s.sendall(f"GET / HTTP/1.1\r\nHost: {h}\r\nConnection: close\r\n\r\n".encode())
        resp = s.recv(512).decode("utf-8", errors="replace")
        s.close()
        first = resp.splitlines()[0] if resp else "empty"
        print(f"  [OK] http://{h}/ -> {first}")
        reachable = h
        break
    except Exception as e:
        print(f"  [--] http://{h}/ unreachable ({e})")

if reachable:
    try:
        s = socket.create_connection((reachable, 80), timeout=4)
        s.sendall(f"GET /cgi-bin/en-jio/mStatus.html HTTP/1.1\r\nHost: {reachable}\r\nConnection: close\r\n\r\n".encode())
        chunks = []
        while True:
            d = s.recv(4096)
            if not d: break
            chunks.append(d)
        s.close()
        html = b"".join(chunks).decode("utf-8", errors="replace")
        for label, pat in [
            ("Product ID", r'id="lProductID">([^<]+)<'),
            ("Firmware Version", r'id="lSoftVersion">([^<]+)<'),
            ("Firmware Date", r'id="lCurrentSoftwareDateValue">([^<]+)<'),
            ("Hardware Version", r'id="lHardVersion">([^<]+)<'),
            ("Primary MAC", r'id="lPrimaryMacIdValue">([^<]+)<'),
            ("Battery Level", r'id="lDashBatteryQuantity">([^<]+)<'),
            ("WiFi Channel", r'var wifichannel\s*=\s*"([^"]+)"'),
        ]:
            m = re.search(pat, html)
            if m:
                print(f"  [INFO] {label}: {m.group(1)}")
    except Exception as e:
        print(f"  [WARN] Could not parse mStatus.html: {e}")
'@
$httpOut = $pyCheck | python - 2>&1
foreach ($l in $httpOut) { Log-Line $l }

$log | Out-File -FilePath $OutputFile -Encoding UTF8
Write-Output "`nFull audit saved to: $OutputFile"
