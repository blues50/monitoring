#Requires -Version 7.0
<#
.SYNOPSIS
    PulseOps monitoring agent. Collects system health checks and submits
    results to the PulseOps ingestion server.

.PARAMETER Tier
    The frequency tier for this execution. Passed by the scheduled task.
    Valid values: 1min, 5min, 15min.

.PARAMETER Mode
    Execution mode.
    Production : retrieves config from ingestion server and POSTs results.
    Test       : uses a local mock config and writes JSON payload to file.
    Default    : Test

.PARAMETER OutputPath
    Path to write the JSON payload when running in Test mode.
    Default: agent script directory\output.json
#>
[CmdletBinding()]
param (
    [Parameter(Mandatory)]
    [ValidateSet('1min', '5min', '15min')]
    [string]$Tier,

    [Parameter()]
    [ValidateSet('Production', 'Test')]
    [string]$Mode = 'Test',

    [Parameter()]
    [string]$OutputPath = "$PSScriptRoot\output.json"
)

$Tier = $Tier.ToLower()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# =============================================
# Paths
# =============================================

$ModulesRoot  = Join-Path $PSScriptRoot '..\Modules\PulseOps'
$ConfigFile   = Join-Path $PSScriptRoot 'config.json'

# =============================================
# Load agent config (ingestion server URL)
# =============================================

function Get-AgentConfig {
    if (-not (Test-Path $ConfigFile)) {
        throw "Agent config file not found: $ConfigFile"
    }
    return Get-Content $ConfigFile -Raw | ConvertFrom-Json
}

# =============================================
# Retrieve check config from ingestion server
# =============================================

function Get-CheckConfig {
    param (
        [string]$BaseUrl,
        [string]$TargetName,
        [string]$Tier
    )

    $uri = "$BaseUrl/api/config?target=$TargetName&tier=$Tier"

    try {
        $response = Invoke-RestMethod -Uri $uri -Method Get -UseDefaultCredentials -ContentType 'application/json'
        return $response
    }
    catch {
        throw "Failed to retrieve check config from ingestion server: $_"
    }
}

# =============================================
# Mock config for Test mode
# =============================================

function Get-MockCheckConfig {
    param ([string]$Tier)

    $mockChecks = @{
        '1min'  = @(
            @{ checkName = 'SqlServerService'; checkGroup = 'SQLServer' }
        )
        '5min'  = @(
            @{ checkName = 'DiskSpace';            checkGroup = 'WindowsServer' }
            @{ checkName = 'CpuUsage';             checkGroup = 'WindowsServer' }
            @{ checkName = 'AvailableMemory';       checkGroup = 'WindowsServer' }
            @{ checkName = 'SqlServerService';     checkGroup = 'SQLServer' }
            @{ checkName = 'SqlAgentService';      checkGroup = 'SQLServer' }
            @{ checkName = 'DatabaseState';        checkGroup = 'SQLServer' }
            @{ checkName = 'SqlAgentJobFailures';  checkGroup = 'SQLServer' }
            @{ checkName = 'LongRunningQueries';   checkGroup = 'SQLServer' }
            @{ checkName = 'BlockingChains';       checkGroup = 'SQLServer' }
            @{ checkName = 'SqlCriticalErrors';    checkGroup = 'SQLServer' }
            @{ checkName = 'PageLifeExpectancy';   checkGroup = 'SQLServer' }
            @{ checkName = 'AgReplicaSyncState';       checkGroup = 'SqlAlwaysOn' }
            @{ checkName = 'AgReplicaConnectionState';  checkGroup = 'SqlAlwaysOn' }
            @{ checkName = 'AgReplicaRole';              checkGroup = 'SqlAlwaysOn' }
            @{ checkName = 'AgDatabaseJoinState';        checkGroup = 'SqlAlwaysOn' }
            @{ checkName = 'AgEstimatedDataLoss';         checkGroup = 'SqlAlwaysOn' }
            @{ checkName = 'AgEstimatedRecoveryTime';      checkGroup = 'SqlAlwaysOn' }
            @{ checkName = 'ClusterService';              checkGroup = 'WSFC' }
            @{ checkName = 'ClusterNodeState';             checkGroup = 'WSFC' }
            @{ checkName = 'ClusterGroupState';            checkGroup = 'WSFC' }
            @{ checkName = 'ClusterResourceState';         checkGroup = 'WSFC' }
            @{ checkName = 'ClusterSharedVolumeState';     checkGroup = 'WSFC' }
            @{ checkName = 'ClusterNetworkState';          checkGroup = 'WSFC' }
        )
        '15min' = @(
            @{ checkName = 'PendingReboot';        checkGroup = 'WindowsServer' }
            @{ checkName = 'CertificateExpiry';    checkGroup = 'WindowsServer' }
            @{ checkName = 'DatabaseFileSize';   checkGroup = 'SQLServer' }
            @{ checkName = 'LastFullBackupAge';  checkGroup = 'SQLServer' }
            @{ checkName = 'LastDiffBackupAge';  checkGroup = 'SQLServer' }
            @{ checkName = 'LastLogBackupAge';   checkGroup = 'SQLServer' }
            @{ checkName = 'TempDbUsage';        checkGroup = 'SQLServer' }
            @{ checkName = 'LastCheckDbAge';      checkGroup = 'SQLServer' }
            @{ checkName = 'LogFileSpaceUsage';    checkGroup = 'SQLServer' }
        )
    }

    return [PSCustomObject]@{
        targetName = $env:COMPUTERNAME
        tier       = $Tier
        checks     = $mockChecks[$Tier] | ForEach-Object { [PSCustomObject]$_ }
    }
}

