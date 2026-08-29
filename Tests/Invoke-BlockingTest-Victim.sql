-- =============================================
-- Invoke-BlockingTest-Victim.sql
-- Purpose : Attempts to access the row locked
--           by Invoke-BlockingTest-Blocker.sql.
--           This session will block until the
--           blocker session commits or rolls back.
--
-- Run AFTER Invoke-BlockingTest-Blocker.sql
-- is already holding its open transaction.
-- =============================================

-- =============================================
-- Window 2 — Blocked Victim
-- This query will hang until Window 1 releases
-- its transaction (ROLLBACK or COMMIT).
-- =============================================

USE [PulseOps];
GO

UPDATE dbo.BlockingTest
SET    Val = 'victim update'
WHERE  Id  = 1;

-- This session will sit blocked here.
-- The BlockingChains check will detect it
-- on the next agent run.
