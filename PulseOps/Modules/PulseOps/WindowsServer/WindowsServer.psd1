@{
    RootModule        = 'WindowsServer.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890'
    Author            = 'PulseOps'
    CompanyName       = ''
    Copyright         = ''
    Description       = 'PulseOps monitoring checks for Windows Server targets.'
    PowerShellVersion = '7.0'
    FunctionsToExport = @(
        'Get-DiskSpace'
        'Get-PendingReboot'
        'Get-CertificateExpiry'
        'Get-CpuUsage'
        'Get-AvailableMemory'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{}
    }
}
