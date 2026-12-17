<#
.SYNOPSIS
    Computes and verifies SHA-256 checksums for firmware images and backups.
.DESCRIPTION
    Used in Phase 5 (Recovery and Safety) to verify integrity of downloaded
    stock/community images and original device backups before any modification.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)]
    [string]$TargetPath,
    [string]$ExpectedSha256 = ""
)

if (!(Test-Path $TargetPath)) {
    Write-Error "Path not found: $TargetPath"
    exit 1
}

$files = if ((Get-Item $TargetPath).PSIsContainer) {
    Get-ChildItem -Path $TargetPath -File -Recurse
} else {
    @(Get-Item $TargetPath)
}

foreach ($f in $files) {
    $hash = (Get-FileHash -Path $f.FullName -Algorithm SHA256).Hash
    Write-Output ("{0}  {1}  ({2} bytes)" -f $hash, $f.FullName, $f.Length)
    if ($ExpectedSha256 -ne "" -and $files.Count -eq 1) {
        if ($hash -ieq $ExpectedSha256.Trim()) {
            Write-Output "[PASS] SHA-256 matches expected checksum."
        } else {
            Write-Error "[FAIL] SHA-256 mismatch! Expected: $ExpectedSha256"
            exit 2
        }
    }
}
