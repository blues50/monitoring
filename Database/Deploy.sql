-- =============================================
-- Deployment Script
-- Project : PulseOps
-- Purpose : Creates the PulseOps database,
--           all schemas and tables in
--           dependency order. Safe to run on a
--           clean instance. Each object is
--           checked for existence before
--           creation.
-- =============================================

SET NOCOUNT ON;
SET XACT_ABORT ON;

PRINT 'Starting deployment...';

-- =============================================
-- Database
-- =============================================

IF NOT EXISTS (SELECT 1 FROM sys.databases WHERE name = 'PulseOps')
BEGIN
    CREATE DATABASE [PulseOps];
    PRINT 'Created database: PulseOps';
END
GO

USE [PulseOps];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

-- =============================================
-- Schemas
-- =============================================

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'config')
BEGIN
    EXEC ('CREATE SCHEMA [config]');
    PRINT 'Created schema: config';
END

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'staging')
BEGIN
    EXEC ('CREATE SCHEMA [staging]');
    PRINT 'Created schema: staging';
END

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'monitoring')
BEGIN
    EXEC ('CREATE SCHEMA [monitoring]');
    PRINT 'Created schema: monitoring';
END

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'reporting')
BEGIN
    EXEC ('CREATE SCHEMA [reporting]');
    PRINT 'Created schema: reporting';
END

-- =============================================
-- config.IngestionServer
-- =============================================

IF NOT EXISTS (
    SELECT 1 FROM sys.tables t
    JOIN sys.schemas s ON t.schema_id = s.schema_id
    WHERE s.name = 'config' AND t.name = 'IngestionServer'
)
BEGIN
    CREATE TABLE [config].[IngestionServer] (
        [IngestionServerID] INT            NOT NULL IDENTITY(1,1),
        [ServerName]        NVARCHAR(255)  NOT NULL,
        [BaseURL]           NVARCHAR(500)  NOT NULL,
        [IsActive]          BIT            NOT NULL CONSTRAINT [DF_IngestionServer_IsActive] DEFAULT (1),
        CONSTRAINT [PK_IngestionServer] PRIMARY KEY CLUSTERED ([IngestionServerID])
    );
    PRINT 'Created table: config.IngestionServer';
END

-- =============================================
-- config.Target
-- =============================================

IF NOT EXISTS (
    SELECT 1 FROM sys.tables t
    JOIN sys.schemas s ON t.schema_id = s.schema_id
    WHERE s.name = 'config' AND t.name = 'Target'
)
BEGIN
    CREATE TABLE [config].[Target] (
        [TargetID]          INT            NOT NULL IDENTITY(1,1),
        [TargetName]        NVARCHAR(255)  NOT NULL,
        [IngestionServerID] INT            NOT NULL,
        [OSType]            NVARCHAR(50)   NOT NULL,
        [IsEnabled]         BIT            NOT NULL CONSTRAINT [DF_Target_IsEnabled] DEFAULT (1),
        [Description]       NVARCHAR(500)  NULL,
        CONSTRAINT [PK_Target] PRIMARY KEY CLUSTERED ([TargetID]),
        CONSTRAINT [FK_Target_IngestionServer] FOREIGN KEY ([IngestionServerID])
            REFERENCES [config].[IngestionServer] ([IngestionServerID])
    );
    PRINT 'Created table: config.Target';
END

-- =============================================
-- config.CheckGroup
-- =============================================

IF NOT EXISTS (
    SELECT 1 FROM sys.tables t
    JOIN sys.schemas s ON t.schema_id = s.schema_id
    WHERE s.name = 'config' AND t.name = 'CheckGroup'
)
BEGIN
    CREATE TABLE [config].[CheckGroup] (
        [CheckGroupID]  INT            NOT NULL IDENTITY(1,1),
        [GroupName]     NVARCHAR(100)  NOT NULL,
        [Description]   NVARCHAR(500)  NULL,
        CONSTRAINT [PK_CheckGroup] PRIMARY KEY CLUSTERED ([CheckGroupID])
    );
    PRINT 'Created table: config.CheckGroup';
END

-- =============================================
-- config.StateValueMapProfile
-- =============================================

