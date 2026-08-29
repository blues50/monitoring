@{
    RootModule        = 'SqlAlwaysOn.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = 'c3d4e5f6-a7b8-9012-cdef-345678901234'
    Author            = 'PulseOps'
    CompanyName       = ''
    Copyright         = ''
    Description       = 'PulseOps monitoring checks for SQL Server AlwaysOn Availability Group targets.'
    PowerShellVersion = '7.0'
    FunctionsToExport = @(
        'Get-AgReplicaSyncState'
        'Get-AgReplicaConnectionState'
        'Get-AgReplicaRole'
        'Get-AgDatabaseJoinState'
        'Get-AgEstimatedDataLoss'
        'Get-AgEstimatedRecoveryTime'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{}
    }
}
