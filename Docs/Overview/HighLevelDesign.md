# PulseOps — High Level Design

## Overview

PulseOps is a decentralised agent-based monitoring solution using PowerShell. Agents run on monitored targets and push collected data to a central ingestion layer, which persists results to SQL Server for reporting via Power BI.

## Components

| Component | Role |
|---|---|
| **Agent** | PowerShell script deployed to each monitored target. Retrieves check configuration from the ingestion server, executes checks, and POSTs results back to the ingestion server. Never communicates with SQL Server directly. |
| **Ingestion Server** | Windows Server running IIS. Acts as the sole API layer between agents and SQL Server. Serves check configuration to agents and persists monitoring results to SQL Server. Single point of SQL access. |
| **SQL Server** | Central data store. Holds target inventory, collector configuration, and all monitoring results. Receives raw JSON from IIS into a staging table. A SQL Server Agent job calls a stored procedure on a schedule to parse staged JSON via OPENJSON into relational tables for reporting. |
| **Power BI** | Reporting layer. Connects directly to SQL Server. |
| **Azure DevOps Server** | Source control and pipeline for agent script versioning and deployment. |
| **PowerShell DSC** | Enforces agent deployment, scheduled task configuration, and version state on all targets. |

## Data Flow

```mermaid
sequenceDiagram
    participant DSC as PowerShell DSC
    participant Agent as Agent (Target)
    participant IIS as Ingestion Server (IIS)
    participant SQL as SQL Server
    participant PBI as Power BI

    DSC->>Agent: Deploy & enforce scheduled task

    loop Every check tier interval
        Agent->>IIS: GET /api/config (Windows Auth)
        IIS->>SQL: SELECT check assignments for target
        SQL-->>IIS: Check configuration
        IIS-->>Agent: Check configuration (JSON)

        Agent->>Agent: Execute checks

        Agent->>IIS: POST /api/results (Windows Auth)
        IIS->>SQL: INSERT raw JSON → staging.MonitoringRaw
    end

    loop SQL Server Agent Job (scheduled)
        SQL->>SQL: EXEC staging.usp_ProcessMonitoringRaw (OPENJSON)
        SQL->>SQL: Write to relational tables (monitoring schema)
    end

    PBI->>SQL: Query reporting views
    SQL-->>PBI: Results data
```

## Scaling

- A single ingestion server (IIS) can handle the HTTP POST volume of large target counts. Connection exhaustion is not a concern with the agent-based push model.
- Additional ingestion servers are introduced for **geographic distribution** to reduce agent latency, not due to connection limits. Targets are assigned to their nearest ingestion server via SQL configuration.
- The primary scaling concern at high target counts is **SQL Server staging table throughput** and the stored procedure processing rate keeping pace with incoming data volume.

## Key Design Decisions

- Agents never communicate directly with SQL Server — all interaction is via the ingestion server API
- Agents cache their last known configuration locally as a fallback if the ingestion server is unavailable
- Agents are stateless — no local data storage on targets
- If an agent cannot reach the ingestion server, one retry is attempted after a short delay. If the retry fails, the result is discarded. No local queuing or replay. Gaps in data are acceptable.
- Check execution failures are not retried. They are recorded as a result with a `Failed` status and POSTed to the ingestion server.
- SQL Server is the single source of truth for target inventory and configuration
- The GET /api/config call determines which checks run on a given target at a given tier. The PowerShell module contains the implementation of all checks. SQL Server controls which checks are assigned to which target. No code push is required to change check assignments — only a database configuration change.
- All monitoring evaluation code is OS agnostic; supporting infrastructure may be Windows
- Agent updates distributed via ADO pipelines and enforced by DSC
