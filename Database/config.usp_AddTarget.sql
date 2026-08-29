-- =============================================
-- Schema : config
-- Procedure : usp_AddTarget
-- Purpose: Inserts a new target record.
--          If a target with the same TargetName
--          already exists the record is updated
--          instead (upsert). Returns the
--          TargetID of the inserted or updated
--          record.
-- Parameters:
--   @TargetName          - Computer name (must match $env:COMPUTERNAME on the target)
--   @IngestionServerName - ServerName from config.IngestionServer
--   @OSType              - OS type (e.g. WindowsServer)
--   @Description         - Optional description
--   @IsEnabled           - 1 = enabled, 0 = disabled (default 1)
-- =============================================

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
        RAISERROR('IngestionServer ''%s'' does not exist. Create it first using usp_AddIngestionServer.', 16, 1, @IngestionServerName);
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
