#Requires -Version 7.0
<#
.SYNOPSIS
    PulseOps SQLServer module.
    Provides monitoring check functions for SQL Server targets.
    Connects to the local SQL Server instance using Windows Authentication.
#>

Set-StrictMode -Version Latest

Import-Module (Join-Path $PSScriptRoot '..\Shared\Shared.psm1') -Force

# =============================================
# Get-SqlServerService
# Checks whether the SQL Server service is
# running on the target.
# Uses Get-Service — no WMI/CIM required.
# =============================================

function Get-SqlServerService {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    # Derive the expected service name from the instance name
    # Default instance (.) = MSSQLSERVER
    # Named instance (.\INSTANCENAME) = MSSQL$INSTANCENAME
    $instancePart = $InstanceName -replace '^\.\\', '' -replace '^\.$', ''
    $serviceName  = if ($instancePart -eq '' -or $instancePart -eq '.') {
        'MSSQLSERVER'
    } else {
        "MSSQL`$$($instancePart.ToUpper())"
    }

    $items   = [System.Collections.Generic.List[hashtable]]::new()
    $service = Get-Service -Name $serviceName -ErrorAction SilentlyContinue

    if ($null -eq $service) {
        $items.Add(@{
            label        = $serviceName
            numericValue = $null
            detail       = "Service not found on this target"
        })
        return $items
    }

    $items.Add(@{
        label        = $service.Name
        numericValue = $null
        detail       = "Service status: $($service.Status)"
    })

    return $items
}

# =============================================
# Get-SqlAgentService
# Checks whether the SQL Server Agent service
# is running on the target.
# Uses Get-Service — no WMI/CIM required.
# =============================================