IF NOT EXISTS (
    SELECT 1 FROM sys.tables t
    JOIN sys.schemas s ON t.schema_id = s.schema_id
    WHERE s.name = 'config' AND t.name = 'StateValueMapProfile'
)
BEGIN
    CREATE TABLE [config].[StateValueMapProfile] (
        [ProfileID]    INT            NOT NULL IDENTITY(1,1),
        [ProfileName]  NVARCHAR(100)  NOT NULL,
        [Description]  NVARCHAR(500)  NULL,
        CONSTRAINT [PK_StateValueMapProfile] PRIMARY KEY CLUSTERED ([ProfileID]),
        CONSTRAINT [UQ_StateValueMapProfile_ProfileName] UNIQUE ([ProfileName])
    );
    PRINT 'Created table: config.StateValueMapProfile';
END

-- =============================================
-- config.Check
-- =============================================

IF NOT EXISTS (
    SELECT 1 FROM sys.tables t
    JOIN sys.schemas s ON t.schema_id = s.schema_id
    WHERE s.name = 'config' AND t.name = 'Check'
)
BEGIN
    CREATE TABLE [config].[Check] (
        [CheckID]                   INT            NOT NULL IDENTITY(1,1),
        [CheckGroupID]              INT            NOT NULL,
        [CheckName]                 NVARCHAR(100)  NOT NULL,
        [FrequencyTier]             NVARCHAR(10)   NOT NULL,
        [ThresholdDirection]        NVARCHAR(20)   NULL,
        [WarningThreshold]          DECIMAL(18,2)  NULL,
        [CriticalThreshold]         DECIMAL(18,2)  NULL,
        [StateValueMapProfileID]    INT            NULL,
        [IsEnabled]                 BIT            NOT NULL CONSTRAINT [DF_Check_IsEnabled] DEFAULT (1),
        [Description]               NVARCHAR(500)  NULL,
        CONSTRAINT [PK_Check] PRIMARY KEY CLUSTERED ([CheckID]),
        CONSTRAINT [FK_Check_CheckGroup] FOREIGN KEY ([CheckGroupID])
            REFERENCES [config].[CheckGroup] ([CheckGroupID]),
        CONSTRAINT [FK_Check_StateValueMapProfile] FOREIGN KEY ([StateValueMapProfileID])
            REFERENCES [config].[StateValueMapProfile] ([ProfileID]),
        CONSTRAINT [CK_Check_ThresholdDirection] CHECK (
            [ThresholdDirection] IS NULL OR
            [ThresholdDirection] IN ('HigherIsBad', 'LowerIsBad')
        )
    );
    PRINT 'Created table: config.Check';
END

-- =============================================
-- config.TargetCheckAssignment
-- =============================================

IF NOT EXISTS (
    SELECT 1 FROM sys.tables t
    JOIN sys.schemas s ON t.schema_id = s.schema_id
    WHERE s.name = 'config' AND t.name = 'TargetCheckAssignment'
)
BEGIN
    CREATE TABLE [config].[TargetCheckAssignment] (
        [AssignmentID]              INT            NOT NULL IDENTITY(1,1),
        [TargetID]                  INT            NOT NULL,
        [CheckID]                   INT            NOT NULL,
        [IsEnabled]                 BIT            NOT NULL CONSTRAINT [DF_TargetCheckAssignment_IsEnabled] DEFAULT (1),
        [WarningThresholdOverride]  DECIMAL(18,2)  NULL,
        [CriticalThresholdOverride] DECIMAL(18,2)  NULL,
        CONSTRAINT [PK_TargetCheckAssignment] PRIMARY KEY CLUSTERED ([AssignmentID]),
        CONSTRAINT [FK_TargetCheckAssignment_Target] FOREIGN KEY ([TargetID])
            REFERENCES [config].[Target] ([TargetID]),
        CONSTRAINT [FK_TargetCheckAssignment_Check] FOREIGN KEY ([CheckID])
            REFERENCES [config].[Check] ([CheckID]),
        CONSTRAINT [UQ_TargetCheckAssignment] UNIQUE ([TargetID], [CheckID])
    );
    PRINT 'Created table: config.TargetCheckAssignment';
END

-- =============================================
-- config.StateValueMap
-- =============================================

