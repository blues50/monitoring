# PulseOps — Project Rules

Rules to be followed throughout the lifetime of the PulseOps project.

## Rules

1. **OS Agnostic** — Code used to evaluate and monitor targets must be OS agnostic where possible. Infrastructure supporting the solution (ingestion layer, SQL Server, etc.) may be Windows.
2. **Avoid Windows-Only Calls** — Do not use Windows-only APIs such as WMI. Prefer cross-platform alternatives (e.g. CIM, REST APIs, standard protocols).
3. **Primary Language** — PowerShell is the primary and first language of choice for all scripting and automation.
4. **Ingestion Server Exception** — ASP.NET Core (C#) is permitted exclusively for the IIS ingestion server API layer. All other components of the solution must remain PowerShell.
5. **Code and Configuration Separation** — Monitoring check code lives in PowerShell modules deployed to targets, managed via source control and DSC. SQL Server stores configuration only (enabled checks, thresholds, frequency). Code must never be stored in or executed from the database.
6. **No Direct SQL Access from Targets** — Monitored targets must never communicate directly with SQL Server. All configuration retrieval and result submission must go through the ingestion server API.
7. **JSON as Data Format** — All data exchanged between agents and the ingestion server must be formatted as JSON. `ConvertTo-Json` and `ConvertFrom-Json` are the standard serialisation methods within PowerShell.
8. **IIS Inserts Raw JSON** — The ingestion server (IIS) inserts raw JSON payloads directly into the SQL Server staging table. Parsing into relational tables is handled separately by a stored procedure via a SQL Server Agent job.
9. **SQL Server AlwaysOn Support** — The IIS ingestion server must connect to SQL Server via an AlwaysOn Availability Group Listener. Direct connection to a SQL Server instance is not permitted.
10. **Check Execution Failures** — If a monitoring check fails to execute, the failure must be recorded as a result with a `Failed` status and reason. No retry. A failed check is a valid monitoring result.
11. **Ingestion POST Failures** — If an agent fails to POST results to the ingestion server, one retry attempt is permitted after a short delay. If the retry fails, the result is discarded.
12. **PowerShell Version** — PowerShell 7.0 is the minimum required version for all PulseOps scripts and modules. Windows PowerShell 5.1 is not supported.
13. **Check Functions Always Return an Array** — Every check function must return at least one item in the `items` array. Empty arrays are not permitted. If a check produces no results (e.g. no matching services or files found), a single descriptive item must be returned explaining why. The `detail` field must always contain a meaningful value — `null` is not permitted. State-based checks must always describe their current state (e.g. `"Service status: Running"`, `"No reboot pending"`). The standard baseline fields for every item are `label`, `numericValue`, and `detail`. Check-specific fields may be added on top of these where the standard fields cannot cleanly represent the data.
14. **Check Group Isolation** — Each check group is its own entity. When assigning checks to a target via `usp_AssignChecksToTarget`, each group has its own dedicated opt-in parameter (e.g. `@IncludeWindowsServer`, `@IncludeSql`, `@IncludeSqlAlwaysOn`). Groups must never be bundled under a shared parameter. A new parameter must be added to the proc whenever a new check group is created.