function Get-SqlAgentService {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    # Default instance (.) = SQLSERVERAGENT
    # Named instance (.\INSTANCENAME) = SQLAgent$INSTANCENAME
    $instancePart = $InstanceName -replace '^\.\\', '' -replace '^\.$', ''
    $serviceName  = if ($instancePart -eq '' -or $instancePart -eq '.') {
        'SQLSERVERAGENT'
    } else {
        "SQLAgent`$$($instancePart.ToUpper())"
    }

    $service = Get-Service -Name $serviceName -ErrorAction SilentlyContinue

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
# Get-DatabaseState
# Reports the state of every user database on
# the instance. System databases are excluded
# (master, model, msdb, tempdb).
# One item per database. detail = the state
# string from sys.databases (ONLINE, OFFLINE,
# RESTORING, RECOVERING, SUSPECT, EMERGENCY).
# =============================================

function Get-DatabaseState {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = "
        SELECT [name], [state_desc]
        FROM   sys.databases
        WHERE  [name] NOT IN ('master', 'model', 'msdb', 'tempdb')
        ORDER BY [name];
    "

    $items = [System.Collections.Generic.List[hashtable]]::new()

    try {
        $results = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName

        foreach ($row in $results.Rows) {
            $items.Add(@{
                label        = $row.name
                numericValue = $null
                detail       = $row.state_desc
            })
        }

        if ($items.Count -eq 0) {
            $items.Add(@{
                label        = 'DatabaseState'
                numericValue = $null
                detail       = 'No user databases found on this instance'
            })
        }
    }
    catch {
        $items.Add(@{
            label        = 'DatabaseState'
            numericValue = $null
            detail       = "Query failed: $_"
        })
    }

    return $items
}

# =============================================
# Get-DatabaseFileSize
# Reports each database file's used space as a
# percentage of its maximum configured size.
# Targets files with a configured max size
# (autogrowth-limited files).
# =============================================

function Get-DatabaseFileSize {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = "
        SELECT
            DB_NAME(df.database_id)     AS DatabaseName,
            df.name                     AS LogicalName,
            df.physical_name            AS PhysicalName,
            df.size                 * 8 AS AllocatedKB,
            df.max_size                 AS MaxSizePages,
            df.type_desc                AS FileType
        FROM sys.master_files df
        ORDER BY DB_NAME(df.database_id), df.name;
    "

    $items = [System.Collections.Generic.List[hashtable]]::new()

    try {
        $results = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName

        if ($null -eq $results) {
            throw 'Query returned no result set.'
        }

        foreach ($row in $results.Rows) {
            $allocatedKB = if ($row.AllocatedKB -is [System.DBNull]) { $null } else { $row.AllocatedKB }
            $maxSizeKB   = if ($row.MaxSizePages -is [System.DBNull] -or $row.MaxSizePages -le 0) { $null } else { $row.MaxSizePages * 8 }
            $allocPct    = if ($null -ne $maxSizeKB -and $maxSizeKB -gt 0 -and $null -ne $allocatedKB) { [Math]::Round(($allocatedKB / $maxSizeKB) * 100, 2) } else { -1 }

            $items.Add(@{
                label        = "$($row.DatabaseName) - $($row.LogicalName)"
                numericValue = $allocPct
                detail       = $null
                fileType     = if ($row.FileType -is [System.DBNull]) { $null } else { $row.FileType }
            })
        }

        if ($items.Count -eq 0) {
            $items.Add(@{
                label        = 'DatabaseFileSize'
                numericValue = $null
                detail       = 'No database files with a configured size limit found'
            })
        }
    }
    catch {
        $items.Add(@{
            label        = 'DatabaseFileSize'
            numericValue = $null
            detail       = "Query failed: $_"
        })
    }

    return $items
}

# =============================================
# Get-LastFullBackupAge
# Reports hours since the last successful full
# backup for each database on the instance.
# Includes all databases except tempdb,
# regardless of recovery model.
# Returns -1 for databases that have never
# been backed up (sentinel = always Critical).
# =============================================

function Get-LastFullBackupAge {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = "
        SELECT
            d.[name]                                          AS DatabaseName,
            MAX(bs.backup_finish_date)                        AS LastFullBackup
        FROM sys.databases d
        LEFT JOIN msdb.dbo.backupset bs
            ON  bs.database_name     = d.[name]
            AND bs.[type]            = 'D'
            AND bs.is_copy_only      = 0
        WHERE d.[name] <> 'tempdb'
        GROUP BY d.[name]
        ORDER BY d.[name];
    "

    $items = [System.Collections.Generic.List[hashtable]]::new()

    try {
        $results = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName

        foreach ($row in $results.Rows) {
            $lastBackup = if ($row.LastFullBackup -is [System.DBNull]) { $null } else { $row.LastFullBackup }

            if ($null -eq $lastBackup) {
                $hoursSince = -1
                $detail     = 'No full backup found'
            }
            else {
                $hoursSince = [Math]::Round((([datetime]::UtcNow) - $lastBackup.ToUniversalTime()).TotalHours, 2)
                $detail     = "Last full backup: $lastBackup (UTC)"
            }

            $items.Add(@{
                label        = $row.DatabaseName
                numericValue = $hoursSince
                detail       = $detail
            })
        }

        if ($items.Count -eq 0) {
            $items.Add(@{
                label        = 'LastFullBackupAge'
                numericValue = $null
                detail       = 'No databases found on this instance'
            })
        }
    }
    catch {
        $items.Add(@{
            label        = 'LastFullBackupAge'
            numericValue = $null
            detail       = "Query failed: $_"
        })
    }

    return $items
}

# =============================================
# Get-LastDiffBackupAge
# Reports hours since the last successful
# differential backup for each database.
# Includes all databases except tempdb,
# regardless of recovery model.
# Returns -1 for databases with no
# differential backup on record.
# =============================================

function Get-LastDiffBackupAge {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = "
        SELECT
            d.[name]                   AS DatabaseName,
            MAX(bs.backup_finish_date) AS LastDiffBackup
        FROM sys.databases d
        LEFT JOIN msdb.dbo.backupset bs
            ON  bs.database_name = d.[name]
            AND bs.[type]        = 'I'
            AND bs.is_copy_only  = 0
        WHERE d.[name] <> 'tempdb'
        GROUP BY d.[name]
        ORDER BY d.[name];
    "

    $items = [System.Collections.Generic.List[hashtable]]::new()

    try {
        $results = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName

        foreach ($row in $results.Rows) {
            $lastBackup = if ($row.LastDiffBackup -is [System.DBNull]) { $null } else { $row.LastDiffBackup }

            if ($null -eq $lastBackup) {
                $hoursSince = -1
                $detail     = 'No differential backup found'
            }
            else {
                $hoursSince = [Math]::Round((([datetime]::UtcNow) - $lastBackup.ToUniversalTime()).TotalHours, 2)
                $detail     = "Last differential backup: $lastBackup (UTC)"
            }

            $items.Add(@{
                label        = $row.DatabaseName
                numericValue = $hoursSince
                detail       = $detail
            })
        }

        if ($items.Count -eq 0) {
            $items.Add(@{
                label        = 'LastDiffBackupAge'
                numericValue = $null
                detail       = 'No databases found on this instance'
            })
        }
    }
    catch {
        $items.Add(@{
            label        = 'LastDiffBackupAge'
            numericValue = $null
            detail       = "Query failed: $_"
        })
    }

    return $items
}

# =============================================
# Get-LastLogBackupAge
# Reports hours since the last successful log
# backup for each database on the instance.
# Skips tempdb and databases in SIMPLE
# recovery model — log backups are not taken
# for those.
# Returns -1 for FULL/BULK_LOGGED databases
# with no log backup on record.
# =============================================

function Get-LastLogBackupAge {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = "
        SELECT
            d.[name]                   AS DatabaseName,
            MAX(bs.backup_finish_date) AS LastLogBackup
        FROM sys.databases d
        LEFT JOIN msdb.dbo.backupset bs
            ON  bs.database_name = d.[name]
            AND bs.[type]        = 'L'
            AND bs.is_copy_only  = 0
        WHERE d.[name] <> 'tempdb'
          AND d.recovery_model_desc <> 'SIMPLE'
        GROUP BY d.[name]
        ORDER BY d.[name];
    "

    $items = [System.Collections.Generic.List[hashtable]]::new()

    try {
        $results = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName

        foreach ($row in $results.Rows) {
            $lastBackup = if ($row.LastLogBackup -is [System.DBNull]) { $null } else { $row.LastLogBackup }

            if ($null -eq $lastBackup) {
                $hoursSince = -1
                $detail     = 'No log backup found'
            }
            else {
                $hoursSince = [Math]::Round((([datetime]::UtcNow) - $lastBackup.ToUniversalTime()).TotalHours, 2)
                $detail     = "Last log backup: $lastBackup (UTC)"
            }

            $items.Add(@{
                label        = $row.DatabaseName
                numericValue = $hoursSince
                detail       = $detail
            })
        }

        if ($items.Count -eq 0) {
            $items.Add(@{
                label        = 'LastLogBackupAge'
                numericValue = $null
                detail       = 'No databases requiring log backups found on this instance'
            })
        }
    }
    catch {
        $items.Add(@{
            label        = 'LastLogBackupAge'
            numericValue = $null
            detail       = "Query failed: $_"
        })
    }

    return $items
}

# =============================================
# Get-SqlAgentJobFailures
# Reports the count of SQL Agent jobs that
# failed in the last 60 minutes.
# Returns a single item with the count and
# a comma-separated list of failed job names
# in detail. Returns 0 when no failures found.
# =============================================

function Get-SqlAgentJobFailures {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = "
        SELECT j.[name] AS JobName
        FROM   msdb.dbo.sysjobhistory h
        INNER JOIN msdb.dbo.sysjobs j ON j.job_id = h.job_id
        WHERE  h.step_id          = 0
          AND  h.run_status       = 0
          AND  msdb.dbo.agent_datetime(h.run_date, h.run_time) >= DATEADD(MINUTE, -60, GETUTCDATE())
        ORDER BY h.run_date DESC, h.run_time DESC;
    "

    try {
        $results  = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName
        $count    = $results.Rows.Count
        $detail   = if ($count -eq 0) {
            'No failures in the last 60 minutes'
        }
        else {
            ($results.Rows | ForEach-Object { $_.JobName }) -join ', '
        }

        return @(
            @{
                label        = 'SqlAgentJobFailures'
                numericValue = $count
                detail       = $detail
            }
        )
    }
    catch {
        return @(
            @{
                label        = 'SqlAgentJobFailures'
                numericValue = $null
                detail       = "Query failed: $_"
            }
        )
    }
}

# =============================================
# Get-LongRunningQueries
# Reports the count of active queries that
# have been running for more than 5 minutes.
# System sessions (session_id <= 50) and idle
# sessions are excluded.
# Returns a single item — this is a server-
# wide check, not per-database.
# =============================================

function Get-LongRunningQueries {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $thresholdSeconds = 300  # 5 minutes

    $query = "
        SELECT
            r.session_id,
            r.start_time,
            DATEDIFF(SECOND, r.start_time, GETUTCDATE()) AS DurationSeconds,
            DB_NAME(r.database_id)                        AS DatabaseName,
            SUBSTRING(t.[text], 1, 100)                   AS QuerySnippet
        FROM sys.dm_exec_requests r
        CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) t
        WHERE r.session_id > 50
          AND r.status IN ('running', 'suspended', 'runnable')
          AND DATEDIFF(SECOND, r.start_time, GETUTCDATE()) > $thresholdSeconds
        ORDER BY DurationSeconds DESC;
    "

    try {
        $results = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName
        $count   = $results.Rows.Count

        $detail = if ($count -eq 0) {
            'No long-running queries detected'
        }
        else {
            $summaries = $results.Rows | ForEach-Object {
                $mins = [Math]::Floor($_.DurationSeconds / 60)
                $secs = $_.DurationSeconds % 60
                "SPID $($_.session_id) [$($_.DatabaseName)] ${mins}m ${secs}s"
            }
            $summaries -join ' | '
        }

        return @(
            @{
                label        = 'LongRunningQueries'
                numericValue = $count
                detail       = $detail
            }
        )
    }
    catch {
        return @(
            @{
                label        = 'LongRunningQueries'
                numericValue = $null
                detail       = "Query failed: $_"
            }
        )
    }
}