IF NOT EXISTS (
    SELECT 1 FROM sys.tables t
    JOIN sys.schemas s ON t.schema_id = s.schema_id
    WHERE s.name = 'config' AND t.name = 'StateValueMap'
)
BEGIN
    CREATE TABLE [config].[StateValueMap] (
        [StateValueMapID]  INT            NOT NULL IDENTITY(1,1),
        [ProfileID]        INT            NOT NULL,
        [StateValue]       NVARCHAR(255)  NOT NULL,
        [ResultStatus]     NVARCHAR(20)   NOT NULL,
        CONSTRAINT [PK_StateValueMap] PRIMARY KEY CLUSTERED ([StateValueMapID]),
        CONSTRAINT [FK_StateValueMap_Profile] FOREIGN KEY ([ProfileID])
            REFERENCES [config].[StateValueMapProfile] ([ProfileID]),
        CONSTRAINT [UQ_StateValueMap_ProfileID_StateValue] UNIQUE ([ProfileID], [StateValue]),
        CONSTRAINT [CK_StateValueMap_ResultStatus] CHECK (
            [ResultStatus] IN ('OK', 'Warning', 'Critical', 'Failed')
        )
    );
    PRINT 'Created table: config.StateValueMap';
END

-- =============================================
-- staging.MonitoringRaw
-- =============================================

IF NOT EXISTS (
    SELECT 1 FROM sys.tables t
    JOIN sys.schemas s ON t.schema_id = s.schema_id
    WHERE s.name = 'staging' AND t.name = 'MonitoringRaw'
)
BEGIN
    CREATE TABLE [staging].[MonitoringRaw] (
        [StagingID]    INT              NOT NULL IDENTITY(1,1),
        [ReceivedAt]   DATETIME2        NOT NULL CONSTRAINT [DF_MonitoringRaw_ReceivedAt] DEFAULT (SYSUTCDATETIME()),
        [TargetName]   NVARCHAR(255)    NOT NULL,
        [Tier]         NVARCHAR(10)     NOT NULL,
        [Payload]      NVARCHAR(MAX)    NOT NULL,
        [IsProcessed]  BIT              NOT NULL CONSTRAINT [DF_MonitoringRaw_IsProcessed] DEFAULT (0),
        [ProcessedAt]  DATETIME2        NULL,
        CONSTRAINT [PK_MonitoringRaw] PRIMARY KEY CLUSTERED ([StagingID])
    );

    CREATE INDEX [IX_MonitoringRaw_IsProcessed_ReceivedAt]
        ON [staging].[MonitoringRaw] ([IsProcessed], [ReceivedAt]);

    PRINT 'Created table: staging.MonitoringRaw';
END

-- =============================================
-- monitoring.Result
-- =============================================

IF NOT EXISTS (
    SELECT 1 FROM sys.tables t
    JOIN sys.schemas s ON t.schema_id = s.schema_id
    WHERE s.name = 'monitoring' AND t.name = 'Result'
)
BEGIN
    CREATE TABLE [monitoring].[Result] (
        [ResultID]        BIGINT         NOT NULL IDENTITY(1,1),
        [StagingID]       INT            NOT NULL,
        [TargetID]        INT            NOT NULL,
        [CheckID]         INT            NOT NULL,
        [CollectionTime]  DATETIME2      NOT NULL,
        [Label]           NVARCHAR(255)  NOT NULL,
        [NumericValue]    DECIMAL(18,2)  NULL,
        [Detail]          NVARCHAR(MAX)  NULL,
        [Status]          NVARCHAR(20)   NOT NULL,
        CONSTRAINT [PK_Result] PRIMARY KEY CLUSTERED ([ResultID]),
        CONSTRAINT [FK_Result_MonitoringRaw] FOREIGN KEY ([StagingID])
            REFERENCES [staging].[MonitoringRaw] ([StagingID]),
        CONSTRAINT [FK_Result_Target] FOREIGN KEY ([TargetID])
            REFERENCES [config].[Target] ([TargetID]),
        CONSTRAINT [FK_Result_Check] FOREIGN KEY ([CheckID])
            REFERENCES [config].[Check] ([CheckID]),
        CONSTRAINT [CK_Result_Status] CHECK ([Status] IN ('OK', 'Warning', 'Critical', 'Failed'))
    );

    CREATE INDEX [IX_Result_TargetID_CollectionTime]
        ON [monitoring].[Result] ([TargetID], [CollectionTime] DESC);

    CREATE INDEX [IX_Result_CheckID_CollectionTime]
        ON [monitoring].[Result] ([CheckID], [CollectionTime] DESC);

    PRINT 'Created table: monitoring.Result';
END

PRINT 'Deployment complete.';

-- =============================================
-- Stored Procedures
-- =============================================

