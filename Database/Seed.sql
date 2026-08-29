-- =============================================
-- PulseOps — Seed Data
-- Seeds all check groups, checks, state value
-- map profiles, and state value maps.
-- Safe to re-run — all usp_Add* procedures
-- are idempotent (INSERT IF NOT EXISTS).
-- =============================================

USE [PulseOps];
GO

-- =============================================
-- Check Groups
-- =============================================

EXEC [config].[usp_AddCheckGroup]
    @GroupName    = 'WindowsServer',
    @Description  = 'Monitoring checks for Windows Server targets.';

EXEC [config].[usp_AddCheckGroup]
    @GroupName    = 'SQLServer',
    @Description  = 'Monitoring checks for SQL Server instance health.';

EXEC [config].[usp_AddCheckGroup]
    @GroupName    = 'SqlAlwaysOn',
    @Description  = 'Monitoring checks for SQL Server AlwaysOn Availability Group targets.';

EXEC [config].[usp_AddCheckGroup]
    @GroupName    = 'WSFC',
    @Description  = 'Monitoring checks for Windows Server Failover Cluster nodes.';

GO

-- =============================================
-- State Value Map Profiles
-- =============================================

EXEC [config].[usp_AddStateValueMapProfile]
    @ProfileName  = 'ServiceStatus',
    @Description  = 'Windows service status strings returned by Get-Service. Shared by all service-monitoring checks.';

EXEC [config].[usp_AddStateValueMapProfile]
    @ProfileName  = 'PendingReboot',
    @Description  = 'Reboot pending state strings returned by Get-PendingReboot.';

EXEC [config].[usp_AddStateValueMapProfile]
    @ProfileName  = 'DatabaseState',
    @Description  = 'SQL Server database state strings from sys.databases.';

EXEC [config].[usp_AddStateValueMapProfile]
    @ProfileName  = 'AgReplicaSyncState',
    @Description  = 'AG replica synchronisation health strings from sys.dm_hadr_availability_replica_states.';

EXEC [config].[usp_AddStateValueMapProfile]
    @ProfileName  = 'AgReplicaConnectionState',
    @Description  = 'AG replica connection state strings from sys.dm_hadr_availability_replica_states.';

EXEC [config].[usp_AddStateValueMapProfile]
    @ProfileName  = 'AgReplicaRole',
    @Description  = 'AG replica role strings from sys.dm_hadr_availability_replica_states.';

EXEC [config].[usp_AddStateValueMapProfile]
    @ProfileName  = 'AgDatabaseJoinState',
    @Description  = 'AG database join state strings derived from sys.dm_hadr_database_replica_states and sys.dm_hadr_database_replica_cluster_states.';

EXEC [config].[usp_AddStateValueMapProfile]
    @ProfileName  = 'ClusterServiceStatus',
    @Description  = 'Windows service status strings for the Cluster Service (ClusSvc). Service not found indicates the node is not a cluster member, which is OK.';

EXEC [config].[usp_AddStateValueMapProfile]
    @ProfileName  = 'ClusterNodeState',
    @Description  = 'Cluster node state strings returned by Get-ClusterNode.';

EXEC [config].[usp_AddStateValueMapProfile]
    @ProfileName  = 'ClusterGroupState',
    @Description  = 'Cluster group (role) state strings returned by Get-ClusterGroup.';

EXEC [config].[usp_AddStateValueMapProfile]
    @ProfileName  = 'ClusterResourceState',
    @Description  = 'Cluster resource state strings returned by Get-ClusterResource.';

EXEC [config].[usp_AddStateValueMapProfile]
    @ProfileName  = 'ClusterSharedVolumeState',
    @Description  = 'Cluster Shared Volume state strings returned by Get-ClusterSharedVolume.';

EXEC [config].[usp_AddStateValueMapProfile]
    @ProfileName  = 'ClusterNetworkState',
    @Description  = 'Cluster network state strings returned by Get-ClusterNetwork.';

GO

-- =============================================
-- Checks — WindowsServer
-- =============================================

EXEC [config].[usp_AddCheck]
    @GroupName          = 'WindowsServer',
    @CheckName          = 'DiskSpace',
    @FrequencyTier      = '15min',
    @ThresholdDirection = 'LowerIsBad',
    @WarningThreshold   = 20,
    @CriticalThreshold  = 10,
    @Description        = 'Reports free space percentage for all fixed drives on the target.';