# =============================================
# Get-BlockingChains
# Reports the count of sessions currently
# being blocked. Identifies head blockers —
# sessions causing the most downstream waits.
# Returns a single item — server-wide check.
# =============================================

function Get-BlockingChains {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = "
        SELECT
            blocking_session_id                          AS HeadBlockerSPID,
            COUNT(*)                                     AS BlockedCount,
            DB_NAME(MIN(database_id))                    AS DatabaseName,
            MAX(DATEDIFF(SECOND, start_time, GETUTCDATE())) AS MaxWaitSeconds
        FROM sys.dm_exec_requests
        WHERE blocking_session_id <> 0
        GROUP BY blocking_session_id
        ORDER BY BlockedCount DESC;
    "

    try {
        $results      = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName
        $blockedTotal = 0
        foreach ($row in $results.Rows) { $blockedTotal += [int]$row.BlockedCount }

        $detail = if ($blockedTotal -eq 0) {
            'No blocking detected'
        }
        else {
            $summaries = $results.Rows | ForEach-Object {
                $mins = [Math]::Floor($_.MaxWaitSeconds / 60)
                $secs = $_.MaxWaitSeconds % 60
                "SPID $($_.HeadBlockerSPID) blocking $($_.BlockedCount) session(s) [$($_.DatabaseName)] max wait ${mins}m ${secs}s"
            }
            $summaries -join ' | '
        }

        return @(
            @{
                label        = 'BlockingChains'
                numericValue = $blockedTotal
                detail       = $detail
            }
        )
    }
    catch {
        return @(
            @{
                label        = 'BlockingChains'
                numericValue = $null
                detail       = "Query failed: $_"
            }
        )
    }
}

