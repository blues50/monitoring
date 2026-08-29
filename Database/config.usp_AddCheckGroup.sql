-- =============================================
-- Schema : config
-- Procedure : usp_AddCheckGroup
-- Purpose: Inserts a new check group record.
--          If a group with the same GroupName
--          already exists the description is
--          updated instead (upsert). Returns
--          the CheckGroupID of the inserted or
--          updated record.
-- Parameters:
--   @GroupName   - Unique name for the check group
--   @Description - Optional description
-- =============================================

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
