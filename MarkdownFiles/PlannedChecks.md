# PulseOps — Planned Checks

Tracks checks that are planned, in progress, or complete. All checks must be added to `CheckCatalogue.md` before development begins.

**Status values:** `Planned` · `In Progress` · `Complete`

---

## SQL Server — Instance Health

| # | Check | CheckName | Type | Frequency | Status |
|---|---|---|---|---|---|
| 1 | SQL Server Service | `SqlServerService` | State | 5 min | Complete |
| 2 | SQL Server Agent Service | `SqlAgentService` | State | 5 min | Complete |
| 3 | Database Accessibility | `DatabaseState` | State | 5 min | Complete |
| 4 | Database File Size | `DatabaseFileSize` | Numeric | 15 min | Complete |
| 5 | Last Full Backup Age | `LastFullBackupAge` | Numeric | 15 min | Complete |
| 6 | Last Differential Backup Age | `LastDiffBackupAge` | Numeric | 15 min | Complete |
| 7 | Last Log Backup Age | `LastLogBackupAge` | Numeric | 15 min | Complete |
| 8 | Failed SQL Agent Jobs | `SqlAgentJobFailures` | Numeric | 5 min | Complete |
| 9 | Long-Running Queries | `LongRunningQueries` | Numeric | 5 min | Complete |
| 10 | Blocking Chains | `BlockingChains` | Numeric | 5 min | Complete |
| 11 | TempDB Space Usage | `TempDbUsage` | Numeric | 15 min | Complete |
| 12 | SQL Server Critical Errors | `SqlCriticalErrors` | Numeric | 5 min | Complete |
| 13 | Page Life Expectancy | `PageLifeExpectancy` | Numeric | 5 min | Complete |
| 14 | Last DBCC CHECKDB Age | `LastCheckDbAge` | Numeric | 15 min | Complete |
| 15 | Log File Space Usage | `LogFileSpaceUsage` | Numeric | 15 min | Complete |

### Check Notes

**SqlAgentService** — Mirrors `SqlServerService`. State-based, same StateValueMap values (Running/Stopped etc). Critical if not running.

**DatabaseState** — One item per user database (system databases excluded). `detail` = the state string (ONLINE, RESTORING, SUSPECT, OFFLINE, EMERGENCY etc). StateValueMap maps ONLINE → OK, all others → Critical. Surfaces databases that are inaccessible without needing a threshold.

**LastFullBackupAge** — `numericValue` = hours since last full backup. `HigherIsBad`. Warning = 144h (6 days), Critical = 168h (7 days — over the weekly backup window). Includes all user databases regardless of recovery model. System databases (master, model, msdb) included; tempdb excluded.

**LastDiffBackupAge** — `numericValue` = hours since last differential backup. `HigherIsBad`. Warning = 20h, Critical = 24h (over the nightly backup window). User databases only. Databases in SIMPLE recovery model included — differential backups are still critical on SIMPLE. tempdb excluded.

**LastLogBackupAge** — `numericValue` = hours since last log backup. `HigherIsBad`. Warning = 4h, Critical = 8h. Databases in SIMPLE recovery model are skipped — log backups are not taken on SIMPLE. tempdb excluded.

**SqlAgentJobFailures** — `numericValue` = count of jobs that failed in the last 60 minutes. `HigherIsBad`. Warning = 1, Critical = 3. `detail` = comma-separated list of failed job names.

**LongRunningQueries** — `numericValue` = count of queries running longer than a configurable threshold (e.g. 5 minutes). `HigherIsBad`. Warning = 1, Critical = 5. `detail` = count with longest running time.

**BlockingChains** — `numericValue` = count of sessions being blocked. `HigherIsBad`. Warning = 1, Critical = 5. `detail` = head blocker SPID and wait time.

**TempDbUsage** — `numericValue` = tempdb used space as a percentage of total allocated. `HigherIsBad`. Warning = 70, Critical = 85.

**SqlCriticalErrors** — `numericValue` = count of critical error log entries (severity ≥ 17) written to the SQL Server error log in the last 60 minutes. `HigherIsBad`. Warning = 1, Critical = 5. `detail` = count with the most recent error message. Reads from `sys.dm_exec_requests` or `xp_readerrorlog` — to be determined during implementation.

---

## SQL Server — AlwaysOn Availability Groups

> **Module:** `SqlAlwaysOn` — check group name for all AG checks.

| # | Check | CheckName | Type | Frequency | Status |
|---|---|---|---|---|---|
| 1 | AG Replica Sync State | `AgReplicaSyncState` | State | 5 min | Complete |
| 2 | AG Replica Connection State | `AgReplicaConnectionState` | State | 5 min | Complete |
| 3 | AG Replica Role | `AgReplicaRole` | State | 5 min | Complete |
| 4 | AG Database Join State | `AgDatabaseJoinState` | State | 5 min | Complete |
| 5 | AG Estimated Data Loss | `AgEstimatedDataLoss` | Numeric | 5 min | Complete |
| 6 | AG Estimated Recovery Time | `AgEstimatedRecoveryTime` | Numeric | 5 min | Complete |

### Check Notes