function Get-TempDbUsage {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = @"
SELECT
    SUM(unallocated_extent_page_count) * 8                                  AS FreeKB,
    SUM(internal_object_reserved_page_count
      + user_object_reserved_page_count
      + version_store_reserved_page_count) * 8                              AS UsedKB,
    SUM(unallocated_extent_page_count
      + internal_object_reserved_page_count
      + user_object_reserved_page_count
      + version_store_reserved_page_count) * 8                              AS TotalKB
FROM tempdb.sys.dm_db_file_space_usage;
"@

    $result = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName

    if ($result.Rows.Count -eq 0) {
        return @()
    }

    $row     = $result.Rows[0]
    $usedKB  = [long]$row['UsedKB']
    $totalKB = [long]$row['TotalKB']

    if ($totalKB -le 0) {
        return @()
    }

    $usedPct  = [Math]::Round(($usedKB / $totalKB) * 100, 2)
    $usedMB   = [Math]::Round($usedKB  / 1024, 1)
    $totalMB  = [Math]::Round($totalKB / 1024, 1)

    return @(
        @{
            label        = 'TempDbUsage'
            numericValue = $usedPct
            detail       = "Used: ${usedMB}MB of ${totalMB}MB total"
        }
    )
}

# =============================================
# Get-SqlCriticalErrors
# Reports the count of SQL Server error log
# entries with severity >= 17 written in the
# last 60 minutes. Groups distinct error
# messages with their occurrence counts.
# Returns a single item — server-wide check.
# =============================================

