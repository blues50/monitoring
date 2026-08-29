# PulseOps — Target Onboarding

Step-by-step process for onboarding a new monitored target into PulseOps.

---

## Target Details

| Field | Value |
|---|---|
| Target Name (must match `$env:COMPUTERNAME`) | `<TARGET_NAME>` |
| OS Type | `WindowsServer` |
| Description | `<DESCRIPTION>` |
| Has SQL Server | Yes / No |
| Ingestion Server | `<INGESTION_SERVER_NAME>` |

---

## Step 1 — Deploy the Database (First Time Only)

If the PulseOps database has not yet been created on the SQL Server, run `Deploy.sql` against the SQL instance:

```
sqlcmd -S <SQL_INSTANCE> -i Database\Deploy.sql
```

Skip this step if the database already exists.

---

## Step 2 — Insert Seed Data (First Time Only)

If the check catalogue has not yet been seeded, run `Seed.sql` against the PulseOps database:

```
sqlcmd -S <SQL_INSTANCE> -d PulseOps -i Database\Seed.sql
```

Then register the ingestion server if it has not already been added:

```sql
USE [PulseOps];

EXEC [config].[usp_AddIngestionServer]
    @ServerName = '<INGESTION_SERVER_NAME>',
    @BaseURL    = 'https://<INGESTION_SERVER_FQDN>';
```

Skip this step if the database has already been seeded.

---

## Step 3 — Insert the Target

```sql
USE [PulseOps];

EXEC config.usp_AddTarget
    @TargetName          = '<TARGET_NAME>',
    @IngestionServerName = '<INGESTION_SERVER_NAME>',
    @OSType              = 'WindowsServer',
    @Description         = '<DESCRIPTION>';
```

---

## Step 4 — Assign Checks to the Target

```sql
USE [PulseOps];

EXEC [config].[usp_AssignChecksToTarget]
    @TargetName           = '<TARGET_NAME>',
    @IncludeWindowsServer = 1,  -- Set to 1 if the target is a Windows Server
    @IncludeSql           = 0,  -- Set to 1 if the target has SQL Server installed
    @IncludeSqlAlwaysOn   = 0,  -- Set to 1 if the target is an AG replica
    @IncludeWsfc          = 0;  -- Set to 1 if the target is a WSFC node
```

> **Note:** `usp_AssignChecksToTarget` only inserts assignments that do not already exist — it will not duplicate them. If new checks are added to an existing group after a target has already been assigned, re-run this procedure for that target to pick up the new checks.

---

## Step 5 — Install the Agent on the Target

1. Copy the `PulseOps\` folder to the target machine (e.g. `C:\PulseOps\`)
2. Edit `C:\PulseOps\Agent\config.json`:
   - Set `ingestionServerUrl` to the ingestion server HTTPS URL
   - Set `sqlInstanceName` to `.` for default instance, or `.\INSTANCENAME` for named instance
3. Remove the `//` comments from `config.json` before saving — they are not valid JSON

---

## Step 6 — Create Scheduled Tasks on the Target

Run the following from an elevated PowerShell prompt on the target. Adjust the path and service account to match your environment.

**Using a Group Managed Service Account (gMSA) — recommended:**

```powershell
$agentPath = 'C:\PulseOps\Agent\PulseOps.ps1'
$pwsh      = 'C:\Program Files\PowerShell\7\pwsh.exe'
$gMSA      = 'DOD\svc-pulseops$'   # gMSA — no password required, include the trailing $

# 1-minute tier
$action    = New-ScheduledTaskAction -Execute $pwsh -Argument "-NonInteractive -File `"$agentPath`" -Tier 1min -Mode Production"
$trigger   = New-ScheduledTaskTrigger -RepetitionInterval (New-TimeSpan -Minutes 1) -Once -At (Get-Date)
$principal = New-ScheduledTaskPrincipal -UserId $gMSA -LogonType Password -RunLevel Highest
Register-ScheduledTask -TaskName 'PulseOps-1min' -Action $action -Trigger $trigger -Principal $principal

