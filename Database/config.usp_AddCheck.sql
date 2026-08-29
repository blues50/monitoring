-- =============================================
-- Schema : config
-- Procedure : usp_AddCheck
-- Purpose: Inserts a new check record into the
--          check catalogue. If a check with the
--          same CheckName and GroupName already
--          exists the record is updated instead
--          (upsert). Returns the CheckID of the
--          inserted or updated record.
-- Parameters:
--   @GroupName                - Name of the parent check group
--   @CheckName                - Name of the check (must match PowerShell function suffix)
--   @FrequencyTier            - 1min, 5min, or 15min
--   @ThresholdDirection       - HigherIsBad or LowerIsBad. NULL for state-based checks.
--   @WarningThreshold         - Optional warning threshold value
--   @CriticalThreshold        - Optional critical threshold value
--   @StateValueMapProfileName - Name of the StateValueMapProfile for state-based checks.
--                               NULL for numeric checks.
--   @IsEnabled                - 1 = enabled, 0 = disabled (default 1)
--   @Description              - Optional description
-- =============================================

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
        RAISERROR('CheckGroup ''%s'' does not exist. Create it first using usp_AddCheckGroup.', 16, 1, @GroupName);
        RETURN;
    END

    IF @StateValueMapProfileName IS NOT NULL
    BEGIN
        SELECT @StateValueMapProfileID = [ProfileID]
        FROM   [config].[StateValueMapProfile]
        WHERE  [ProfileName] = @StateValueMapProfileName;

        IF @StateValueMapProfileID IS NULL
        BEGIN
            RAISERROR('StateValueMapProfile ''%s'' does not exist. Create it first using usp_AddStateValueMapProfile.', 16, 1, @StateValueMapProfileName);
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
