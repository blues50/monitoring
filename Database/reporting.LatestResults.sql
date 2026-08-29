-- =============================================
-- Query   : Latest Results per Target
-- Purpose : Returns the most recent result for
--           every check assigned to each target,
--           across all frequency tiers (5min,
--           10min, 15min). Excludes disabled
--           targets and checks.
--
-- Filter  : Uncomment the WHERE clause at the
--           bottom to restrict to a single target.
-- =============================================

WITH RankedResults AS (
    SELECT
        r.[ResultID],
        r.[TargetID],
        r.[CheckID],
        r.[CollectionTime],
        r.[Label],
        r.[NumericValue],
        r.[Detail],
        r.[Status],
        ROW_NUMBER() OVER (
            PARTITION BY r.[TargetID], r.[CheckID]
            ORDER BY r.[CollectionTime] DESC
        ) AS [RowNum]
    FROM [monitoring].[Result] AS r
)
SELECT
    t.[TargetName],
    cg.[GroupName]          AS [CheckGroup],
    c.[CheckName],
    c.[FrequencyTier],
    rr.[Label],
    rr.[NumericValue],
    rr.[Detail],
    rr.[Status],
    rr.[CollectionTime]     AS [LastCollected]
FROM RankedResults AS rr
INNER JOIN [config].[Target]        AS t   ON t.[TargetID]   = rr.[TargetID]
INNER JOIN [config].[Check]         AS c   ON c.[CheckID]    = rr.[CheckID]
INNER JOIN [config].[CheckGroup]    AS cg  ON cg.[CheckGroupID] = c.[CheckGroupID]
WHERE rr.[RowNum]   = 1
  AND t.[IsEnabled] = 1
  AND c.[IsEnabled] = 1
  -- AND t.[TargetName] = 'YOUR_TARGET_NAME'   -- uncomment to filter to a single target
ORDER BY
    t.[TargetName],
    c.[FrequencyTier],
    cg.[GroupName],
    c.[CheckName];