# =============================================
# Import required modules based on check groups
# =============================================

function Import-CheckModules {
    param ([array]$Checks)

    $groups = $Checks | Select-Object -ExpandProperty checkGroup -Unique

    foreach ($group in $groups) {
        $modulePath = Join-Path $ModulesRoot "$group\$group.psm1"
        if (-not (Test-Path $modulePath)) {
            throw "Module not found for check group '$group': $modulePath"
        }
        Import-Module $modulePath -Force
    }
}

# =============================================
# Invoke a check function by name
# =============================================

function Invoke-Check {
    param (
        [string]$CheckName,
        [hashtable]$CheckParams = @{}
    )

    $functionName = "Get-$CheckName"

    if (-not (Get-Command $functionName -ErrorAction SilentlyContinue)) {
        throw "Check function not found: $functionName"
    }

    return & $functionName @CheckParams
}

# =============================================
# Submit results to ingestion server with retry
# =============================================

function Submit-Results {
    param (
        [string]$BaseUrl,
        [string]$Payload
    )

    $uri = "$BaseUrl/api/results"
    $attempts = 0
    $maxAttempts = 2

    while ($attempts -lt $maxAttempts) {
        $attempts++
        try {
            Invoke-RestMethod -Uri $uri -Method Post -Body $Payload -UseDefaultCredentials -ContentType 'application/json' | Out-Null
            return
        }
        catch {
            if ($attempts -lt $maxAttempts) {
                Start-Sleep -Seconds 5
            }
            else {
                Write-Warning "PulseOps: Failed to submit results after $maxAttempts attempt(s). Results discarded."
            }
        }
    }
}

# =============================================
# Main execution
# =============================================

$targetName      = $env:COMPUTERNAME
$sqlInstanceName = '.'
$results         = [System.Collections.Generic.List[hashtable]]::new()

try {
    # Always read sqlInstanceName from config.json — it is a local machine setting
    if (Test-Path $ConfigFile) {
        $agentConfig     = Get-AgentConfig
        $sqlInstanceName = if ($agentConfig.sqlInstanceName) { $agentConfig.sqlInstanceName } else { '.' }
    }

    # Retrieve check configuration
    if ($Mode -eq 'Production') {
        $checkConfig = Get-CheckConfig -BaseUrl $agentConfig.ingestionServerUrl -TargetName $targetName -Tier $Tier
    }
    else {
        $checkConfig = Get-MockCheckConfig -Tier $Tier
    }

    # Import required modules
    Import-CheckModules -Checks $checkConfig.checks

    # Execute each check
    foreach ($check in $checkConfig.checks) {
        try {
            $checkParams = @{}
            if ($check.checkGroup -eq 'SQLServer') {
                $funcParams = (Get-Command "Get-$($check.checkName)").Parameters
                if ($funcParams.ContainsKey('InstanceName')) {
                    $checkParams['InstanceName'] = $sqlInstanceName
                }
            }
            $items = Invoke-Check -CheckName $check.checkName -CheckParams $checkParams

            $results.Add(@{
                checkName  = $check.checkName
                checkGroup = $check.checkGroup
                items      = @($items)
            })
        }
        catch {
            # Check execution failure is recorded as a Failed result — not retried
            $results.Add(@{
                checkName  = $check.checkName
                checkGroup = $check.checkGroup
                items      = @(
                    @{
                        label        = $check.checkName
                        numericValue = $null
                        detail       = "Check execution failed: $_"
                    }
                )
            })
        }
    }

    # Build payload
    $payload = @{
        targetName     = $targetName
        collectionTime = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
        tier           = $Tier
        results        = $results
    } | ConvertTo-Json -Depth 5

    # Submit or write to file
    if ($Mode -eq 'Production') {
        Submit-Results -BaseUrl $agentConfig.ingestionServerUrl -Payload $payload
    }
    else {
        $payload | Out-File -FilePath $OutputPath -Encoding utf8 -Force
        Write-Host "PulseOps [Test]: Payload written to $OutputPath"
    }
}
catch {
    Write-Error "PulseOps: Agent execution failed: $_"
    exit 1
}