# 5-minute tier
$action    = New-ScheduledTaskAction -Execute $pwsh -Argument "-NonInteractive -File `"$agentPath`" -Tier 5min -Mode Production"
$trigger   = New-ScheduledTaskTrigger -RepetitionInterval (New-TimeSpan -Minutes 5) -Once -At (Get-Date)
$principal = New-ScheduledTaskPrincipal -UserId $gMSA -LogonType Password -RunLevel Highest
Register-ScheduledTask -TaskName 'PulseOps-5min' -Action $action -Trigger $trigger -Principal $principal

# 15-minute tier
$action    = New-ScheduledTaskAction -Execute $pwsh -Argument "-NonInteractive -File `"$agentPath`" -Tier 15min -Mode Production"
$trigger   = New-ScheduledTaskTrigger -RepetitionInterval (New-TimeSpan -Minutes 15) -Once -At (Get-Date)
$principal = New-ScheduledTaskPrincipal -UserId $gMSA -LogonType Password -RunLevel Highest
Register-ScheduledTask -TaskName 'PulseOps-15min' -Action $action -Trigger $trigger -Principal $principal
```

> **Note:** For a gMSA, use `-LogonType Password` — this tells the Task Scheduler to use the service account's managed password. No password parameter is required or accepted. The gMSA must be installed on the target machine before use:
> ```powershell
> Install-ADServiceAccount -Identity 'svc-pulseops$'
> Test-ADServiceAccount -Identity 'svc-pulseops$'
> ```

**Alternatively, using SYSTEM (no domain credential delegation):**

```powershell
$agentPath = 'C:\PulseOps\Agent\PulseOps.ps1'
$pwsh      = 'C:\Program Files\PowerShell\7\pwsh.exe'

# 1-minute tier
$action  = New-ScheduledTaskAction -Execute $pwsh -Argument "-NonInteractive -File `"$agentPath`" -Tier 1min -Mode Production"
$trigger = New-ScheduledTaskTrigger -RepetitionInterval (New-TimeSpan -Minutes 1) -Once -At (Get-Date)
Register-ScheduledTask -TaskName 'PulseOps-1min' -Action $action -Trigger $trigger -RunLevel Highest -User 'SYSTEM'

# 5-minute tier
$action  = New-ScheduledTaskAction -Execute $pwsh -Argument "-NonInteractive -File `"$agentPath`" -Tier 5min -Mode Production"
$trigger = New-ScheduledTaskTrigger -RepetitionInterval (New-TimeSpan -Minutes 5) -Once -At (Get-Date)
Register-ScheduledTask -TaskName 'PulseOps-5min' -Action $action -Trigger $trigger -RunLevel Highest -User 'SYSTEM'

# 15-minute tier
$action  = New-ScheduledTaskAction -Execute $pwsh -Argument "-NonInteractive -File `"$agentPath`" -Tier 15min -Mode Production"
$trigger = New-ScheduledTaskTrigger -RepetitionInterval (New-TimeSpan -Minutes 15) -Once -At (Get-Date)
Register-ScheduledTask -TaskName 'PulseOps-15min' -Action $action -Trigger $trigger -RunLevel Highest -User 'SYSTEM'
```

> **Permissions required for the task account:**
> The account running the scheduled tasks must have access to every resource that the assigned checks will query. Ensure the account has sufficient permissions for each check group enabled in Step 4. For example, service state checks require local administrator rights; cluster checks require membership in the local cluster; SQL checks require appropriate SQL Server permissions.
>
> `SYSTEM` has local administrator rights but cannot authenticate to remote resources over the network using Windows credentials. A gMSA is recommended when the ingestion server requires Windows Authentication.

---

## Step 7 — Verify

1. Confirm the ingestion server is reachable and returning the correct check config for the target:
   ```powershell
   Invoke-RestMethod -Uri "https://<INGESTION_SERVER_FQDN>/api/config?target=<TARGET_NAME>&tier=5min" -Method Get -UseDefaultCredentials
   ```
   Expected: a JSON response with a populated `checks` array. An empty array means checks were not assigned (Step 4). A 401 means the machine account lacks access to the IIS site. A 500 means the IIS app pool account lacks permissions to the PulseOps database.

2. Manually run the agent in Test mode to confirm checks execute without errors:
   ```powershell
   & 'C:\PulseOps\Agent\PulseOps.ps1' -Tier 5min -Mode Test
   ```
3. Review the output JSON written to `output.json` in the agent folder
4. Switch to Production mode and run once manually:
   ```powershell
   & 'C:\PulseOps\Agent\PulseOps.ps1' -Tier 5min -Mode Production
   ```
5. Confirm a row appears in `staging.MonitoringRaw` on the SQL Server:
   ```sql
   SELECT TOP 1 * FROM staging.MonitoringRaw ORDER BY ReceivedAt DESC;
   ```

---

## Offboarding

To disable a target without removing it:

```sql
USE [PulseOps];
UPDATE config.Target SET IsEnabled = 0 WHERE TargetName = '<TARGET_NAME>';
```

The agent will still run on the target but the ingestion server will return an empty check list, so no results will be submitted.
