# PulseOps — Check Catalogue

Catalogue of monitoring checks grouped by technology. All checks follow the frequency tier model and are configured per target in SQL Server.

All check items include the baseline fields `label`, `numericValue`, and `detail`. Additional fields are listed per check where applicable.

---

## Windows Server

| Check | CheckName | Description | Frequency Tier | Payload Fields |
|---|---|---|---|---|
| Disk Space | `DiskSpace` | Reports free space percentage for all drives on the target. Threshold-based (warning/critical). | 15 min | `label` (drive letter), `numericValue` (free %), `detail` |
| Pending Reboot | `PendingReboot` | Detects whether the target has a reboot pending (e.g. post-patching). | 15 min | `label`, `numericValue` (null), `detail` (reason or "No reboot pending") |
| Certificate Expiry | `CertificateExpiry` | Reports certificates in the local machine store (`Cert:\LocalMachine\My`) that are expired or expiring within 30 days. One item per certificate. Certificates with no expiry are skipped. Threshold-based (LowerIsBad). | 15 min | `label` (certificate subject), `numericValue` (days until expiry — negative if expired), `detail` (expiry date as ISO string) |
| CPU Usage | `CpuUsage` | Reports the average CPU load percentage across all processors on the target. Threshold-based (HigherIsBad). | 5 min | `label` ('CpuUsage'), `numericValue` (average CPU load %), `detail` (e.g. 'CPU usage: 42%') |
| Available Memory | `AvailableMemory` | Reports available physical memory as a percentage of total. Low values indicate memory pressure. Threshold-based (LowerIsBad). | 5 min | `label` ('AvailableMemory'), `numericValue` (available memory %), `detail` (e.g. 'Available: 22% (3584MB free of 16384MB total)') |

---

## SQL Server

| Check | CheckName | Description | Frequency Tier | Payload Fields |
|---|---|---|---|---|
| SQL Server Service | `SqlServerService` | Confirms the SQL Server service is in a running state. | 5 min | `label` (service name), `numericValue` (null), `detail` (service status) |
| SQL Server Agent Service | `SqlAgentService` | Confirms the SQL Server Agent service is in a running state. | 5 min | `label` (service name), `numericValue` (null), `detail` (service status) |
| Database Accessibility | `DatabaseState` | Reports the state of every user database on the instance. System databases are excluded. State-based — ONLINE maps to OK, all other states map to Critical. | 5 min | `label` (database name), `numericValue` (null), `detail` (database state string) |
| Database File Size | `DatabaseFileSize` | Reports database file allocated size as a percentage of its configured maximum. Threshold-based (warning/critical). Files with unlimited growth return -1 for numericValue. | 15 min | `label` (database - logical name), `numericValue` (allocated % or -1 for unlimited), `detail`, `fileType` (ROWS or LOG) |
| Last Full Backup Age | `LastFullBackupAge` | Reports hours since the last successful full backup for each database. Includes all databases except tempdb, regardless of recovery model. Threshold-based (HigherIsBad). | 15 min | `label` (database name), `numericValue` (hours since last full backup, or -1 if never backed up), `detail` |
| Last Differential Backup Age | `LastDiffBackupAge` | Reports hours since the last successful differential backup for each database. Includes all databases except tempdb, regardless of recovery model. Threshold-based (HigherIsBad). | 15 min | `label` (database name), `numericValue` (hours since last differential backup, or -1 if none found), `detail` |
| Last Log Backup Age | `LastLogBackupAge` | Reports hours since the last successful log backup for each database. Excludes tempdb and databases in SIMPLE recovery model. Threshold-based (HigherIsBad). | 15 min | `label` (database name), `numericValue` (hours since last log backup, or -1 if none found), `detail` |
| Failed SQL Agent Jobs | `SqlAgentJobFailures` | Reports the count of SQL Agent jobs that failed in the last 60 minutes. Threshold-based (HigherIsBad). `detail` contains the names of failed jobs. | 5 min | `label` ('SqlAgentJobFailures'), `numericValue` (count of failed jobs), `detail` (comma-separated job names, or 'No failures') |
| Long-Running Queries | `LongRunningQueries` | Reports the count of active queries running longer than 5 minutes. Excludes system sessions. Threshold-based (HigherIsBad). `detail` includes the count and the duration of the longest running query. | 5 min | `label` ('LongRunningQueries'), `numericValue` (count of queries exceeding threshold), `detail` |
| Blocking Chains | `BlockingChains` | Reports the count of sessions that are currently being blocked. Threshold-based (HigherIsBad). `detail` identifies the head blocker SPID, the database, and the number of sessions it is blocking. | 5 min | `label` ('BlockingChains'), `numericValue` (count of blocked sessions), `detail` |
| TempDB Space Usage | `TempDbUsage` | Reports tempdb used space as a percentage of total allocated space across all data files. Threshold-based (HigherIsBad). | 15 min | `label` ('TempDbUsage'), `numericValue` (used %), `detail` |
| SQL Server Critical Errors | `SqlCriticalErrors` | Reports the count of SQL Server error log entries with severity ≥ 17 written in the last 60 minutes. Threshold-based (HigherIsBad). `detail` contains the most recent error message. | 5 min | `label` ('SqlCriticalErrors'), `numericValue` (count of critical errors), `detail` (most recent error message, or 'No critical errors') |
| Page Life Expectancy | `PageLifeExpectancy` | Reports the current Page Life Expectancy (PLE) in seconds from the SQL Server Buffer Manager performance counter. Low PLE indicates memory pressure. Threshold-based (LowerIsBad). | 5 min | `label` ('PageLifeExpectancy'), `numericValue` (PLE in seconds), `detail` (e.g. 'PLE: 1250s') |
| Last DBCC CHECKDB Age | `LastCheckDbAge` | Reports the number of days since the last successful DBCC CHECKDB for each database. Excludes tempdb. Returns -1 for databases where CHECKDB has never been run. Threshold-based (HigherIsBad). | 15 min | `label` (database name), `numericValue` (days since last CHECKDB, or -1 if never run), `detail` |
| Log File Space Usage | `LogFileSpaceUsage` | Reports the percentage of each user database log file currently in use. High usage indicates log truncation is not occurring. Excludes system databases. Threshold-based (HigherIsBad). | 15 min | `label` (database name), `numericValue` (log space used %), `detail` (e.g. 'Log used: 45.2% of 512.0MB') |

