-- =============================================
-- Schema : config
-- Table  : Check
-- Purpose: The check catalogue. Defines all
--          available monitoring checks, their
--          frequency tier, and default
--          thresholds. Thresholds are applied
--          server-side during JSON parsing.
--          Agents never receive threshold data.
--          ThresholdDirection controls how
--          numeric values are compared:
--            HigherIsBad : breach when value >= threshold (e.g. DatabaseFileSize)
--            LowerIsBad  : breach when value <= threshold (e.g. DiskSpace free %)
--          State-based checks have no thresholds. Their Detail strings are
--          mapped to result statuses via config.StateValueMap.
-- =============================================

CREATE TABLE [config].[Check] (
    [CheckID]                   INT            NOT NULL IDENTITY(1,1),
    [CheckGroupID]              INT            NOT NULL,
    [CheckName]                 NVARCHAR(100)  NOT NULL,
    [FrequencyTier]             NVARCHAR(10)   NOT NULL,
    [ThresholdDirection]        NVARCHAR(20)   NULL,
    [WarningThreshold]          DECIMAL(18,2)  NULL,
    [CriticalThreshold]         DECIMAL(18,2)  NULL,
    [StateValueMapProfileID]    INT            NULL,
    [IsEnabled]                 BIT            NOT NULL CONSTRAINT [DF_Check_IsEnabled] DEFAULT (1),
    [Description]               NVARCHAR(500)  NULL,
    CONSTRAINT [PK_Check] PRIMARY KEY CLUSTERED ([CheckID]),
    CONSTRAINT [FK_Check_CheckGroup] FOREIGN KEY ([CheckGroupID])
        REFERENCES [config].[CheckGroup] ([CheckGroupID]),
    CONSTRAINT [FK_Check_StateValueMapProfile] FOREIGN KEY ([StateValueMapProfileID])
        REFERENCES [config].[StateValueMapProfile] ([ProfileID]),
    CONSTRAINT [CK_Check_ThresholdDirection] CHECK (
        [ThresholdDirection] IS NULL OR
        [ThresholdDirection] IN ('HigherIsBad', 'LowerIsBad')
    )
);