EXEC [config].[usp_AddCheck]
    @GroupName                = 'WindowsServer',
    @CheckName                = 'PendingReboot',
    @FrequencyTier            = '15min',
    @StateValueMapProfileName = 'PendingReboot',
    @Description              = 'Detects whether the target has a reboot pending (e.g. post-patching).';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'WindowsServer',
    @CheckName          = 'CertificateExpiry',
    @FrequencyTier      = '15min',
    @ThresholdDirection = 'LowerIsBad',
    @WarningThreshold   = 30,
    @CriticalThreshold  = 5,
    @Description        = 'Reports certificates in the local machine store expiring within 30 days or already expired.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'WindowsServer',
    @CheckName          = 'CpuUsage',
    @FrequencyTier      = '5min',
    @ThresholdDirection = 'HigherIsBad',
    @WarningThreshold   = 85,
    @CriticalThreshold  = 95,
    @Description        = 'Average CPU load percentage across all processors on the target.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'WindowsServer',
    @CheckName          = 'AvailableMemory',
    @FrequencyTier      = '5min',
    @ThresholdDirection = 'LowerIsBad',
    @WarningThreshold   = 15,
    @CriticalThreshold  = 5,
    @Description        = 'Available physical memory as a percentage of total. Low values indicate memory pressure.';

GO

-- =============================================
-- Checks — SQLServer
-- =============================================

EXEC [config].[usp_AddCheck]
    @GroupName                = 'SQLServer',
    @CheckName                = 'SqlServerService',
    @FrequencyTier            = '5min',
    @StateValueMapProfileName = 'ServiceStatus',
    @Description              = 'Confirms the SQL Server service is in a running state.';

EXEC [config].[usp_AddCheck]
    @GroupName                = 'SQLServer',
    @CheckName                = 'SqlAgentService',
    @FrequencyTier            = '5min',
    @StateValueMapProfileName = 'ServiceStatus',
    @Description              = 'Confirms the SQL Server Agent service is in a running state.';

EXEC [config].[usp_AddCheck]
    @GroupName                = 'SQLServer',
    @CheckName                = 'DatabaseState',
    @FrequencyTier            = '5min',
    @StateValueMapProfileName = 'DatabaseState',
    @Description              = 'Reports the accessibility state of every user database on the instance.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'SQLServer',
    @CheckName          = 'DatabaseFileSize',
    @FrequencyTier      = '15min',
    @ThresholdDirection = 'HigherIsBad',
    @WarningThreshold   = 80,
    @CriticalThreshold  = 90,
    @Description        = 'Reports database file allocated size as a percentage of its configured maximum.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'SQLServer',
    @CheckName          = 'LastFullBackupAge',
    @FrequencyTier      = '15min',
    @ThresholdDirection = 'HigherIsBad',
    @WarningThreshold   = 144,
    @CriticalThreshold  = 168,
    @Description        = 'Hours since the last successful full backup for each database.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'SQLServer',
    @CheckName          = 'LastDiffBackupAge',
    @FrequencyTier      = '15min',
    @ThresholdDirection = 'HigherIsBad',
    @WarningThreshold   = 20,
    @CriticalThreshold  = 24,
    @Description        = 'Hours since the last successful differential backup for each database.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'SQLServer',
    @CheckName          = 'LastLogBackupAge',
    @FrequencyTier      = '15min',
    @ThresholdDirection = 'HigherIsBad',
    @WarningThreshold   = 4,
    @CriticalThreshold  = 8,
    @Description        = 'Hours since the last successful log backup for each database. Excludes databases in SIMPLE recovery model.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'SQLServer',
    @CheckName          = 'SqlAgentJobFailures',
    @FrequencyTier      = '5min',
    @ThresholdDirection = 'HigherIsBad',
    @WarningThreshold   = 1,
    @CriticalThreshold  = 3,
    @Description        = 'Count of SQL Agent jobs that failed in the last 60 minutes.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'SQLServer',
    @CheckName          = 'LongRunningQueries',
    @FrequencyTier      = '5min',
    @ThresholdDirection = 'HigherIsBad',
    @WarningThreshold   = 1,
    @CriticalThreshold  = 5,
    @Description        = 'Count of active queries running longer than 5 minutes.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'SQLServer',
    @CheckName          = 'BlockingChains',
    @FrequencyTier      = '5min',
    @ThresholdDirection = 'HigherIsBad',
    @WarningThreshold   = 1,
    @CriticalThreshold  = 5,
    @Description        = 'Count of sessions currently being blocked.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'SQLServer',
    @CheckName          = 'TempDbUsage',
    @FrequencyTier      = '15min',
    @ThresholdDirection = 'HigherIsBad',
    @WarningThreshold   = 70,
    @CriticalThreshold  = 85,
    @Description        = 'TempDB used space as a percentage of total allocated space across all data files.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'SQLServer',
    @CheckName          = 'SqlCriticalErrors',
    @FrequencyTier      = '5min',
    @ThresholdDirection = 'HigherIsBad',
    @WarningThreshold   = 1,
    @CriticalThreshold  = 5,
    @Description        = 'Count of SQL Server error log entries with severity >= 17 written in the last 60 minutes.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'SQLServer',
    @CheckName          = 'PageLifeExpectancy',
    @FrequencyTier      = '5min',
    @ThresholdDirection = 'LowerIsBad',
    @WarningThreshold   = 300,
    @CriticalThreshold  = 100,
    @Description        = 'Current Page Life Expectancy (PLE) in seconds from the Buffer Manager performance counter. Low PLE indicates memory pressure.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'SQLServer',
    @CheckName          = 'LastCheckDbAge',
    @FrequencyTier      = '15min',
    @ThresholdDirection = 'HigherIsBad',
    @WarningThreshold   = 7,
    @CriticalThreshold  = 14,
    @Description        = 'Days since the last successful DBCC CHECKDB for each database. Returns -1 if CHECKDB has never been run.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'SQLServer',
    @CheckName          = 'LogFileSpaceUsage',
    @FrequencyTier      = '15min',
    @ThresholdDirection = 'HigherIsBad',
    @WarningThreshold   = 75,
    @CriticalThreshold  = 90,
    @Description        = 'Percentage of each user database log file currently in use. High usage indicates log truncation is not occurring.';

