-- =============================================
-- Schema : monitoring
-- Table  : Result
-- Purpose: Parsed monitoring results populated
--          by the stored procedure from
--          staging.MonitoringRaw. One row per
--          check item per collection. Status is
--          calculated server-side by comparing
--          NumericValue against thresholds in
--          config.Check or
--          config.TargetCheckAssignment.
-- =============================================

CREATE TABLE [monitoring].[Result] (
    [ResultID]        BIGINT         NOT NULL IDENTITY(1,1),
    [StagingID]       INT            NOT NULL,
    [TargetID]        INT            NOT NULL,
    [CheckID]         INT            NOT NULL,
    [CollectionTime]  DATETIME2      NOT NULL,
    [Label]           NVARCHAR(255)  NOT NULL,
    [NumericValue]    DECIMAL(18,2)  NULL,
    [Detail]          NVARCHAR(MAX)  NULL,
    [Status]          NVARCHAR(20)   NOT NULL,
    CONSTRAINT [PK_Result] PRIMARY KEY CLUSTERED ([ResultID]),
    CONSTRAINT [FK_Result_MonitoringRaw] FOREIGN KEY ([StagingID])
        REFERENCES [staging].[MonitoringRaw] ([StagingID]),
    CONSTRAINT [FK_Result_Target] FOREIGN KEY ([TargetID])
        REFERENCES [config].[Target] ([TargetID]),
    CONSTRAINT [FK_Result_Check] FOREIGN KEY ([CheckID])
        REFERENCES [config].[Check] ([CheckID]),
    CONSTRAINT [CK_Result_Status] CHECK ([Status] IN ('OK', 'Warning', 'Critical', 'Failed'))
);

CREATE INDEX [IX_Result_TargetID_CollectionTime]
    ON [monitoring].[Result] ([TargetID], [CollectionTime] DESC);

CREATE INDEX [IX_Result_CheckID_CollectionTime]
    ON [monitoring].[Result] ([CheckID], [CollectionTime] DESC);
