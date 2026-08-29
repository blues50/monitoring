# PulseOps — Adding a New Check

High-level steps for introducing a new monitoring check into the PulseOps pipeline from design through to live data.

---

## Step 1 — Define the Check in CheckCatalogue.md

Add a row to the appropriate table in `CheckCatalogue.md` before writing any code.

- Assign a `CheckName` (PascalCase, no spaces — this must match the PowerShell function suffix)
- Decide the check type:
  - **Numeric** — returns a `numericValue`; evaluated against Warning/Critical thresholds
  - **State-based** — returns a `detail` string; evaluated by lookup against `config.StateValueMap` via a profile
- Choose a frequency tier (`1min`, `5min`, `15min`)
- Define the payload fields (`label`, `numericValue`, `detail`, plus any check-specific extras)

---

## Step 2 — Register the Check in SQL Server

### 2a — Register the check

```sql
-- Numeric check
EXEC [config].[usp_AddCheck]
    @GroupName          = 'SQLServer',      -- check group name
    @CheckName          = 'YourCheckName',
    @FrequencyTier      = '15min',
    @ThresholdDirection = 'HigherIsBad',    -- or 'LowerIsBad'
    @WarningThreshold   = 80,
    @CriticalThreshold  = 90;

-- State-based check
EXEC [config].[usp_AddCheck]
    @GroupName                = 'SQLServer',
    @CheckName                = 'YourCheckName',
    @FrequencyTier            = '5min',
    @StateValueMapProfileName = 'YourProfileName';  -- see 2b
```

### 2b — State-based checks: create or reuse a StateValueMapProfile

A **profile** is a named set of state-to-status mappings. Multiple checks can share the same profile (e.g. all service checks share `ServiceStatus`).

**If an existing profile already covers the states your check returns, reference it directly in `@StateValueMapProfileName` above — no further action needed.**

If you need a new profile:

```sql
-- Create the profile
EXEC [config].[usp_AddStateValueMapProfile]
    @ProfileName = 'YourProfileName',
    @Description = 'Describe what states this profile covers.';

-- Add one row per possible detail string the agent can return
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'YourProfileName', @StateValue = 'Expected ok string',   @ResultStatus = 'OK';
EXEC [config].[usp_AddStateValueMap] @ProfileName = 'YourProfileName', @StateValue = 'Something is wrong',   @ResultStatus = 'Warning';  -- or 'Critical'
```

Any `detail` value with no matching row in the profile will surface as `Failed` in `monitoring.Result`.

> **Existing profiles:**
> | Profile | Used by |
> |---|---|
> | `ServiceStatus` | `SqlServerService`, `SqlAgentService`, any future service checks |
> | `PendingReboot` | `PendingReboot` |
> | `DatabaseState` | `DatabaseState` |
> | `AgReplicaSyncState` | `AgReplicaSyncState` |
> | `AgReplicaConnectionState` | `AgReplicaConnectionState` |
> | `AgReplicaRole` | `AgReplicaRole` |
> | `AgDatabaseJoinState` | `AgDatabaseJoinState` |

---

## Step 3 — Assign the Check to Targets

Adding a new check to an existing group does **not** automatically assign it to targets that are already onboarded. `usp_AssignChecksToTarget` must be re-run for every existing target that should receive the new check.

> **This is required every time a new check is added to an existing group.** Newly onboarded targets will pick it up naturally as part of their onboarding, but existing targets will not receive the assignment until this step is done.

```sql
EXEC [config].[usp_AssignChecksToTarget]
    @TargetName           = 'SERVERNAME',
    @IncludeWindowsServer = 1,   -- set relevant group flags
    @IncludeSql           = 1,
    @IncludeSqlAlwaysOn   = 0,
    @IncludeWsfc          = 0;
```

The proc is safe to re-run — it uses a `NOT EXISTS` guard and will only add the new assignment. Existing assignments are not affected.

---

## Step 4 — Write the PowerShell Check Function

Add a new function to the appropriate check module following the naming convention `Get-<CheckName>`. The module is determined by the check group:

| Check Group | Module |
|---|---|
| `WindowsServer` | `WindowsServer.psm1` |
| `SQLServer` | `SQLServer.psm1` |
| `SqlAlwaysOn` | `SqlAlwaysOn.psm1` |
| `WSFC` | `WSFC.psm1` |

Requirements (from Project Rules):

- Function name suffix must exactly match `CheckName` registered in SQL Server
- Must return at least one item — empty arrays are not permitted
- Every item must include `label`, `numericValue`, and `detail`
- `detail` must never be `null` — always a meaningful string
- State-based checks must describe their current state in `detail` (e.g. `"Service status: Running"`, `"No reboot pending"`)
- Numeric checks set `numericValue`; state-based checks set `numericValue` to `$null`
- Check execution failures must return a single item with `numericValue = $null` and `detail` containing the error reason — do not swallow exceptions silently
- Add the function name to `Export-ModuleMember` at the bottom of the module file
- Add the function name to `FunctionsToExport` in the module's `.psd1` file

Example structure:

```powershell
function Get-YourCheckName {
    [CmdletBinding()]
    param (
        [string]$InstanceName = '.'
    )

    try {
        # ... collect data ...
        return @(
            @{
                label        = 'something'
                numericValue = 42.5      # $null for state-based
                detail       = 'some detail'
            }
        )
    }
    catch {
        return @(
            @{
                label        = 'YourCheckName'
                numericValue = $null
                detail       = "Check failed: $_"
            }
        )
    }
}
```

---

## Step 5 — Update the Mock Config

Add the check to the appropriate frequency tier in the mock config block inside `PulseOps.ps1`:

```powershell
@{ checkName = 'YourCheckName'; checkGroup = 'SQLServer' }
```

---

## Step 6 — Update PlannedChecks.md

Change the check's status from `Planned` to `Complete` in `PlannedChecks.md`.

---

## Step 7 — Deploy and Test

1. Deploy the updated module to a target
2. Run the agent manually for the relevant tier and inspect the raw JSON output
3. POST the payload to the ingestion server (or let the agent run naturally)
4. Confirm a row appears in `staging.MonitoringRaw`
5. Execute `EXEC [staging].[usp_ProcessMonitoringRaw]` manually
6. Query `monitoring.Result` and verify the `Status` column is correct for the values returned

```sql
SELECT r.Label, r.NumericValue, r.Detail, r.Status, r.CollectionTime
FROM   monitoring.Result r
INNER JOIN config.[Check] c ON c.CheckID = r.CheckID
WHERE  c.CheckName = 'YourCheckName'
ORDER BY r.CollectionTime DESC;
```

---

## Summary

| Step | Action | Where |
|---|---|---|
| 1 | Define check | `CheckCatalogue.md` |
| 2a | Register check | `usp_AddCheck` |
| 2b | Create profile + map states *(state-based only, new profile)* | `usp_AddStateValueMapProfile`, `usp_AddStateValueMap` |
| 3 | Assign to targets | `usp_AssignChecksToTarget` |
| 4 | Write agent function + export | Check module `.psm1` + `.psd1` |
| 5 | Update mock config | `PulseOps.ps1` |
| 6 | Update status | `PlannedChecks.md` |
| 7 | Deploy, run, verify | Target server + SQL Server |