**AgReplicaSyncState** — One item per AG replica. `detail` = sync health string from `sys.dm_hadr_availability_replica_states` (`HEALTHY`, `PARTIALLY_HEALTHY`, `NOT_HEALTHY`). StateValueMap: HEALTHY → OK, PARTIALLY_HEALTHY → Warning, NOT_HEALTHY → Critical.

**AgReplicaConnectionState** — One item per replica. `detail` = `CONNECTED` or `DISCONNECTED`. StateValueMap: CONNECTED → OK, DISCONNECTED → Critical.

**AgReplicaRole** — One item per replica. `detail` = `PRIMARY` or `SECONDARY`. Informational only — StateValueMap: PRIMARY → OK, SECONDARY → OK, RESOLVING → OK. Role tracking is left to the AG itself; no alerting on role state.

**AgDatabaseJoinState** — One item per database per replica. `detail` = join state string. StateValueMap: JOINED → OK, NOT_JOINED → Critical, SUSPENDED → Warning.

**AgEstimatedDataLoss** — `numericValue` = estimated data loss in seconds from `sys.dm_hadr_database_replica_states`. `HigherIsBad`. Warning = 30s, Critical = 60s. Only meaningful on secondary replicas — primary replicas return 0 and are always OK.

**AgEstimatedRecoveryTime** — `numericValue` = estimated redo queue drain time in seconds. `HigherIsBad`. Warning = 60s, Critical = 300s. Only meaningful on secondary replicas.

---

## Windows Server

| # | Check | CheckName | Type | Frequency | Status |
|---|---|---|---|---|---|
| 1 | Disk Space | `DiskSpace` | Numeric | 15 min | Complete |
| 2 | Pending Reboot | `PendingReboot` | State | 15 min | Complete |
| 3 | Certificate Expiry | `CertificateExpiry` | Numeric | 15 min | Complete |
| 4 | CPU Usage | `CpuUsage` | Numeric | 5 min | Complete |
| 5 | Available Memory | `AvailableMemory` | Numeric | 5 min | Complete |

### Check Notes

**CertificateExpiry** — Reports certificates in the local machine certificate store (`Cert:\LocalMachine\My`) that are expired or expiring within 30 days. `numericValue` = days until expiry (negative if already expired). `label` = certificate subject. `detail` = expiry date as ISO string. `HigherIsBad` is not appropriate here — threshold evaluation is `LowerIsBad`: Warning = 30 days, Critical = 0 days (expired). Certificates with no expiry date are skipped.

---

## Windows Failover Cluster

> **Module:** `WSFC` — check group name for all Windows Failover Cluster checks.
> Uses the `FailoverClusters` PowerShell module. Functions must handle non-cluster nodes gracefully and return a single informational item rather than failing.

| # | Check | CheckName | Type | Frequency | Status |
|---|---|---|---|---|---|
| 1 | Cluster Service | `ClusterService` | State | 5 min | Complete |
| 2 | Cluster Node State | `ClusterNodeState` | State | 5 min | Complete |
| 3 | Cluster Group State | `ClusterGroupState` | State | 5 min | Complete |
| 4 | Cluster Resource State | `ClusterResourceState` | State | 5 min | Complete |
| 5 | Cluster Shared Volume State | `ClusterSharedVolumeState` | State | 5 min | Complete |
| 6 | Cluster Network State | `ClusterNetworkState` | State | 5 min | Complete |

### Check Notes

**ClusterService** — Confirms the Cluster Service (`ClusSvc`) is running on the local node. State-based, same pattern as `SqlServerService`. If the service is not found the node is not a cluster member — return a single informational item.

**ClusterNodeState** — One item per cluster node. `detail` = node state string (`Up`, `Down`, `Paused`, `Joining`). StateValueMap: Up → OK, Paused → Warning, Down → Critical, Joining → OK.

**ClusterGroupState** — One item per cluster group (role). `detail` = group state string (`Online`, `Offline`, `Failed`, `PartialOnline`). `label` = group name. StateValueMap: Online → OK, PartialOnline → Warning, Offline → Warning, Failed → Critical.

**ClusterResourceState** — One item per cluster resource. `detail` = resource state string (`Online`, `Offline`, `Failed`, `Pending`). `label` = resource name. StateValueMap: Online → OK, Pending → Warning, Offline → Warning, Failed → Critical.

**ClusterSharedVolumeState** — One item per CSV. `detail` = CSV state string (`Online`, `Redirected`, `NoAccess`). `label` = CSV name/path. StateValueMap: Online → OK, Redirected → Warning, NoAccess → Critical.

**ClusterNetworkState** — One item per cluster network. `detail` = network state string (`Up`, `Down`, `Partitioned`). `label` = network name. StateValueMap: Up → OK, Partitioned → Warning, Down → Critical.

---

## Notes

- AG checks require the instance to be a replica member — functions must handle non-AG instances gracefully and return a single informational item rather than failing.
- Log backup age check skips databases in SIMPLE recovery model — log backups are not applicable.
- Full and differential backup age checks include databases in SIMPLE recovery — full and differential backups are still expected.
- tempdb is excluded from all backup checks.
- All checks still follow the project rule: if a check produces no results, return a single descriptive item rather than an empty array.
