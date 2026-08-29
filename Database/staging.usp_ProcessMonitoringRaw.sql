-- =============================================
-- Schema : staging
-- Procedure : usp_ProcessMonitoringRaw
-- Purpose: Processes unprocessed rows from
--          staging.MonitoringRaw. Parses the
--          JSON payload using OPENJSON, resolves
--          TargetID and CheckID from config
--          tables, calculates status against
--          thresholds, and inserts rows into
--          monitoring.Result.
--
--          Rows where TargetName or CheckName
--          cannot be resolved are skipped and
--          marked processed to avoid reprocessing
--          bad data indefinitely.
--
--          Status logic:
--            Numeric checks: evaluated against WarningThreshold / CriticalThreshold
--              using ThresholdDirection (HigherIsBad or LowerIsBad).
--            State-based checks: Detail string is looked up in config.StateValueMap.
--              Match found  → use ResultStatus from the map row.
--              No match     → 'Unknown' (surfaces unmapped states without hiding them).
--            Special case: numericValue = -1 for DatabaseFileSize = Critical
--              (sentinel meaning unlimited growth configured).
--
--          Note: 'Failed' status is assigned when a check execution failure reaches
--          the proc (numericValue IS NULL, no StateValueMap entry). Rows where
--          TargetID/CheckID cannot be resolved are skipped silently.
--          Parse errors are caught and the staging row is marked processed
--          to prevent infinite reprocessing. Raw payload is retained.
-- =============================================

CREATE OR ALTER PROCEDURE [staging].[usp_ProcessMonitoringRaw]
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @StagingID    INT;
    DECLARE @TargetName   NVARCHAR(255);
    DECLARE @Payload      NVARCHAR(MAX);
    DECLARE @TargetID     INT;
    DECLARE @CollectionTime DATETIME2;

    -- Process one staging row at a time to isolate failures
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
            -- Resolve TargetID
            SELECT @TargetID = [TargetID]
            FROM   [config].[Target]
            WHERE  [TargetName] = @TargetName
              AND  [IsEnabled]  = 1;

            -- Parse collectionTime from payload
            SELECT @CollectionTime = CAST(JSON_VALUE(@Payload, '$.collectionTime') AS DATETIME2);

            IF @TargetID IS NOT NULL AND @CollectionTime IS NOT NULL
            BEGIN
                -- Insert one row per item in each check's items array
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
                    -- Status calculation
                    CASE
                        -- State-based checks: look up Detail in StateValueMap
                        WHEN item.[NumericValue] IS NULL
                            THEN ISNULL(svm.[ResultStatus], 'Failed')
                        -- Sentinel value -1 = data unavailable/unconfigured, applies to all HigherIsBad checks
                        -- (e.g. DatabaseFileSize unlimited growth, LastFullBackupAge never backed up)
                        WHEN item.[NumericValue] = -1 AND c.[ThresholdDirection] = 'HigherIsBad'
                            THEN 'Critical'
                        -- HigherIsBad: breach when value goes above threshold (e.g. DatabaseFileSize)
                        WHEN c.[ThresholdDirection] = 'HigherIsBad'
                            THEN CASE
                                WHEN c.[CriticalThreshold] IS NOT NULL AND item.[NumericValue] >= c.[CriticalThreshold] THEN 'Critical'
                                WHEN c.[WarningThreshold]  IS NOT NULL AND item.[NumericValue] >= c.[WarningThreshold]  THEN 'Warning'
                                ELSE 'OK'
                            END
                        -- LowerIsBad: breach when value drops below threshold (e.g. DiskSpace free %)
                        WHEN c.[ThresholdDirection] = 'LowerIsBad'
                            THEN CASE
                                WHEN c.[CriticalThreshold] IS NOT NULL AND item.[NumericValue] <= c.[CriticalThreshold] THEN 'Critical'
                                WHEN c.[WarningThreshold]  IS NOT NULL AND item.[NumericValue] <= c.[WarningThreshold]  THEN 'Warning'
                                ELSE 'OK'
                            END
                        -- No direction set = OK
                        ELSE 'OK'
                    END
                FROM OPENJSON(@Payload, '$.results')
                WITH (
                    CheckName   NVARCHAR(100) '$.checkName',
                    CheckGroup  NVARCHAR(100) '$.checkGroup',
                    Items       NVARCHAR(MAX) '$.items' AS JSON
                ) AS result
                INNER JOIN [config].[CheckGroup] cg
                    ON cg.[GroupName] = result.[CheckGroup]
                INNER JOIN [config].[Check] c
                    ON c.[CheckName]    = result.[CheckName]
                    AND c.[CheckGroupID] = cg.[CheckGroupID]
                    AND c.[IsEnabled]    = 1
                CROSS APPLY OPENJSON(result.[Items])
                WITH (
                    Label        NVARCHAR(255)  '$.label',
                    NumericValue DECIMAL(18,2)  '$.numericValue',
                    Detail       NVARCHAR(1000) '$.detail'
                ) AS item
                LEFT JOIN [config].[StateValueMap] svm
                    ON svm.[ProfileID]   = c.[StateValueMapProfileID]
                    AND svm.[StateValue] = item.[Detail];
            END

            -- Mark as processed regardless of whether rows were inserted
            -- (unresolvable targets/checks are skipped silently)
            UPDATE [staging].[MonitoringRaw]
            SET    [IsProcessed] = 1,
                   [ProcessedAt] = SYSUTCDATETIME()
            WHERE  [StagingID] = @StagingID;

        END TRY
        BEGIN CATCH
            -- Mark as processed with error timestamp to prevent infinite reprocessing
            -- The raw payload is retained for manual investigation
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