GO

-- =============================================
-- Checks — WSFC
-- =============================================

EXEC [config].[usp_AddCheck]
    @GroupName                = 'WSFC',
    @CheckName                = 'ClusterService',
    @FrequencyTier            = '5min',
    @StateValueMapProfileName = 'ClusterServiceStatus',
    @Description              = 'Confirms the Cluster Service (ClusSvc) is running on the local node. If the service is not found the node is not a cluster member, which is treated as OK.';

EXEC [config].[usp_AddCheck]
    @GroupName                = 'WSFC',
    @CheckName                = 'ClusterNodeState',
    @FrequencyTier            = '5min',
    @StateValueMapProfileName = 'ClusterNodeState',
    @Description              = 'Reports the state of every node in the cluster as seen from the local node. One item per node.';

EXEC [config].[usp_AddCheck]
    @GroupName                = 'WSFC',
    @CheckName                = 'ClusterGroupState',
    @FrequencyTier            = '5min',
    @StateValueMapProfileName = 'ClusterGroupState',
    @Description              = 'Reports the state of every cluster group (role) on the local node. One item per group.';

EXEC [config].[usp_AddCheck]
    @GroupName                = 'WSFC',
    @CheckName                = 'ClusterResourceState',
    @FrequencyTier            = '5min',
    @StateValueMapProfileName = 'ClusterResourceState',
    @Description              = 'Reports the state of every cluster resource. One item per resource.';

EXEC [config].[usp_AddCheck]
    @GroupName                = 'WSFC',
    @CheckName                = 'ClusterSharedVolumeState',
    @FrequencyTier            = '5min',
    @StateValueMapProfileName = 'ClusterSharedVolumeState',
    @Description              = 'Reports the state of every Cluster Shared Volume (CSV). One item per CSV.';

EXEC [config].[usp_AddCheck]
    @GroupName                = 'WSFC',
    @CheckName                = 'ClusterNetworkState',
    @FrequencyTier            = '5min',
    @StateValueMapProfileName = 'ClusterNetworkState',
    @Description              = 'Reports the state of every cluster network. One item per network.';

GO

-- =============================================
-- Checks — SqlAlwaysOn
-- =============================================

