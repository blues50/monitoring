-- =============================================
-- Schema : staging
-- Table  : MonitoringRaw
-- Purpose: Receives raw JSON payloads from the
--          IIS ingestion server. Rows are
--          processed by a stored procedure via
--          SQL Server Agent job. Raw payload is
--          retained after processing for audit
--          and reprocessing purposes.
-- =============================================

CREATE TABLE [staging].[MonitoringRaw] (
    [StagingID]    INT              NOT NULL IDENTITY(1,1),
    [ReceivedAt]   DATETIME2        NOT NULL CONSTRAINT [DF_MonitoringRaw_ReceivedAt] DEFAULT (SYSUTCDATETIME()),
    [TargetName]   NVARCHAR(255)    NOT NULL,
    [Tier]         NVARCHAR(10)     NOT NULL,
    [Payload]      NVARCHAR(MAX)    NOT NULL,
    [IsProcessed]  BIT              NOT NULL CONSTRAINT [DF_MonitoringRaw_IsProcessed] DEFAULT (0),
    [ProcessedAt]  DATETIME2        NULL,
    CONSTRAINT [PK_MonitoringRaw] PRIMARY KEY CLUSTERED ([StagingID])
);

CREATE INDEX [IX_MonitoringRaw_IsProcessed_ReceivedAt]
    ON [staging].[MonitoringRaw] ([IsProcessed], [ReceivedAt]);
