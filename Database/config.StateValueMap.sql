-- =============================================
-- Schema : config
-- Table  : StateValueMap
-- Purpose: Maps state value strings to result
--          statuses, grouped by profile.
--          Multiple checks can share a single
--          profile (e.g. all service checks
--          share the 'ServiceStatus' profile).
--
--          Checks reference a profile via the
--          StateValueMapProfileID column on
--          config.Check.
--
--          When the processing proc evaluates
--          a state-based check result, it joins
--          through config.Check.StateValueMapProfileID
--          to find the matching StateValue row.
--
--          Rows with no matching StateValue
--          surface as 'Failed' in monitoring.Result.
-- =============================================

CREATE TABLE [config].[StateValueMap] (
    [StateValueMapID]  INT            NOT NULL IDENTITY(1,1),
    [ProfileID]        INT            NOT NULL,
    [StateValue]       NVARCHAR(255)  NOT NULL,
    [ResultStatus]     NVARCHAR(20)   NOT NULL,
    CONSTRAINT [PK_StateValueMap] PRIMARY KEY CLUSTERED ([StateValueMapID]),
    CONSTRAINT [FK_StateValueMap_Profile] FOREIGN KEY ([ProfileID])
        REFERENCES [config].[StateValueMapProfile] ([ProfileID]),
    CONSTRAINT [UQ_StateValueMap_ProfileID_StateValue] UNIQUE ([ProfileID], [StateValue]),
    CONSTRAINT [CK_StateValueMap_ResultStatus] CHECK (
        [ResultStatus] IN ('OK', 'Warning', 'Critical', 'Failed')
    )
);