EXEC [config].[usp_AddCheck]
    @GroupName                = 'SqlAlwaysOn',
    @CheckName                = 'AgReplicaSyncState',
    @FrequencyTier            = '5min',
    @StateValueMapProfileName = 'AgReplicaSyncState',
    @Description              = 'Reports the synchronisation health of each AG replica on the instance.';

EXEC [config].[usp_AddCheck]
    @GroupName                = 'SqlAlwaysOn',
    @CheckName                = 'AgReplicaConnectionState',
    @FrequencyTier            = '5min',
    @StateValueMapProfileName = 'AgReplicaConnectionState',
    @Description              = 'Reports the connection state of each AG replica on the instance.';

EXEC [config].[usp_AddCheck]
    @GroupName                = 'SqlAlwaysOn',
    @CheckName                = 'AgReplicaRole',
    @FrequencyTier            = '5min',
    @StateValueMapProfileName = 'AgReplicaRole',
    @Description              = 'Reports the current role of each AG replica on the instance. Informational only.';

EXEC [config].[usp_AddCheck]
    @GroupName                = 'SqlAlwaysOn',
    @CheckName                = 'AgDatabaseJoinState',
    @FrequencyTier            = '5min',
    @StateValueMapProfileName = 'AgDatabaseJoinState',
    @Description              = 'Reports the join state of each database on each AG replica.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'SqlAlwaysOn',
    @CheckName          = 'AgEstimatedDataLoss',
    @FrequencyTier      = '5min',
    @ThresholdDirection = 'HigherIsBad',
    @WarningThreshold   = 30,
    @CriticalThreshold  = 60,
    @Description        = 'Estimated data loss in seconds for each AG database on the local replica. Primary replicas always report 0.';

EXEC [config].[usp_AddCheck]
    @GroupName          = 'SqlAlwaysOn',
    @CheckName          = 'AgEstimatedRecoveryTime',
    @FrequencyTier      = '5min',
    @ThresholdDirection = 'HigherIsBad',
    @WarningThreshold   = 60,
    @CriticalThreshold  = 300,
    @Description        = 'Estimated redo queue drain time in seconds for each AG database on the local replica. Primary replicas always report 0.';

GO

-- =============================================
-- State Value Maps — ServiceStatus profile
-- Shared by SqlServerService, SqlAgentService,
-- and any future service-monitoring checks.
-- =============================================

EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ServiceStatus', @StateValue = 'Service status: Running',       @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ServiceStatus', @StateValue = 'Service status: Stopped',       @ResultStatus = 'Critical';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ServiceStatus', @StateValue = 'Service status: StartPending',  @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ServiceStatus', @StateValue = 'Service status: StopPending',   @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ServiceStatus', @StateValue = 'Service status: Paused',        @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ServiceStatus', @StateValue = 'Service not found on this target', @ResultStatus = 'Critical';

GO

-- =============================================
-- State Value Maps — PendingReboot profile
-- =============================================

EXEC [config].[usp_AddStateValueMap] @ProfileName = 'PendingReboot', @StateValue = 'No reboot pending',                        @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'PendingReboot', @StateValue = 'Component Based Servicing reboot pending',  @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'PendingReboot', @StateValue = 'Windows Update reboot required',            @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'PendingReboot', @StateValue = 'Pending file rename operations',            @ResultStatus = 'Warning';

GO

-- =============================================
-- State Value Maps — DatabaseState profile
-- =============================================

EXEC [config].[usp_AddStateValueMap] @ProfileName = 'DatabaseState', @StateValue = 'ONLINE',     @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'DatabaseState', @StateValue = 'RESTORING',  @ResultStatus = 'Critical';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'DatabaseState', @StateValue = 'RECOVERING', @ResultStatus = 'Critical';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'DatabaseState', @StateValue = 'SUSPECT',    @ResultStatus = 'Critical';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'DatabaseState', @StateValue = 'OFFLINE',    @ResultStatus = 'Critical';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'DatabaseState', @StateValue = 'EMERGENCY',  @ResultStatus = 'Critical';

GO

-- =============================================
-- State Value Maps — AG profiles
-- =============================================

