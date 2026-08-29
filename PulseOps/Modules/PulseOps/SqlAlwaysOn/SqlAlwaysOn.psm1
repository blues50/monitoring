#Requires -Version 7.0
<#
.SYNOPSIS
    PulseOps SqlAlwaysOn module.
    Provides monitoring check functions for SQL Server AlwaysOn Availability Group targets.
    Connects to the local SQL Server instance using Windows Authentication.
#>

Set-StrictMode -Version Latest

Import-Module (Join-Path $PSScriptRoot '..\Shared\Shared.psm1') -Force

# =============================================
# Get-AgReplicaSyncState
# Reports the synchronisation health of each
# AG replica on the instance.
# State-based: HEALTHY / PARTIALLY_HEALTHY /
# NOT_HEALTHY. One item per replica.
# =============================================

function Get-AgReplicaSyncState {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = @"
SELECT
    ag.name                             AS AgName,
    ar.replica_server_name              AS ReplicaName,
    rs.synchronization_health_desc      AS SyncHealth
FROM sys.availability_groups                         ag
JOIN sys.availability_replicas                       ar ON ar.group_id  = ag.group_id
JOIN sys.dm_hadr_availability_replica_states         rs ON rs.replica_id = ar.replica_id;
"@

    try {
        $results = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName

        if ($results.Rows.Count -eq 0) {
            return @(
                @{
                    label        = 'AgReplicaSyncState'
                    numericValue = $null
                    detail       = 'Not an AG replica'
                }
            )
        }

        $items = foreach ($row in $results.Rows) {
            @{
                label        = "$($row['AgName'])/$($row['ReplicaName'])"
                numericValue = $null
                detail       = $row['SyncHealth']
            }
        }

        return $items
    }
    catch {
        return @(
            @{
                label        = 'AgReplicaSyncState'
                numericValue = $null
                detail       = "Check failed: $_"
            }
        )
    }
}

# =============================================
# Get-AgReplicaConnectionState
# Reports the connection state of each AG
# replica on the instance.
# State-based: CONNECTED / DISCONNECTED.
# One item per replica.
# =============================================

function Get-AgReplicaConnectionState {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = @"
SELECT
    ag.name                             AS AgName,
    ar.replica_server_name              AS ReplicaName,
    rs.connected_state_desc             AS ConnectionState
FROM sys.availability_groups                         ag
JOIN sys.availability_replicas                       ar ON ar.group_id  = ag.group_id
JOIN sys.dm_hadr_availability_replica_states         rs ON rs.replica_id = ar.replica_id;
"@

    try {
        $results = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName

        if ($results.Rows.Count -eq 0) {
            return @(
                @{
                    label        = 'AgReplicaConnectionState'
                    numericValue = $null
                    detail       = 'Not an AG replica'
                }
            )
        }

        $items = foreach ($row in $results.Rows) {
            @{
                label        = "$($row['AgName'])/$($row['ReplicaName'])"
                numericValue = $null
                detail       = $row['ConnectionState']
            }
        }

        return $items
    }
    catch {
        return @(
            @{
                label        = 'AgReplicaConnectionState'
                numericValue = $null
                detail       = "Check failed: $_"
            }
        )
    }
}

# =============================================
# Get-AgReplicaRole
# Reports the current role of each AG replica
# on the instance. Informational only —
# PRIMARY, SECONDARY, and RESOLVING all OK.
# One item per replica.
# =============================================

function Get-AgReplicaRole {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = @"
SELECT
    ag.name                 AS AgName,
    ar.replica_server_name  AS ReplicaName,
    rs.role_desc            AS ReplicaRole
FROM sys.availability_groups                         ag
JOIN sys.availability_replicas                       ar ON ar.group_id  = ag.group_id
JOIN sys.dm_hadr_availability_replica_states         rs ON rs.replica_id = ar.replica_id;
"@

    try {
        $results = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName

        if ($results.Rows.Count -eq 0) {
            return @(
                @{
                    label        = 'AgReplicaRole'
                    numericValue = $null
                    detail       = 'Not an AG replica'
                }
            )
        }

        $items = foreach ($row in $results.Rows) {
            @{
                label        = "$($row['AgName'])/$($row['ReplicaName'])"
                numericValue = $null
                detail       = $row['ReplicaRole']
            }
        }

        return $items
    }
    catch {
        return @(
            @{
                label        = 'AgReplicaRole'
                numericValue = $null
                detail       = "Check failed: $_"
            }
        )
    }
}

# =============================================
# Get-AgDatabaseJoinState
# Reports the join state of each database on
# each AG replica. State-based: JOINED /
# NOT_JOINED / SUSPENDED.
# One item per database per replica.
# =============================================

