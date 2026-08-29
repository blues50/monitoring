-- =============================================
-- Schema : config
-- Table  : Target
-- Purpose: Stores all monitored target systems.
--          Each target is assigned to an
--          ingestion server and has an OS type
--          to support future Linux expansion.
-- =============================================

CREATE TABLE [config].[Target] (
    [TargetID]          INT            NOT NULL IDENTITY(1,1),
    [TargetName]        NVARCHAR(255)  NOT NULL,
    [IngestionServerID] INT            NOT NULL,
    [OSType]            NVARCHAR(50)   NOT NULL,
    [IsEnabled]         BIT            NOT NULL CONSTRAINT [DF_Target_IsEnabled] DEFAULT (1),
    [Description]       NVARCHAR(500)  NULL,
    CONSTRAINT [PK_Target] PRIMARY KEY CLUSTERED ([TargetID]),
    CONSTRAINT [FK_Target_IngestionServer] FOREIGN KEY ([IngestionServerID])
        REFERENCES [config].[IngestionServer] ([IngestionServerID])
);
