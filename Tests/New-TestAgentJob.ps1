#Requires -Version 7.0
<#
.SYNOPSIS
    Creates and runs a SQL Agent test job that succeeds or fails
    based on the -ShouldFail switch. Used to verify the
    SqlAgentJobFailures monitoring check.

.PARAMETER InstanceName
    SQL Server instance to connect to. Defaults to local default instance.

.PARAMETER ShouldFail
    If specified, the job step will exit with code 1 (failure).
    Without this switch the job step exits with code 0 (success).

.EXAMPLE
    .\New-TestAgentJob.ps1 -InstanceName '.' -ShouldFail
    .\New-TestAgentJob.ps1 -InstanceName '.'
#>
param (
    [string]$InstanceName = '.',
    [switch]$ShouldFail
)

$jobName  = 'PulseOps_Test_Job'
$exitCode = if ($ShouldFail) { 1 } else { 0 }
$command  = "EXIT $exitCode"

$connectionString = "Server=$InstanceName;Database=msdb;Integrated Security=True;TrustServerCertificate=True;"
$connection       = [System.Data.SqlClient.SqlConnection]::new($connectionString)
$connection.Open()

try {
    # Drop the job if it already exists
    $drop = $connection.CreateCommand()
    $drop.CommandText = @"
IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = '$jobName')
    EXEC msdb.dbo.sp_delete_job @job_name = '$jobName', @delete_unused_schedule = 1;
"@
    $drop.ExecuteNonQuery() | Out-Null

    # Create the job, add a step, register on local server, and start it
    $create = $connection.CreateCommand()
    $create.CommandText = @"
EXEC msdb.dbo.sp_add_job
    @job_name    = '$jobName',
    @enabled     = 1,
    @description = 'PulseOps test job - used to verify SqlAgentJobFailures check.';

EXEC msdb.dbo.sp_add_jobstep
    @job_name          = '$jobName',
    @step_name         = 'Test Step',
    @subsystem         = 'CmdExec',
    @command           = '$command',
    @on_success_action = 1,
    @on_fail_action    = 2;

EXEC msdb.dbo.sp_add_jobserver
    @job_name    = '$jobName',
    @server_name = N'(local)';

EXEC msdb.dbo.sp_start_job @job_name = '$jobName';
"@
    $create.ExecuteNonQuery() | Out-Null

    $outcome = if ($ShouldFail) { 'FAIL' } else { 'SUCCESS' }
    Write-Host "Job '$jobName' created and started — will result in: $outcome"
    Write-Host "Wait ~10 seconds then run the agent or query monitoring.Result to see the outcome."
}
finally {
    $connection.Close()
    $connection.Dispose()
}