-- AgReplicaSyncState
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'AgReplicaSyncState', @StateValue = 'HEALTHY',           @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'AgReplicaSyncState', @StateValue = 'PARTIALLY_HEALTHY', @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'AgReplicaSyncState', @StateValue = 'NOT_HEALTHY',       @ResultStatus = 'Critical';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'AgReplicaSyncState', @StateValue = 'Not an AG replica', @ResultStatus = 'OK';

-- AgReplicaConnectionState
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'AgReplicaConnectionState', @StateValue = 'CONNECTED',         @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'AgReplicaConnectionState', @StateValue = 'DISCONNECTED',      @ResultStatus = 'Critical';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'AgReplicaConnectionState', @StateValue = 'Not an AG replica',  @ResultStatus = 'OK';

-- AgReplicaRole
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'AgReplicaRole', @StateValue = 'PRIMARY',          @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'AgReplicaRole', @StateValue = 'SECONDARY',        @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'AgReplicaRole', @StateValue = 'RESOLVING',        @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'AgReplicaRole', @StateValue = 'Not an AG replica', @ResultStatus = 'OK';

-- AgDatabaseJoinState
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'AgDatabaseJoinState', @StateValue = 'JOINED',           @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'AgDatabaseJoinState', @StateValue = 'NOT_JOINED',       @ResultStatus = 'Critical';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'AgDatabaseJoinState', @StateValue = 'SUSPENDED',        @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'AgDatabaseJoinState', @StateValue = 'Not an AG replica', @ResultStatus = 'OK';

GO

-- =============================================
-- State Value Maps — WSFC profiles
-- =============================================

-- ClusterNodeState
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterNodeState', @StateValue = 'Up',      @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterNodeState', @StateValue = 'Down',    @ResultStatus = 'Critical';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterNodeState', @StateValue = 'Paused',  @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterNodeState', @StateValue = 'Joining', @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterNodeState', @StateValue = 'Not a cluster node', @ResultStatus = 'OK';
-- ClusterGroupState
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterGroupState', @StateValue = 'Online',            @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterGroupState', @StateValue = 'Offline',           @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterGroupState', @StateValue = 'Failed',            @ResultStatus = 'Critical';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterGroupState', @StateValue = 'PartialOnline',     @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterGroupState', @StateValue = 'Not a cluster node', @ResultStatus = 'OK';

-- ClusterResourceState
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterResourceState', @StateValue = 'Online',            @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterResourceState', @StateValue = 'Offline',           @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterResourceState', @StateValue = 'Failed',            @ResultStatus = 'Critical';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterResourceState', @StateValue = 'Pending',           @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterResourceState', @StateValue = 'Not a cluster node', @ResultStatus = 'OK';

-- ClusterSharedVolumeState
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterSharedVolumeState', @StateValue = 'Online',            @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterSharedVolumeState', @StateValue = 'Redirected',       @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterSharedVolumeState', @StateValue = 'NoAccess',          @ResultStatus = 'Critical';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterSharedVolumeState', @StateValue = 'Not a cluster node', @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterSharedVolumeState', @StateValue = 'No CSVs configured', @ResultStatus = 'OK';

-- ClusterNetworkState
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterNetworkState', @StateValue = 'Up',                  @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterNetworkState', @StateValue = 'Down',                @ResultStatus = 'Critical';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterNetworkState', @StateValue = 'Partitioned',         @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterNetworkState', @StateValue = 'Not a cluster node',  @ResultStatus = 'OK';

-- ClusterGroupState
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterGroupState', @StateValue = 'Online',         @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterGroupState', @StateValue = 'Offline',        @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterGroupState', @StateValue = 'Failed',         @ResultStatus = 'Critical';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterGroupState', @StateValue = 'PartialOnline',  @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterGroupState', @StateValue = 'Not a cluster node', @ResultStatus = 'OK';
-- ClusterServiceStatus
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterServiceStatus', @StateValue = 'Service status: Running',          @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterServiceStatus', @StateValue = 'Service status: Stopped',          @ResultStatus = 'Critical';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterServiceStatus', @StateValue = 'Service status: StartPending',     @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterServiceStatus', @StateValue = 'Service status: StopPending',      @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterServiceStatus', @StateValue = 'Service status: Paused',           @ResultStatus = 'Warning';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'ClusterServiceStatus', @StateValue = 'Service not found on this target', @ResultStatus = 'OK';

GO
