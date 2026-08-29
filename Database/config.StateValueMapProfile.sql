-- =============================================
-- Schema : config
-- Table  : StateValueMapProfile
-- Purpose: Named profiles of state value
--          mappings. Multiple checks can share
--          a single profile. For example, any
--          service-monitoring check can reference
--          the 'ServiceStatus' profile rather
--          than duplicating the same state
--          mappings for each check.
--
--          Checks reference a profile via the
--          StateValueMapProfileID column on
--          config.Check. Numeric checks and
--          checks with no state mapping leave
--          this column NULL.
-- =============================================

CREATE TABLE [config].[StateValueMapProfile] (
    [ProfileID]    INT            NOT NULL IDENTITY(1,1),
    [ProfileName]  NVARCHAR(100)  NOT NULL,
    [Description]  NVARCHAR(500)  NULL,
    CONSTRAINT [PK_StateValueMapProfile] PRIMARY KEY CLUSTERED ([ProfileID]),
    CONSTRAINT [UQ_StateValueMapProfile_ProfileName] UNIQUE ([ProfileName])
);