---

---

## SQL Server — AlwaysOn Availability Groups

| Check | CheckName | Description | Frequency Tier | Payload Fields |
|---|---|---|---|---|
| AG Replica Sync State | `AgReplicaSyncState` | Reports the synchronisation health of each AG replica on the instance. State-based. One item per replica. If the instance is not an AG member, returns a single informational item. | 5 min | `label` (AgName/ReplicaName), `numericValue` (null), `detail` (sync health: HEALTHY, PARTIALLY_HEALTHY, NOT_HEALTHY) |
| AG Replica Connection State | `AgReplicaConnectionState` | Reports the connection state of each AG replica on the instance. State-based. One item per replica. If the instance is not an AG member, returns a single informational item. | 5 min | `label` (AgName/ReplicaName), `numericValue` (null), `detail` (connection state: CONNECTED, DISCONNECTED) |
| AG Replica Role | `AgReplicaRole` | Reports the current role of each AG replica on the instance. Informational — PRIMARY, SECONDARY, and RESOLVING all map to OK. One item per replica. If the instance is not an AG member, returns a single informational item. | 5 min | `label` (AgName/ReplicaName), `numericValue` (null), `detail` (role: PRIMARY, SECONDARY, RESOLVING) |
| AG Database Join State | `AgDatabaseJoinState` | Reports the join state of each database on each AG replica. State-based. One item per database per replica. If the instance is not an AG member, returns a single informational item. | 5 min | `label` (AgName/ReplicaName/DatabaseName), `numericValue` (null), `detail` (join state: JOINED, NOT_JOINED, SUSPENDED) |
| AG Estimated Data Loss | `AgEstimatedDataLoss` | Reports the estimated data loss in seconds for each AG database on the local replica. On primary replicas the value is always 0. Threshold-based (HigherIsBad). One item per database. If the instance is not an AG member, returns a single informational item. | 5 min | `label` (AgName/DatabaseName), `numericValue` (estimated data loss seconds), `detail` |
| AG Estimated Recovery Time | `AgEstimatedRecoveryTime` | Reports the estimated redo queue drain time in seconds for each AG database on the local replica. Calculated as redo_queue_size / redo_rate. On primary replicas the value is always 0. Threshold-based (HigherIsBad). One item per database. If the instance is not an AG member, returns a single informational item. | 5 min | `label` (AgName/DatabaseName), `numericValue` (estimated recovery seconds), `detail` |

---

## Windows Failover Cluster

| Check | CheckName | Description | Frequency Tier | Payload Fields |
|---|---|---|---|---|
| Cluster Service | `ClusterService` | Confirms the Cluster Service (ClusSvc) is running on the local node. State-based. If the service is not found the node is not a cluster member — returns a single informational item. | 5 min | `label` (service name), `numericValue` (null), `detail` (service status) |
| Cluster Node State | `ClusterNodeState` | Reports the state of every node in the cluster. State-based. One item per node. | 5 min | `label` (node name), `numericValue` (null), `detail` (node state: Up, Down, Paused, Joining) |
| Cluster Group State | `ClusterGroupState` | Reports the state of every cluster group (role). State-based. One item per group. | 5 min | `label` (group name), `numericValue` (null), `detail` (group state: Online, Offline, Failed, PartialOnline) |
| Cluster Resource State | `ClusterResourceState` | Reports the state of every cluster resource. State-based. One item per resource. | 5 min | `label` (resource name), `numericValue` (null), `detail` (resource state: Online, Offline, Failed, Pending) |
| Cluster Shared Volume State | `ClusterSharedVolumeState` | Reports the state of every Cluster Shared Volume (CSV). State-based. One item per CSV. | 5 min | `label` (CSV name/path), `numericValue` (null), `detail` (CSV state: Online, Redirected, NoAccess) |
| Cluster Network State | `ClusterNetworkState` | Reports the state of every cluster network. State-based. One item per network. | 5 min | `label` (network name), `numericValue` (null), `detail` (network state: Up, Down, Partitioned) |

---

## Notes

- This catalogue is the starting point. New checks are added here before development begins.
- Frequency tiers are defaults and can be overridden per target in SQL Server configuration.
- Checks are not removed from the catalogue — they are marked disabled if retired.
- The `CheckName` column must match the function name suffix in the PowerShell module (e.g. `DiskSpace` maps to `Get-DiskSpace`).
- The `Payload Fields` column is the reference for the stored procedure when parsing JSON from the staging table.
