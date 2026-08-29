#Requires -Version 7.0
<#
.SYNOPSIS
    PulseOps WSFC module.
    Provides monitoring check functions for Windows Server Failover Cluster nodes.
    Uses PowerShell built-in cmdlets — no SQL connection required.
#>

Set-StrictMode -Version Latest

# =============================================
# Get-ClusterService
# Confirms the Cluster Service (ClusSvc) is
# running on the local node.
# State-based: uses the ServiceStatus profile.
# If the service is not found the node is not
# a cluster member — returns a single
# informational item mapped to OK.
# =============================================

function Get-ClusterService {
    [CmdletBinding()]
    param ()

    $serviceName = 'ClusSvc'
    $service     = Get-Service -Name $serviceName -ErrorAction SilentlyContinue

    if ($null -eq $service) {
        return @(
            @{
                label        = $serviceName
                numericValue = $null
                detail       = 'Service not found on this target'
            }
        )
    }

    return @(
        @{
            label        = $service.Name
            numericValue = $null
            detail       = "Service status: $($service.Status)"
        }
    )
}

# =============================================
# Get-ClusterNodeState
# Reports the state of every node in the
# cluster visible from the local node.
# State-based: Up / Down / Paused / Joining.
# One item per node.
# If the Cluster Service is not running the
# node is not a cluster member — returns a
# single informational item mapped to OK.
# =============================================

function Get-ClusterNodeState {
    [CmdletBinding()]
    param ()

    try {
        $nodes = Get-ClusterNode -ErrorAction Stop
    }
    catch {
        return @(
            @{
                label        = 'ClusterNodeState'
                numericValue = $null
                detail       = 'Not a cluster node'
            }
        )
    }

    $items = foreach ($node in $nodes) {
        @{
            label        = $node.Name
            numericValue = $null
            detail       = $node.State.ToString()
        }
    }

    return $items
}

# =============================================
# Get-ClusterGroupState
# Reports the state of every cluster group
# (role) on the local node.
# State-based: Online / Offline / Failed /
# PartialOnline. One item per group.
# If not a cluster node returns a single
# informational item mapped to OK.
# =============================================

function Get-ClusterGroupState {
    [CmdletBinding()]
    param ()

    try {
        $groups = Get-ClusterGroup -ErrorAction Stop
    }
    catch {
        return @(
            @{
                label        = 'ClusterGroupState'
                numericValue = $null
                detail       = 'Not a cluster node'
            }
        )
    }

    $items = foreach ($group in $groups) {
        @{
            label        = $group.Name
            numericValue = $null
            detail       = $group.State.ToString()
        }
    }

    return $items
}

# =============================================
# Get-ClusterResourceState
# Reports the state of every cluster resource.
# State-based: Online / Offline / Failed /
# Pending. One item per resource.
# If not a cluster node returns a single
# informational item mapped to OK.
# =============================================

function Get-ClusterResourceState {
    [CmdletBinding()]
    param ()

    try {
        $resources = Get-ClusterResource -ErrorAction Stop
    }
    catch {
        return @(
            @{
                label        = 'ClusterResourceState'
                numericValue = $null
                detail       = 'Not a cluster node'
            }
        )
    }

    $items = foreach ($resource in $resources) {
        @{
            label        = $resource.Name
            numericValue = $null
            detail       = $resource.State.ToString()
        }
    }

    return $items
}

# =============================================
# Get-ClusterSharedVolumeState
# Reports the state of every Cluster Shared
# Volume (CSV).
# State-based: Online / Redirected / NoAccess.
# One item per CSV.
# If not a cluster node or no CSVs are present
# returns a single informational item mapped
# to OK.
# =============================================

function Get-ClusterSharedVolumeState {
    [CmdletBinding()]
    param ()

    try {
        $csvs = @(Get-ClusterSharedVolume -ErrorAction Stop)
    }
    catch {
        return @(
            @{
                label        = 'ClusterSharedVolumeState'
                numericValue = $null
                detail       = 'Not a cluster node'
            }
        )
    }

    if ($csvs.Count -eq 0) {
        return @(
            @{
                label        = 'ClusterSharedVolumeState'
                numericValue = $null
                detail       = 'No CSVs configured'
            }
        )
    }

    $items = foreach ($csv in $csvs) {
        @{
            label        = $csv.Name
            numericValue = $null
            detail       = $csv.State.ToString()
        }
    }

    return $items
}

# =============================================
# Get-ClusterNetworkState
# Reports the state of every cluster network.
# State-based: Up / Down / Partitioned.
# One item per network.
# If not a cluster node returns a single
# informational item mapped to OK.
# =============================================

function Get-ClusterNetworkState {
    [CmdletBinding()]
    param ()

    try {
        $networks = Get-ClusterNetwork -ErrorAction Stop
    }
    catch {
        return @(
            @{
                label        = 'ClusterNetworkState'
                numericValue = $null
                detail       = 'Not a cluster node'
            }
        )
    }

    $items = foreach ($network in $networks) {
        @{
            label        = $network.Name
            numericValue = $null
            detail       = $network.State.ToString()
        }
    }

    return $items
}

Export-ModuleMember -Function 'Get-ClusterService', 'Get-ClusterNodeState', 'Get-ClusterGroupState', 'Get-ClusterResourceState', 'Get-ClusterSharedVolumeState', 'Get-ClusterNetworkState'
