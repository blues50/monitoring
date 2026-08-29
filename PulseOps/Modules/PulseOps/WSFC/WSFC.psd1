@{
    RootModule        = 'WSFC.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = 'd4e5f6a7-b8c9-0123-def0-456789012345'
    Author            = 'PulseOps'
    CompanyName       = ''
    Copyright         = ''
    Description       = 'PulseOps monitoring checks for Windows Server Failover Cluster nodes.'
    PowerShellVersion = '7.0'
    FunctionsToExport = @(
        'Get-ClusterService'
        'Get-ClusterNodeState'
        'Get-ClusterGroupState'
        'Get-ClusterResourceState'
        'Get-ClusterSharedVolumeState'
        'Get-ClusterNetworkState'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{}
    }
}
