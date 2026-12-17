<#
.SYNOPSIS
    Safe, read-only USB enumeration audit for JioFi JMR541 on Windows 11.
.DESCRIPTION
    Enumerates USB devices, network adapters (RNDIS/USB Ethernet), serial/COM ports,
    and Android/Fastboot/Qualcomm interfaces without modifying drivers or device state.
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
Add-Line "JioFi JMR541 USB & Driver Audit (Windows 11)"
Add-Line "Timestamp: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')"
Add-Line "============================================================"
Add-Line ""

Add-Line "[1] PnP USB Devices (Qualcomm / Android / JioFi / Foxconn / RNDIS / Composite)"
$usbDevices = Get-PnpDevice -PresentOnly | Where-Object {
    $_.InstanceId -match "^USB\\" -or
    $_.FriendlyName -match "Qualcomm|Jio|JMR|Android|Fastboot|ADB|RNDIS|Diag|Modem|QDLoader|Serial" -or
    $_.Manufacturer -match "Qualcomm|Foxconn|Google|Microsoft"
}
if ($usbDevices) {
    foreach ($dev in $usbDevices) {
        Add-Line ("  - Name: {0} | Class: {1} | Status: {2} | ID: {3}" -f $dev.FriendlyName, $dev.Class, $dev.Status, $dev.InstanceId)
    }
} else {
    Add-Line "  No matching USB devices currently present."
}
Add-Line ""

Add-Line "[2] Active USB / Wireless Network Adapters"
$adapters = Get-NetAdapter | Sort-Object Name
foreach ($a in $adapters) {
    Add-Line ("  - {0} | Desc: {1} | Status: {2} | MAC: {3} | Speed: {4}" -f $a.Name, $a.InterfaceDescription, $a.Status, $a.MacAddress, $a.LinkSpeed)
}
Add-Line ""

Add-Line "[3] Serial / COM Ports"
$ports = Get-CimInstance Win32_SerialPort -ErrorAction SilentlyContinue
if ($ports) {
    foreach ($p in $ports) {
        Add-Line ("  - {0}: {1} ({2})" -f $p.DeviceID, $p.Name, $p.PNPDeviceID)
    }
} else {
    Add-Line "  No Win32_SerialPort devices detected."
}
Add-Line ""

Add-Line "[4] ADB & Fastboot Enumeration (Non-Destructive)"
$adbCmd = Get-Command adb -ErrorAction SilentlyContinue
if ($adbCmd) {
    Add-Line "  ADB Path: $($adbCmd.Source)"
    $adbOut = & adb devices -l 2>&1
    foreach ($line in $adbOut) { Add-Line "    $line" }
} else {
    Add-Line "  adb: NOT FOUND in PATH"
}

$fbCmd = Get-Command fastboot -ErrorAction SilentlyContinue
if ($fbCmd) {
    Add-Line "  Fastboot Path: $($fbCmd.Source)"
    $fbOut = & fastboot devices 2>&1
    if ($fbOut) {
        foreach ($line in $fbOut) { Add-Line "    $line" }
    } else {
        Add-Line "    (no fastboot devices attached)"
    }
} else {
    Add-Line "  fastboot: NOT FOUND in PATH"
}

if ($OutputPath -ne "") {
    $dir = Split-Path -Parent $OutputPath
    if ($dir -and !(Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $report | Out-File -FilePath $OutputPath -Encoding UTF8
    Write-Output "`nSaved USB audit report to: $OutputPath"
}
