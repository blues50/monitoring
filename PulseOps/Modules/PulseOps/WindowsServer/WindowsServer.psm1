#Requires -Version 7.0
<#
.SYNOPSIS
    PulseOps WindowsServer module.
    Provides monitoring check functions for Windows Server targets.
#>

Set-StrictMode -Version Latest

# =============================================
# Get-DiskSpace
# Returns free space percentage for all fixed
# drives on the target system.
# Uses Get-PSDrive (OS agnostic, no WMI/CIM).
# =============================================

function Get-DiskSpace {
    [CmdletBinding()]
    param()

    $items = [System.Collections.Generic.List[hashtable]]::new()

    Get-PSDrive -PSProvider FileSystem | Where-Object { $null -ne $_.Used } | ForEach-Object {
        $totalBytes = $_.Used + $_.Free
        $freePercent = if ($totalBytes -gt 0) {
            [Math]::Round(($_.Free / $totalBytes) * 100, 2)
        }
        else {
            $null
        }

        $items.Add(@{
            label        = "$($_.Name):"
            numericValue = $freePercent
            detail       = $null
        })
    }

    if ($items.Count -eq 0) {
        $items.Add(@{
            label        = 'DiskSpace'
            numericValue = $null
            detail       = 'No fixed drives found on this target'
        })
    }

    return $items
}

# =============================================
# Get-PendingReboot
# Detects whether the target has a reboot
# pending. Checks three common sources:
#   - Component Based Servicing
#   - Windows Update
#   - Pending file rename operations
# =============================================

function Get-PendingReboot {
    [CmdletBinding()]
    param()

    $isPending = $false
    $detail    = $null

    # Component Based Servicing
    $cbsPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'
    if (Test-Path $cbsPath) {
        $isPending = $true
        $detail    = 'Component Based Servicing reboot pending'
    }

    # Windows Update
    if (-not $isPending) {
        $wuPath = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
        if (Test-Path $wuPath) {
            $isPending = $true
            $detail    = 'Windows Update reboot required'
        }
    }

    # Pending file rename operations
    if (-not $isPending) {
        $pfro = Get-ItemProperty `
            -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' `
            -Name 'PendingFileRenameOperations' `
            -ErrorAction SilentlyContinue

        if ($null -ne $pfro) {
            $isPending = $true
            $detail    = 'Pending file rename operations'
        }
    }

    return @(
        @{
            label        = 'PendingReboot'
            numericValue = $null
            detail       = if ($isPending) { $detail } else { 'No reboot pending' }
        }
    )
}

# =============================================
# Get-CertificateExpiry
# Reports certificates in the local machine
# store (Cert:\LocalMachine\My) that are
# expired or expiring within 30 days.
# One item per matching certificate.
# Certificates with no expiry date are skipped.
# Returns a single OK item if no certificates
# are within the expiry window.
# =============================================

function Get-CertificateExpiry {
    [CmdletBinding()]
    param()

    $items      = [System.Collections.Generic.List[hashtable]]::new()
    $now        = [datetime]::UtcNow
    $windowDays = 30

    try {
        $certs = Get-ChildItem -Path 'Cert:\LocalMachine\My' -ErrorAction Stop |
                 Where-Object { $null -ne $_.NotAfter }

        foreach ($cert in $certs) {
            $daysUntilExpiry = [Math]::Floor(($cert.NotAfter.ToUniversalTime() - $now).TotalDays)

            if ($daysUntilExpiry -le $windowDays) {
                $items.Add(@{
                    label        = $cert.Subject
                    numericValue = $daysUntilExpiry
                    detail       = $cert.NotAfter.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
                })
            }
        }

        if ($items.Count -eq 0) {
            $items.Add(@{
                label        = 'CertificateExpiry'
                numericValue = 999
                detail       = 'No certificates expiring within 30 days'
            })
        }
    }
    catch {
        $items.Add(@{
            label        = 'CertificateExpiry'
            numericValue = $null
            detail       = "Check failed: $_"
        })
    }

    return $items
}

# =============================================
# Get-CpuUsage
# Reports the average CPU load percentage
# across all processors on the target.
# Uses Win32_Processor via CIM — no WMI or
# performance counter permissions required.
# Returns a single item.
# =============================================

function Get-CpuUsage {
    [CmdletBinding()]
    param ()

    try {
        $avg     = (Get-CimInstance -ClassName Win32_Processor |
                        Measure-Object -Property LoadPercentage -Average).Average
        $usedPct = [Math]::Round($avg, 2)

        return @(
            @{
                label        = 'CpuUsage'
                numericValue = $usedPct
                detail       = "CPU usage: ${usedPct}%"
            }
        )
    }
    catch {
        return @(
            @{
                label        = 'CpuUsage'
                numericValue = $null
                detail       = "Check failed: $_"
            }
        )
    }
}

# =============================================
# Get-AvailableMemory
# Reports available physical memory in MB.
# Uses Win32_OperatingSystem via CIM — no WMI
# or performance counter permissions required.
# LowerIsBad — low available memory indicates
# memory pressure. Returns a single item.
# =============================================

function Get-AvailableMemory {
    [CmdletBinding()]
    param ()

    try {
        $os       = Get-CimInstance -ClassName Win32_OperatingSystem
        $freeMB   = [Math]::Round($os.FreePhysicalMemory   / 1024, 0)
        $totalMB  = [Math]::Round($os.TotalVisibleMemorySize / 1024, 0)
        $freePct  = [Math]::Round(($os.FreePhysicalMemory / $os.TotalVisibleMemorySize) * 100, 2)

        return @(
            @{
                label        = 'AvailableMemory'
                numericValue = $freePct
                detail       = "Available: ${freePct}% (${freeMB}MB free of ${totalMB}MB total)"
            }
        )
    }
    catch {
        return @(
            @{
                label        = 'AvailableMemory'
                numericValue = $null
                detail       = "Check failed: $_"
            }
        )
    }
}

Export-ModuleMember -Function 'Get-DiskSpace', 'Get-PendingReboot', 'Get-CertificateExpiry', 'Get-CpuUsage', 'Get-AvailableMemory'
