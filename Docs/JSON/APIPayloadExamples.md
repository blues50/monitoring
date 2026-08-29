# PulseOps — API Payload Examples

Example JSON payloads for the two agent API endpoints.

---

## GET /api/config

Request made by the agent at the start of each scheduled run.

**Request:**
```
GET /api/config?target=SERVER01&tier=5min
```

**Response:**
```json
{
  "targetName": "SERVER01",
  "tier": "5min",
  "checks": [
    { "checkName": "DiskSpace", "checkGroup": "WindowsServer" },
    { "checkName": "PendingReboot", "checkGroup": "WindowsServer" }
  ]
}
```

---

## POST /api/results

Payload submitted by the agent after all checks in the tier have completed. Raw values only — no thresholds or status are calculated by the agent.

**Request:**
```
POST /api/results
Content-Type: application/json
```

**Payload:**
```json
{
  "targetName": "SERVER01",
  "collectionTime": "2026-04-06T10:15:00Z",
  "tier": "5min",
  "results": [
    {
      "checkName": "DiskSpace",
      "checkGroup": "WindowsServer",
      "items": [
        { "label": "C:", "numericValue": 18.4, "detail": null },
        { "label": "D:", "numericValue": 55.2, "detail": null }
      ]
    },
    {
      "checkName": "PendingReboot",
      "checkGroup": "WindowsServer",
      "items": [
        { "label": "PendingReboot", "numericValue": null, "detail": "RebootPending registry key present" }
      ]
    },
    {
      "checkName": "SqlServerService",
      "checkGroup": "SQLServer",
      "items": [
        { "label": "MSSQLSERVER", "numericValue": null, "detail": null }
      ]
    },
    {
      "checkName": "DatabaseFileSize",
      "checkGroup": "SQLServer",
      "items": [
        { "label": "AdventureWorks.mdf", "numericValue": 91.2, "detail": null },
        { "label": "AdventureWorks.ldf", "numericValue": 45.0, "detail": null }
      ]
    }
  ]
}
```

---

## Notes

- `tier` is passed to the agent by the scheduled task as a parameter — it is not queried from the database.
- `items` is always an array. Single-result checks return an array with one item.
- `numericValue` is populated for threshold-based checks, `null` for state-based checks.
- `detail` is free text for additional context, `null` when not needed.
- Status (`OK` / `Warning` / `Critical`) is not calculated by the agent. It is determined server-side by the stored procedure using thresholds from the Check catalogue.