function Get-SqlCriticalErrors {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = @"
CREATE TABLE #ErrorLog (
    LogDate     DATETIME,
    ProcessInfo NVARCHAR(100),
    [Text]      NVARCHAR(MAX)
);

INSERT INTO #ErrorLog (LogDate, ProcessInfo, [Text])
EXEC sp_readerrorlog 0, 1, 'Error:', NULL;

SELECT
    [Text],
    COUNT(*) AS ErrorCount
FROM #ErrorLog
WHERE LogDate >= DATEADD(MINUTE, -60, GETDATE())
  AND [Text] LIKE 'Error:%'
  AND (
      [Text] LIKE '%Severity: 1[789],%'
      OR [Text] LIKE '%Severity: 2[0-5],%'
  )
GROUP BY [Text]
ORDER BY COUNT(*) DESC;

DROP TABLE #ErrorLog;
"@

    try {
        $results    = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName
        $totalCount = 0
        foreach ($row in $results.Rows) { $totalCount += [int]$row.ErrorCount }

        $detail = if ($totalCount -eq 0) {
            'No critical errors in the last 60 minutes'
        }
        else {
            $parts = $results.Rows | ForEach-Object {
                "$($_.Text) (x$($_.ErrorCount))"
            }
            $parts -join ' | '
        }

        return @(
            @{
                label        = 'SqlCriticalErrors'
                numericValue = $totalCount
                detail       = $detail
            }
        )
    }
    catch {
        return @(
            @{
                label        = 'SqlCriticalErrors'
                numericValue = $null
                detail       = "Check failed: $_"
            }
        )
    }
}

# =============================================
# Get-PageLifeExpectancy
# Reports the current Page Life Expectancy
# (PLE) in seconds from the SQL Server Buffer
# Manager performance counter.
# LowerIsBad — low PLE indicates memory
# pressure. Returns a single item.
# =============================================

function Get-PageLifeExpectancy {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = "
        SELECT TOP 1 cntr_value AS PageLifeExpectancy
        FROM   sys.dm_os_performance_counters
        WHERE  object_name  LIKE '%Buffer Manager%'
          AND  counter_name = 'Page life expectancy';
    "

    try {
        $results = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName

        if ($results.Rows.Count -eq 0) {
            return @(
                @{
                    label        = 'PageLifeExpectancy'
                    numericValue = $null
                    detail       = 'Page life expectancy counter not found on this instance'
                }
            )
        }

        $ple = [long]$results.Rows[0]['PageLifeExpectancy']

        return @(
            @{
                label        = 'PageLifeExpectancy'
                numericValue = $ple
                detail       = "PLE: ${ple}s"
            }
        )
    }
    catch {
        return @(
            @{
                label        = 'PageLifeExpectancy'
                numericValue = $null
                detail       = "Check failed: $_"
            }
        )
    }
}

# =============================================
# Get-LastCheckDbAge
# Reports the number of days since the last
# successful DBCC CHECKDB for each database
# on the instance. Excludes tempdb.
# Returns -1 for databases where CHECKDB has
# never been run (sentinel = always Critical).
# =============================================