function Get-AgDatabaseJoinState {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = @"
SELECT
    ag.name                     AS AgName,
    ar.replica_server_name      AS ReplicaName,
    cs.database_name            AS DatabaseName,
    CASE
        WHEN drs.is_suspended      = 1 THEN 'SUSPENDED'
        WHEN cs.is_database_joined = 1 THEN 'JOINED'
        ELSE                                'NOT_JOINED'
    END                         AS JoinState
FROM sys.availability_groups                              ag
JOIN sys.availability_replicas                            ar  ON ar.group_id         = ag.group_id
JOIN sys.dm_hadr_database_replica_cluster_states          cs  ON cs.replica_id       = ar.replica_id
JOIN sys.dm_hadr_database_replica_states                  drs ON drs.replica_id      = ar.replica_id
                                                             AND drs.group_database_id = cs.group_database_id;
"@

    try {
        $results = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName

        if ($results.Rows.Count -eq 0) {
            return @(
                @{
                    label        = 'AgDatabaseJoinState'
                    numericValue = $null
                    detail       = 'Not an AG replica'
                }
            )
        }

        $items = foreach ($row in $results.Rows) {
            @{
                label        = "$($row['AgName'])/$($row['ReplicaName'])/$($row['DatabaseName'])"
                numericValue = $null
                detail       = $row['JoinState']
            }
        }

        return $items
    }
    catch {
        return @(
            @{
                label        = 'AgDatabaseJoinState'
                numericValue = $null
                detail       = "Check failed: $_"
            }
        )
    }
}

# =============================================
# Get-AgEstimatedDataLoss
# Reports estimated data loss in seconds for
# each AG database on the local replica.
# Uses secondary_lag_seconds from
# sys.dm_hadr_database_replica_states.
# Primary replicas report 0 (always OK).
# HigherIsBad. Warning=30, Critical=60.
# =============================================

function Get-AgEstimatedDataLoss {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = @"
SELECT
    ag.name                                         AS AgName,
    adc.database_name                               AS DatabaseName,
    ISNULL(drs.secondary_lag_seconds, 0)            AS DataLossSeconds
FROM sys.availability_groups                         ag
JOIN sys.availability_databases_cluster              adc ON adc.group_id         = ag.group_id
JOIN sys.dm_hadr_database_replica_states             drs ON drs.group_database_id = adc.group_database_id
                                                       AND drs.is_local           = 1;
"@

    try {
        $results = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName

        if ($results.Rows.Count -eq 0) {
            return @(
                @{
                    label        = 'AgEstimatedDataLoss'
                    numericValue = $null
                    detail       = 'Not an AG replica'
                }
            )
        }

        $items = foreach ($row in $results.Rows) {
            $seconds = [int]$row['DataLossSeconds']
            @{
                label        = "$($row['AgName'])/$($row['DatabaseName'])"
                numericValue = $seconds
                detail       = "Estimated data loss: ${seconds}s"
            }
        }

        return $items
    }
    catch {
        return @(
            @{
                label        = 'AgEstimatedDataLoss'
                numericValue = $null
                detail       = "Check failed: $_"
            }
        )
    }
}

# =============================================
# Get-AgEstimatedRecoveryTime
# Reports the estimated redo queue drain time
# in seconds for each AG database on the local
# replica. Calculated as redo_queue_size /
# redo_rate (KB/KB per sec). Both NULL or
# redo_rate = 0 returns 0 (caught up / primary).
# HigherIsBad. Warning=60, Critical=300.
# =============================================

function Get-AgEstimatedRecoveryTime {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = @"
SELECT
    ag.name                                                     AS AgName,
    adc.database_name                                           AS DatabaseName,
    CASE
        WHEN ISNULL(drs.redo_rate, 0) = 0 THEN 0
        ELSE CAST(drs.redo_queue_size AS FLOAT) / drs.redo_rate
    END                                                         AS RecoverySeconds
FROM sys.availability_groups                          ag
JOIN sys.availability_databases_cluster               adc ON adc.group_id          = ag.group_id
JOIN sys.dm_hadr_database_replica_states              drs ON drs.group_database_id = adc.group_database_id
                                                         AND drs.is_local           = 1;
"@

    try {
        $results = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName

        if ($results.Rows.Count -eq 0) {
            return @(
                @{
                    label        = 'AgEstimatedRecoveryTime'
                    numericValue = $null
                    detail       = 'Not an AG replica'
                }
            )
        }

        $items = foreach ($row in $results.Rows) {
            $seconds = [Math]::Round([double]$row['RecoverySeconds'], 0)
            @{
                label        = "$($row['AgName'])/$($row['DatabaseName'])"
                numericValue = $seconds
                detail       = "Estimated redo drain: ${seconds}s"
            }
        }

        return $items
    }
    catch {
        return @(
            @{
                label        = 'AgEstimatedRecoveryTime'
                numericValue = $null
                detail       = "Check failed: $_"
            }
        )
    }
}

Export-ModuleMember -Function 'Get-AgReplicaSyncState', 'Get-AgReplicaConnectionState', 'Get-AgReplicaRole', 'Get-AgDatabaseJoinState', 'Get-AgEstimatedDataLoss', 'Get-AgEstimatedRecoveryTime'
