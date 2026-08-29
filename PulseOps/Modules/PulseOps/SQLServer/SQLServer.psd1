@{
    RootModule        = 'SQLServer.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = 'f9e8d7c6-b5a4-3210-fedc-ba9876543210'
    Author            = 'PulseOps'
    CompanyName       = ''
    Copyright         = ''
    Description       = 'PulseOps monitoring checks for SQL Server targets.'
    PowerShellVersion = '7.0'
    FunctionsToExport = @(
        'Get-SqlServerService'
        'Get-DatabaseFileSize'
        'Get-SqlCriticalErrors'
        'Get-PageLifeExpectancy'
        'Get-LastCheckDbAge'
        'Get-LogFileSpaceUsage'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{}
    }
}
