-- =============================================
-- Invoke-InfiniteQuery.sql
-- Purpose : Runs an infinite loop to simulate
--           a long-running query.
-- Usage   : Execute in SSMS. Press Stop (Alt+Break)
--           or close the query window to cancel.
-- =============================================

WHILE 1 = 1
BEGIN
    -- Busy-wait: cross join generates rows to keep the CPU active
    SELECT TOP 1 NULL
    FROM sys.objects a
    CROSS JOIN sys.objects b
    CROSS JOIN sys.objects c;
END