-- config.usp_AddIngestionServer
EXEC ('
CREATE OR ALTER PROCEDURE [config].[usp_AddIngestionServer]
    @ServerName  NVARCHAR(255),
    @BaseURL     NVARCHAR(500),
    @IsActive    BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM [config].[IngestionServer] WHERE [ServerName] = @ServerName)
    BEGIN
        UPDATE [config].[IngestionServer]
        SET    [BaseURL]  = @BaseURL,
               [IsActive] = @IsActive
        WHERE  [ServerName] = @ServerName;

        SELECT [IngestionServerID]
        FROM   [config].[IngestionServer]
        WHERE  [ServerName] = @ServerName;
    END
    ELSE
    BEGIN
        INSERT INTO [config].[IngestionServer] ([ServerName], [BaseURL], [IsActive])
        VALUES (@ServerName, @BaseURL, @IsActive);

        SELECT SCOPE_IDENTITY() AS [IngestionServerID];
    END
END
');
PRINT 'Created procedure: config.usp_AddIngestionServer';

-- config.usp_AddCheckGroup
EXEC ('
CREATE OR ALTER PROCEDURE [config].[usp_AddCheckGroup]
    @GroupName    NVARCHAR(100),
    @Description  NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM [config].[CheckGroup] WHERE [GroupName] = @GroupName)
    BEGIN
        UPDATE [config].[CheckGroup]
        SET    [Description] = @Description
        WHERE  [GroupName] = @GroupName;

        SELECT [CheckGroupID]
        FROM   [config].[CheckGroup]
        WHERE  [GroupName] = @GroupName;
    END
    ELSE
    BEGIN
        INSERT INTO [config].[CheckGroup] ([GroupName], [Description])
        VALUES (@GroupName, @Description);

        SELECT SCOPE_IDENTITY() AS [CheckGroupID];
    END
END
');
PRINT 'Created procedure: config.usp_AddCheckGroup';