function Get-LastCheckDbAge {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = "
        SELECT
            d.name                                                              AS DatabaseName,
            CAST(DATABASEPROPERTYEX(d.name, 'LastGoodCheckDbTime') AS DATETIME) AS LastCheckDb
        FROM sys.databases d
        WHERE d.name NOT IN ('master', 'model', 'msdb', 'tempdb')
        ORDER BY d.name;
    "

    $items = [System.Collections.Generic.List[hashtable]]::new()

    try {
        $results = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName

        foreach ($row in $results.Rows) {
            $lastCheck = if ($row.LastCheckDb -is [System.DBNull]) { $null } else { $row.LastCheckDb }

            if ($null -eq $lastCheck) {
                $daysSince = -1
                $detail    = 'CHECKDB has never been run on this database'
            }
            else {
                $daysSince = [Math]::Round((([datetime]::UtcNow) - $lastCheck.ToUniversalTime()).TotalDays, 2)
                $detail    = "Last CHECKDB: $lastCheck (UTC)"
            }

            $items.Add(@{
                label        = $row.DatabaseName
                numericValue = $daysSince
                detail       = $detail
            })
        }

        if ($items.Count -eq 0) {
            $items.Add(@{
                label        = 'LastCheckDbAge'
                numericValue = $null
                detail       = 'No databases found on this instance'
            })
        }
    }
    catch {
        $items.Add(@{
            label        = 'LastCheckDbAge'
            numericValue = $null
            detail       = "Check failed: $_"
        })
    }

    return $items
}

# =============================================
# Get-LogFileSpaceUsage
# Reports the percentage of each user database
# log file currently in use. High usage
# indicates log truncation is not occurring
# (open transactions, missing log backups,
# replication latency etc.).
# Excludes system databases. Uses
# DBCC SQLPERF(LOGSPACE).
# =============================================

function Get-LogFileSpaceUsage {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    $query = @"
CREATE TABLE #LogSpace (
    DatabaseName    NVARCHAR(128),
    LogSizeMB       FLOAT,
    LogSpaceUsedPct FLOAT,
    Status          INT
);

INSERT INTO #LogSpace
EXEC('DBCC SQLPERF(LOGSPACE)');

SELECT DatabaseName, LogSizeMB, LogSpaceUsedPct
FROM   #LogSpace
WHERE  DatabaseName NOT IN ('master', 'model', 'msdb', 'tempdb', 'model_msdb', 'model_replicatedmaster')
ORDER BY DatabaseName;

DROP TABLE #LogSpace;
"@

    $items = [System.Collections.Generic.List[hashtable]]::new()

    try {
        $results = Invoke-LocalSqlQuery -Query $query -InstanceName $InstanceName

        foreach ($row in $results.Rows) {
            $usedPct = [Math]::Round([double]$row.LogSpaceUsedPct, 2)
            $sizeMB  = [Math]::Round([double]$row.LogSizeMB, 1)

            $items.Add(@{
                label        = $row.DatabaseName
                numericValue = $usedPct
                detail       = "Log used: ${usedPct}% of ${sizeMB}MB"
            })
        }

        if ($items.Count -eq 0) {
            $items.Add(@{
                label        = 'LogFileSpaceUsage'
                numericValue = $null
                detail       = 'No user databases found on this instance'
            })
        }
    }
    catch {
        $items.Add(@{
            label        = 'LogFileSpaceUsage'
            numericValue = $null
            detail       = "Check failed: $_"
        })
    }

    return $items
}

Export-ModuleMember -Function 'Get-SqlServerService', 'Get-SqlAgentService', 'Get-DatabaseState', 'Get-DatabaseFileSize', 'Get-LastFullBackupAge', 'Get-LastDiffBackupAge', 'Get-LastLogBackupAge', 'Get-SqlAgentJobFailures', 'Get-LongRunningQueries', 'Get-BlockingChains', 'Get-TempDbUsage', 'Get-SqlCriticalErrors', 'Get-PageLifeExpectancy', 'Get-LastCheckDbAge', 'Get-LogFileSpaceUsage'