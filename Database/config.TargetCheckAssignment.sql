-- =============================================
-- Schema : config
-- Table  : TargetCheckAssignment
-- Purpose: Assigns checks to specific targets.
--          Controls which checks run on which
--          target without requiring code changes.
--          Optional threshold overrides allow
--          per-target thresholds. If override
--          columns are NULL the defaults from
--          config.Check are used.
-- =============================================

CREATE TABLE [config].[TargetCheckAssignment] (
    [AssignmentID]              INT            NOT NULL IDENTITY(1,1),
    [TargetID]                  INT            NOT NULL,
    [CheckID]                   INT            NOT NULL,
    [IsEnabled]                 BIT            NOT NULL CONSTRAINT [DF_TargetCheckAssignment_IsEnabled] DEFAULT (1),
    [WarningThresholdOverride]  DECIMAL(18,2)  NULL,
    [CriticalThresholdOverride] DECIMAL(18,2)  NULL,
    CONSTRAINT [PK_TargetCheckAssignment] PRIMARY KEY CLUSTERED ([AssignmentID]),
    CONSTRAINT [FK_TargetCheckAssignment_Target] FOREIGN KEY ([TargetID])
        REFERENCES [config].[Target] ([TargetID]),
    CONSTRAINT [FK_TargetCheckAssignment_Check] FOREIGN KEY ([CheckID])
        REFERENCES [config].[Check] ([CheckID]),
    CONSTRAINT [UQ_TargetCheckAssignment] UNIQUE ([TargetID], [CheckID])
);
