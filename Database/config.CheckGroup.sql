-- =============================================
-- Schema : config
-- Table  : CheckGroup
-- Purpose: Groups related checks by technology
--          e.g. WindowsServer, SQLServer.
--          New technology groups are added here
--          as the catalogue expands.
-- =============================================

CREATE TABLE [config].[CheckGroup] (
    [CheckGroupID]  INT            NOT NULL IDENTITY(1,1),
    [GroupName]     NVARCHAR(100)  NOT NULL,
    [Description]   NVARCHAR(500)  NULL,
    CONSTRAINT [PK_CheckGroup] PRIMARY KEY CLUSTERED ([CheckGroupID])
);
