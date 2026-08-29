-- =============================================
-- monitoring.usp_PurgeOldData
-- Removes monitoring results and processed
-- staging rows older than @RetentionDays.
-- Deletes in batches of 10,000 to avoid large
-- transactions on high-volume tables.
-- Returns a summary of rows deleted.
-- =============================================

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
