#Requires -Version 7.0
<#
.SYNOPSIS
    PulseOps Shared module.
    Provides private helper functions shared across PulseOps check modules.
#>

Set-StrictMode -Version Latest

# =============================================
# Invoke a SQL query against the local SQL
# Server instance using Windows Authentication.
# Uses System.Data.SqlClient — no external
# module dependency required.
# =============================================

function Invoke-LocalSqlQuery {
    param (
        [string]$Query,
        [string]$InstanceName = '.'
    )

    $connectionString = "Server=$InstanceName;Database=master;Integrated Security=True;TrustServerCertificate=True;"
    $connection       = [System.Data.SqlClient.SqlConnection]::new($connectionString)

    try {
        $connection.Open()
        $command = $connection.CreateCommand()
        $command.CommandText = $Query
        $command.CommandTimeout = 30

        $adapter   = [System.Data.SqlClient.SqlDataAdapter]::new($command)
        $dataTable = [System.Data.DataTable]::new()
        $adapter.Fill($dataTable) | Out-Null

        return ,$dataTable
    }
    finally {
        $connection.Close()
        $connection.Dispose()
    }
}

Export-ModuleMember -Function 'Invoke-LocalSqlQuery'