-- config.usp_AddCheck
EXEC ('
CREATE OR ALTER PROCEDURE [config].[usp_AddCheck]
    @GroupName                 NVARCHAR(100),
    @CheckName                 NVARCHAR(100),
    @FrequencyTier             NVARCHAR(10),
    @ThresholdDirection        NVARCHAR(20)  = NULL,
    @WarningThreshold          DECIMAL(18,2) = NULL,
    @CriticalThreshold         DECIMAL(18,2) = NULL,
    @StateValueMapProfileName  NVARCHAR(100) = NULL,
    @IsEnabled                 BIT           = 1,
    @Description               NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @CheckGroupID           INT;
    DECLARE @StateValueMapProfileID INT;

    SELECT @CheckGroupID = [CheckGroupID]
    FROM   [config].[CheckGroup]
    WHERE  [GroupName] = @GroupName;

    IF @CheckGroupID IS NULL
    BEGIN
        RAISERROR(''CheckGroup ''''%s'''' does not exist. Create it first using usp_AddCheckGroup.'', 16, 1, @GroupName);
        RETURN;
    END

    IF @StateValueMapProfileName IS NOT NULL
    BEGIN
        SELECT @StateValueMapProfileID = [ProfileID]
        FROM   [config].[StateValueMapProfile]
        WHERE  [ProfileName] = @StateValueMapProfileName;

        IF @StateValueMapProfileID IS NULL
        BEGIN
            RAISERROR(''StateValueMapProfile ''''%s'''' does not exist. Create it first using usp_AddStateValueMapProfile.'', 16, 1, @StateValueMapProfileName);
            RETURN;
        END
    END

    IF EXISTS (
        SELECT 1 FROM [config].[Check]
        WHERE [CheckName] = @CheckName
          AND [CheckGroupID] = @CheckGroupID
    )
    BEGIN
        UPDATE [config].[Check]
        SET    [FrequencyTier]          = @FrequencyTier,
               [ThresholdDirection]     = @ThresholdDirection,
               [WarningThreshold]       = @WarningThreshold,
               [CriticalThreshold]      = @CriticalThreshold,
               [StateValueMapProfileID] = @StateValueMapProfileID,
               [IsEnabled]              = @IsEnabled,
               [Description]            = @Description
        WHERE  [CheckName]    = @CheckName
          AND  [CheckGroupID] = @CheckGroupID;

        SELECT [CheckID]
        FROM   [config].[Check]
        WHERE  [CheckName]    = @CheckName
          AND  [CheckGroupID] = @CheckGroupID;
    END
    ELSE
    BEGIN
        INSERT INTO [config].[Check] (
            [CheckGroupID], [CheckName], [FrequencyTier],
            [ThresholdDirection], [WarningThreshold], [CriticalThreshold],
            [StateValueMapProfileID], [IsEnabled], [Description]
        )
        VALUES (
            @CheckGroupID, @CheckName, @FrequencyTier,
            @ThresholdDirection, @WarningThreshold, @CriticalThreshold,
            @StateValueMapProfileID, @IsEnabled, @Description
        );

        SELECT SCOPE_IDENTITY() AS [CheckID];
    END
END
');
PRINT 'Created procedure: config.usp_AddCheck';

-- config.usp_AddStateValueMapProfile
EXEC ('
CREATE OR ALTER PROCEDURE [config].[usp_AddStateValueMapProfile]
    @ProfileName   NVARCHAR(100),
    @Description   NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1 FROM [config].[StateValueMapProfile]
        WHERE [ProfileName] = @ProfileName
    )
    BEGIN
        UPDATE [config].[StateValueMapProfile]
        SET    [Description] = @Description
        WHERE  [ProfileName] = @ProfileName;
    END
    ELSE
    BEGIN
        INSERT INTO [config].[StateValueMapProfile] ([ProfileName], [Description])
        VALUES (@ProfileName, @Description);
    END
END
');
PRINT 'Created procedure: config.usp_AddStateValueMapProfile';

-- config.usp_AddStateValueMap
EXEC ('
CREATE OR ALTER PROCEDURE [config].[usp_AddStateValueMap]
    @ProfileName   NVARCHAR(100),
    @StateValue    NVARCHAR(255),
    @ResultStatus  NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @ProfileID INT;

    SELECT @ProfileID = [ProfileID]
    FROM   [config].[StateValueMapProfile]
    WHERE  [ProfileName] = @ProfileName;

    IF @ProfileID IS NULL
    BEGIN
        RAISERROR(''StateValueMapProfile ''''%s'''' does not exist. Create it first using usp_AddStateValueMapProfile.'', 16, 1, @ProfileName);
        RETURN;
    END

    IF EXISTS (
        SELECT 1 FROM [config].[StateValueMap]
        WHERE [ProfileID]   = @ProfileID
          AND [StateValue]  = @StateValue
    )
    BEGIN
        UPDATE [config].[StateValueMap]
        SET    [ResultStatus] = @ResultStatus
        WHERE  [ProfileID]   = @ProfileID
          AND  [StateValue]  = @StateValue;
    END
    ELSE
    BEGIN
        INSERT INTO [config].[StateValueMap] ([ProfileID], [StateValue], [ResultStatus])
        VALUES (@ProfileID, @StateValue, @ResultStatus);
    END
END
');
PRINT 'Created procedure: config.usp_AddStateValueMap';

-- config.usp_AddTarget
EXEC ('
CREATE OR ALTER PROCEDURE [config].[usp_AddTarget]
    @TargetName           NVARCHAR(255),
    @IngestionServerName  NVARCHAR(255),
    @OSType               NVARCHAR(50),
    @Description          NVARCHAR(500) = NULL,
    @IsEnabled            BIT           = 1
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @IngestionServerID INT;

    SELECT @IngestionServerID = [IngestionServerID]
    FROM   [config].[IngestionServer]
    WHERE  [ServerName] = @IngestionServerName;

    IF @IngestionServerID IS NULL
    BEGIN
        RAISERROR(''IngestionServer ''''%s'''' does not exist. Create it first using usp_AddIngestionServer.'', 16, 1, @IngestionServerName);
        RETURN;
    END

    IF EXISTS (SELECT 1 FROM [config].[Target] WHERE [TargetName] = @TargetName)
    BEGIN
        UPDATE [config].[Target]
        SET    [IngestionServerID] = @IngestionServerID,
               [OSType]            = @OSType,
               [Description]       = @Description,
               [IsEnabled]         = @IsEnabled
        WHERE  [TargetName] = @TargetName;

        SELECT [TargetID]
        FROM   [config].[Target]
        WHERE  [TargetName] = @TargetName;
    END
    ELSE
    BEGIN
        INSERT INTO [config].[Target] ([TargetName], [IngestionServerID], [OSType], [Description], [IsEnabled])
        VALUES (@TargetName, @IngestionServerID, @OSType, @Description, @IsEnabled);

        SELECT SCOPE_IDENTITY() AS [TargetID];
    END
END
');
PRINT 'Created procedure: config.usp_AddTarget';

-- config.usp_AssignChecksToTarget
EXEC ('
CREATE OR ALTER PROCEDURE [config].[usp_AssignChecksToTarget]
    @TargetName            NVARCHAR(255),
    @IncludeWindowsServer  BIT = 0,
    @IncludeSql            BIT = 0,
    @IncludeSqlAlwaysOn    BIT = 0,
    @IncludeWsfc           BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @TargetID INT;

    SELECT @TargetID = [TargetID]
    FROM   [config].[Target]
    WHERE  [TargetName] = @TargetName;

    IF @TargetID IS NULL
    BEGIN
        RAISERROR(''Target ''''%s'''' does not exist. Create it first using usp_AddTarget.'', 16, 1, @TargetName);
        RETURN;
    END

    IF @IncludeWindowsServer = 0 AND @IncludeSql = 0 AND @IncludeSqlAlwaysOn = 0 AND @IncludeWsfc = 0
    BEGIN
        RAISERROR(''At least one check group must be selected.'', 16, 1);
        RETURN;
    END

    INSERT INTO [config].[TargetCheckAssignment] ([TargetID], [CheckID], [IsEnabled])
    SELECT
        @TargetID,
        c.[CheckID],
        1
    FROM   [config].[Check] c
    INNER JOIN [config].[CheckGroup] cg ON c.[CheckGroupID] = cg.[CheckGroupID]
    WHERE  c.[IsEnabled] = 1
      AND  (
               (@IncludeWindowsServer = 1 AND cg.[GroupName] = ''WindowsServer'')
               OR (@IncludeSql        = 1 AND cg.[GroupName] = ''SQLServer'')
               OR (@IncludeSqlAlwaysOn = 1 AND cg.[GroupName] = ''SqlAlwaysOn'')
               OR (@IncludeWsfc       = 1 AND cg.[GroupName] = ''WSFC'')
           )
      AND  NOT EXISTS (
               SELECT 1
               FROM   [config].[TargetCheckAssignment] tca
               WHERE  tca.[TargetID] = @TargetID
                 AND  tca.[CheckID]  = c.[CheckID]
           );

    SELECT @@ROWCOUNT AS [AssignmentsAdded];
END
');
PRINT 'Created procedure: config.usp_AssignChecksToTarget';

-- staging.usp_ProcessMonitoringRaw
EXEC ('
CREATE OR ALTER PROCEDURE [staging].[usp_ProcessMonitoringRaw]
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @StagingID      INT;
    DECLARE @TargetName     NVARCHAR(255);
    DECLARE @Payload        NVARCHAR(MAX);
    DECLARE @TargetID       INT;
    DECLARE @CollectionTime DATETIME2;

    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
        SELECT [StagingID], [TargetName], [Payload]
        FROM   [staging].[MonitoringRaw]
        WHERE  [IsProcessed] = 0
        ORDER BY [ReceivedAt];

    OPEN cur;
    FETCH NEXT FROM cur INTO @StagingID, @TargetName, @Payload;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        BEGIN TRY
            SELECT @TargetID = [TargetID]
            FROM   [config].[Target]
            WHERE  [TargetName] = @TargetName
              AND  [IsEnabled]  = 1;

            SELECT @CollectionTime = CAST(JSON_VALUE(@Payload, ''$.collectionTime'') AS DATETIME2);

            IF @TargetID IS NOT NULL AND @CollectionTime IS NOT NULL
            BEGIN
                INSERT INTO [monitoring].[Result] (
                    [StagingID], [TargetID], [CheckID], [CollectionTime],
                    [Label], [NumericValue], [Detail], [Status]
                )
                SELECT
                    @StagingID,
                    @TargetID,
                    c.[CheckID],
                    @CollectionTime,
                    item.[Label],
                    item.[NumericValue],
                    item.[Detail],
                    CASE
                        WHEN item.[NumericValue] IS NULL
                            THEN ISNULL(svm.[ResultStatus], ''Failed'')
                        WHEN item.[NumericValue] = -1 AND c.[ThresholdDirection] = ''HigherIsBad''
                            THEN ''Critical''
                        WHEN c.[ThresholdDirection] = ''HigherIsBad''
                            THEN CASE
                                WHEN c.[CriticalThreshold] IS NOT NULL AND item.[NumericValue] >= c.[CriticalThreshold] THEN ''Critical''
                                WHEN c.[WarningThreshold]  IS NOT NULL AND item.[NumericValue] >= c.[WarningThreshold]  THEN ''Warning''
                                ELSE ''OK''
                            END
                        WHEN c.[ThresholdDirection] = ''LowerIsBad''
                            THEN CASE
                                WHEN c.[CriticalThreshold] IS NOT NULL AND item.[NumericValue] <= c.[CriticalThreshold] THEN ''Critical''
                                WHEN c.[WarningThreshold]  IS NOT NULL AND item.[NumericValue] <= c.[WarningThreshold]  THEN ''Warning''
                                ELSE ''OK''
                            END
                        ELSE ''OK''
                    END
                FROM OPENJSON(@Payload, ''$.results'')
                WITH (
                    CheckName   NVARCHAR(100) ''$.checkName'',
                    CheckGroup  NVARCHAR(100) ''$.checkGroup'',
                    Items       NVARCHAR(MAX) ''$.items'' AS JSON
                ) AS result
                INNER JOIN [config].[CheckGroup] cg
                    ON cg.[GroupName] = result.[CheckGroup]
                INNER JOIN [config].[Check] c
                    ON c.[CheckName]     = result.[CheckName]
                    AND c.[CheckGroupID] = cg.[CheckGroupID]
                    AND c.[IsEnabled]    = 1
                CROSS APPLY OPENJSON(result.[Items])
                WITH (
                    Label        NVARCHAR(255)  ''$.label'',
                    NumericValue DECIMAL(18,2)  ''$.numericValue'',
                    Detail       NVARCHAR(1000) ''$.detail''
                ) AS item
                LEFT JOIN [config].[StateValueMap] svm
                    ON svm.[ProfileID]   = c.[StateValueMapProfileID]
                    AND svm.[StateValue] = item.[Detail];
            END

            UPDATE [staging].[MonitoringRaw]
            SET    [IsProcessed] = 1,
                   [ProcessedAt] = SYSUTCDATETIME()
            WHERE  [StagingID] = @StagingID;

        END TRY
        BEGIN CATCH
            UPDATE [staging].[MonitoringRaw]
            SET    [IsProcessed] = 1,
                   [ProcessedAt] = SYSUTCDATETIME()
            WHERE  [StagingID] = @StagingID;
        END CATCH;

        FETCH NEXT FROM cur INTO @StagingID, @TargetName, @Payload;
    END;

    CLOSE cur;
    DEALLOCATE cur;
END
');
PRINT 'Created procedure: staging.usp_ProcessMonitoringRaw';

-- monitoring.usp_PurgeOldData
EXEC ('
CREATE OR ALTER PROCEDURE [monitoring].[usp_PurgeOldData]
    @RetentionDays INT = 30
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @CutoffDate     DATETIME2 = DATEADD(DAY, -@RetentionDays, SYSUTCDATETIME());
    DECLARE @ResultsDeleted INT       = 0;
    DECLARE @StagingDeleted INT       = 0;
    DECLARE @BatchRows      INT;

    -- Delete old results in batches to avoid large transactions
    WHILE 1 = 1
    BEGIN
        DELETE TOP (10000) FROM [monitoring].[Result]
        WHERE [CollectionTime] < @CutoffDate;

        SET @BatchRows       = @@ROWCOUNT;
        SET @ResultsDeleted += @BatchRows;

        IF @BatchRows = 0 BREAK;
    END

    -- Delete processed staging rows older than the cutoff that have no remaining results
    WHILE 1 = 1
    BEGIN
        DELETE TOP (10000) mr
        FROM   [staging].[MonitoringRaw] mr
        WHERE  mr.[IsProcessed] = 1
          AND  mr.[ReceivedAt]  < @CutoffDate
          AND  NOT EXISTS (
                   SELECT 1 FROM [monitoring].[Result] r
                   WHERE r.[StagingID] = mr.[StagingID]
               );

        SET @BatchRows       = @@ROWCOUNT;
        SET @StagingDeleted += @BatchRows;

        IF @BatchRows = 0 BREAK;
    END

    SELECT @ResultsDeleted AS [ResultsDeleted],
           @StagingDeleted AS [StagingRowsDeleted];
END
');
PRINT 'Created procedure: monitoring.usp_PurgeOldData';

PRINT 'Deployment complete.';
