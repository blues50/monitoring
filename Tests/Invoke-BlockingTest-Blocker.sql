-- =============================================
-- Invoke-BlockingTest.sql
-- Purpose : Simulates a blocking chain to test
--           the BlockingChains monitoring check.
--
-- Instructions:
--   1. Open this script in SSMS Window 1 — run
--      it first. It starts a transaction and
--      holds a lock without committing.
--   2. Open Invoke-BlockingTest-Victim.sql in
--      SSMS Window 2 and run it. It will be
--      blocked by Window 1.
--   3. Wait for the agent to run (or execute
--      usp_ProcessMonitoringRaw manually).
--   4. Query monitoring.Result to confirm a
--      BlockingChains Warning/Critical result.
--   5. In Window 1, run ROLLBACK to release
--      the lock. The victim in Window 2 will
--      then complete.
-- =============================================

-- =============================================
-- Window 1 — Head Blocker
-- Run this first, then run the Victim script.
-- Run ROLLBACK here when the test is complete.
-- =============================================

USE [PulseOps];
GO

-- Create a test table if it doesn't exist
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'BlockingTest')
BEGIN
    CREATE TABLE dbo.BlockingTest (Id INT PRIMARY KEY, Val NVARCHAR(50));
    INSERT INTO dbo.BlockingTest VALUES (1, 'initial');
END
GO

BEGIN TRANSACTION;

    UPDATE dbo.BlockingTest
    SET    Val = 'locked'
    WHERE  Id  = 1;

    -- Do NOT commit or rollback yet.
    -- Run Invoke-BlockingTest-Victim.sql in a second window.
    -- When done testing, run: ROLLBACK
