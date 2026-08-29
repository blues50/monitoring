-- =============================================
-- Schema : config
-- Procedure : usp_AssignChecksToTarget
-- Purpose: Assigns enabled checks to a target.
--          Each check group is opt-in via its
--          own parameter. Skips any assignments
--          that already exist (no duplicates).
--          Returns the number of new rows added.
-- Parameters:
--   @TargetName             - TargetName from config.Target
--   @IncludeWindowsServer   - 1 = include WindowsServer checks (default 0)
--   @IncludeSql             - 1 = include SQLServer checks (default 0)
--   @IncludeSqlAlwaysOn     - 1 = include SqlAlwaysOn checks (default 0)
--   @IncludeWsfc            - 1 = include WSFC checks (default 0)
-- =============================================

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
        RAISERROR('Target ''%s'' does not exist. Create it first using usp_AddTarget.', 16, 1, @TargetName);
        RETURN;
    END

    IF @IncludeWindowsServer = 0 AND @IncludeSql = 0 AND @IncludeSqlAlwaysOn = 0 AND @IncludeWsfc = 0
    BEGIN
        RAISERROR('At least one check group must be selected.', 16, 1);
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
               (@IncludeWindowsServer = 1 AND cg.[GroupName] = 'WindowsServer')
               OR (@IncludeSql        = 1 AND cg.[GroupName] = 'SQLServer')
               OR (@IncludeSqlAlwaysOn = 1 AND cg.[GroupName] = 'SqlAlwaysOn')
               OR (@IncludeWsfc       = 1 AND cg.[GroupName] = 'WSFC')
           )
      AND  NOT EXISTS (
               SELECT 1
               FROM   [config].[TargetCheckAssignment] tca
               WHERE  tca.[TargetID] = @TargetID
                 AND  tca.[CheckID]  = c.[CheckID]
           );

    SELECT @@ROWCOUNT AS [AssignmentsAdded];
END
