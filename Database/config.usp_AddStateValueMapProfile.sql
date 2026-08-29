-- =============================================
-- Schema : config
-- Procedure : usp_AddStateValueMapProfile
-- Purpose: Inserts a new StateValueMapProfile.
--          If a profile with the same name
--          already exists the description is
--          updated (safe to re-run).
-- Parameters:
--   @ProfileName  - Unique name for the profile
--   @Description  - Optional description
-- =============================================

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
