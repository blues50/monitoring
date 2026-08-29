-- =============================================
-- Schema : config
-- Procedure : usp_AddStateValueMap
-- Purpose: Inserts or updates a state value
--          mapping row within a named profile.
--          Multiple checks can share a profile.
--          Call once per state value per profile.
--
-- Parameters:
--   @ProfileName   - Name of the StateValueMapProfile
--   @StateValue    - The exact Detail string the agent returns
--                    e.g. 'Service status: Running', 'ONLINE'
--   @ResultStatus  - Status to assign: OK, Warning, Critical, or Failed
-- =============================================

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
        RAISERROR('StateValueMapProfile ''%s'' does not exist. Create it first using usp_AddStateValueMapProfile.', 16, 1, @ProfileName);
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
