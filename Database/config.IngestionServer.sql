-- =============================================
-- Schema : config
-- Table  : IngestionServer
-- Purpose: Stores the ingestion servers that
--          agents post data to. Targets are
--          assigned to an ingestion server to
--          support geographic distribution.
-- =============================================

CREATE TABLE [config].[IngestionServer] (
    [IngestionServerID] INT            NOT NULL IDENTITY(1,1),
    [ServerName]        NVARCHAR(255)  NOT NULL,
    [BaseURL]           NVARCHAR(500)  NOT NULL,
    [IsActive]          BIT            NOT NULL CONSTRAINT [DF_IngestionServer_IsActive] DEFAULT (1),
    CONSTRAINT [PK_IngestionServer] PRIMARY KEY CLUSTERED ([IngestionServerID])
);
