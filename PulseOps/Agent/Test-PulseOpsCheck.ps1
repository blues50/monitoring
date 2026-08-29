#Requires -Version 7.0
<#
.SYNOPSIS
    PulseOps diagnostic tool. Runs a single monitoring check locally and
    writes the result to a file. Used by administrators to validate that
    a specific check is working correctly on a target.

.PARAMETER CheckName
    The name of the check to run. Must match a function in the module
    (e.g. DiskSpace maps to Get-DiskSpace).

.PARAMETER CheckGroup
    The module group the check belongs to (e.g. WindowsServer, SQLServer).

.PARAMETER OutputPath
    Path to write the JSON result file.
    Default: agent script directory\test-output.json

.EXAMPLE
    .\Test-PulseOpsCheck.ps1 -CheckName DiskSpace -CheckGroup WindowsServer

.EXAMPLE
    .\Test-PulseOpsCheck.ps1 -CheckName SqlServerService -CheckGroup SQLServer -OutputPath C:\PulseTest\result.json
#>
[CmdletBinding()]
param (
    [Parameter(Mandatory)]
    [string]$CheckName,

    [Parameter(Mandatory)]
    [ValidateSet('WindowsServer', 'SQLServer', 'SqlAlwaysOn', 'WSFC')]
    [string]$CheckGroup,

    [Parameter()]
    [string]$SqlInstanceName = '.',

    [Parameter()]
    [string]$OutputPath = "$PSScriptRoot\test-output.json"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ModulesRoot = Join-Path $PSScriptRoot '..\Modules\PulseOps'
$modulePath  = Join-Path $ModulesRoot "$CheckGroup\$CheckGroup.psm1"

if (-not (Test-Path $modulePath)) {
    Write-Error "Module not found for check group '$CheckGroup': $modulePath"
    exit 1
}

Import-Module $modulePath -Force

$functionName = "Get-$CheckName"

if (-not (Get-Command $functionName -ErrorAction SilentlyContinue)) {
    Write-Error "Check function not found: $functionName. Verify the CheckName is correct and the module is up to date."
    exit 1
}

Write-Host "PulseOps Diagnostic: Running $functionName on $($env:COMPUTERNAME)..."

try {
    $checkParams = @{}
    $funcParams  = (Get-Command $functionName).Parameters
    if ($funcParams.ContainsKey('InstanceName')) {
        $checkParams['InstanceName'] = $SqlInstanceName
    }
    $items = & $functionName @checkParams

    $result = @{
        targetName     = $env:COMPUTERNAME
        collectionTime = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
        checkName      = $CheckName
        checkGroup     = $CheckGroup
        items          = @($items)
    } | ConvertTo-Json -Depth 5

    $result | Out-File -FilePath $OutputPath -Encoding utf8 -Force
    Write-Host "PulseOps Diagnostic: Result written to $OutputPath"
    Write-Host ""
    Write-Host $result
}
catch {
    Write-Error "PulseOps Diagnostic: Check execution failed: $_"
    exit 1
}
