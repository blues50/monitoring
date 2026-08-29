-- =============================================
-- Schema : config
-- Procedure : usp_AddIngestionServer
-- Purpose: Inserts a new ingestion server record.
--          If a server with the same ServerName
--          already exists the record is updated
--          instead (upsert). Returns the
--          IngestionServerID of the inserted or
--          updated record.
-- Parameters:
--   @ServerName  - Friendly name of the server
--   @BaseURL     - HTTPS base URL agents post to
--   @IsActive    - 1 = active, 0 = inactive (default 1)
-- =============================================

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
