@{
    RootModule        = 'Shared.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890'
    Author            = 'PulseOps'
    CompanyName       = ''
    Copyright         = ''
    Description       = 'PulseOps shared helper functions used across check modules.'
    PowerShellVersion = '7.0'
    FunctionsToExport = @(
        'Invoke-LocalSqlQuery'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{}
    }
}
