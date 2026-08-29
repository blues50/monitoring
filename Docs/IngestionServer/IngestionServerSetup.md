# PulseOps — Ingestion Server Setup

Step-by-step guide for setting up and configuring the PulseOps ingestion server.

---

## Prerequisites

| Requirement | Notes |
|---|---|
| Windows Server 2019 or later | Dedicated server recommended |
| IIS installed and enabled | Via Server Manager → Add Roles and Features → Web Server (IIS) |
| Windows Authentication IIS feature | Via Server Manager → Web Server → Security → Windows Authentication |
| ASP.NET Core Hosting Bundle | Installed **after** IIS. Download from https://dotnet.microsoft.com/download |
| Network access to SQL Server AG Listener | Port 1433 open between ingestion server and SQL Server |
| Service account | Domain account with appropriate SQL Server permissions |

---

## Step 1 — Enable IIS

1. Open **Server Manager**
2. Add Roles and Features
3. Select **Web Server (IIS)**
4. Under Role Services ensure the following are selected:
   - Common HTTP Features → Default Document, Static Content
   - Security → **Windows Authentication**
   - Application Development → (leave defaults)
5. Complete the wizard

---

## Step 2 — Install ASP.NET Core Hosting Bundle

1. Download the **ASP.NET Core Hosting Bundle** for the matching .NET version from https://dotnet.microsoft.com/download
2. Run the installer
3. After installation run `iisreset` from an elevated command prompt

> **Important:** The Hosting Bundle must be installed after IIS. If installed before IIS the ASP.NET Core Module (ANCM) will not register correctly. Run `iisreset` to resolve if this occurs.

---

## Step 3 — Install the SSL Certificate

A valid SSL certificate must be installed on the server before configuring the IIS site binding.

### Option A — Domain Certificate via Active Directory Certificate Services (Recommended)

1. Open **IIS Manager** → select the server node → **Server Certificates**
2. Click **Create Domain Certificate**
3. Fill in the certificate details:
   - Common Name: the fully qualified DNS name of the ingestion server (e.g. `pulseops-ingest.domain.local`)
   - Organisation, OU, City, State, Country as appropriate
4. Select your **AD CS online certificate authority**
5. Provide a friendly name (e.g. `PulseOps Ingestion Server`)
6. Click Finish — the certificate is issued and installed automatically

### Option B — Import an Existing Certificate

1. Open **IIS Manager** → select the server node → **Server Certificates**
2. Click **Import**
3. Browse to the `.pfx` file, enter the password, and complete the import

> The certificate must be trusted by all agent machines. A certificate issued by your internal AD CS CA is the recommended approach as it will already be trusted by all domain-joined targets.

---

## Step 4 — Create the Application Pool

1. Open **IIS Manager** → Application Pools → Add Application Pool
   - Name: `PulseOps`
   - .NET CLR Version: **No Managed Code**
   - Managed Pipeline Mode: Integrated
2. Set the app pool identity to the PulseOps service account

> The app pool must be set to **No Managed Code**. Kestrel manages the .NET runtime — IIS does not.

---

## Step 5 — Create the IIS Site

1. In IIS Manager → Sites → Add Website
   - Site name: `PulseOps`
   - Application pool: `PulseOps`
   - Physical path: deployment folder (e.g. `C:\inetpub\PulseOps`)
   - Binding: HTTPS, port 443
   - SSL certificate: select the certificate installed in Step 3
2. Under the PulseOps site → Authentication:
   - Disable **Anonymous Authentication**
   - Enable **Windows Authentication**

---

## Step 6 — Deploy the Application

1. Publish the PulseOps ASP.NET Core project from the dev machine (see deployment pipeline documentation)
2. Copy published output to the physical path configured in Step 5
3. Ensure the service account has **read and execute** permissions on the deployment folder

---

## Step 7 — Configure appsettings.json

Update `appsettings.json` in the deployment folder with the environment-specific values:

```json
{
  "ConnectionStrings": {
    "PulseOps": "Server=<AG_LISTENER_NAME>;Database=PulseOps;Integrated Security=True;TrustServerCertificate=True;"
  },
  "Logging": {
    "LogLevel": {
      "Default": "Information"
    }
  }
}
```

> The connection string must use the **AlwaysOn Availability Group Listener** name, not a direct SQL Server instance name (rule #9).

---

## Step 8 — Grant SQL Server Access to the gMSA

The application pool identity (gMSA) must have a SQL Server login with access to the PulseOps database. Run the following on the SQL Server primary replica:

```sql
-- Create the login from Windows (gMSA)
CREATE LOGIN [domain\svc-PulseOps$] FROM WINDOWS;

-- Grant access to the PulseOps database
USE [PulseOps];
CREATE USER [svc-PulseOps$] FOR LOGIN [domain\svc-PulseOps$];
ALTER ROLE [db_owner] ADD MEMBER [svc-PulseOps$];
```

> Replace `domain\svc-PulseOps$` with the actual domain and gMSA name. The trailing `$` is required.
> `db_owner` is granted to allow the gMSA to read configuration, write to the staging table, and execute stored procedures.

---

## Step 9 — Verify Deployment

1. Browse to `https://<server>/api/config?target=TEST&tier=5min` from a domain-joined machine
2. Expected response: `401 Unauthorized` if unauthenticated, or a JSON config response if authenticated
3. Check the Windows Event Log and IIS logs for errors if the site does not respond

---

## Patching

### Runtime Patch Updates (e.g. 10.0.5 → 10.0.6)

Updating the ASP.NET Core Hosting Bundle to a newer patch within the same major version (.NET 10.x) does **not** require the application to be republished. The .NET runtime rolls forward automatically to the latest installed patch.

1. Download the updated **ASP.NET Core Hosting Bundle** from https://dotnet.microsoft.com/download
2. Run the installer on the IIS server
3. Run `iisreset` from an elevated command prompt (or recycle the PulseOps app pool)

> **No code changes or republishing required.** Backward compatibility is guaranteed within a major version. The application will pick up the new runtime on the next app pool recycle.

### Major Version Upgrades (e.g. .NET 10 → .NET 12)

A major version upgrade requires changes to the application project and a full republish:

1. Update `TargetFramework` in the `.csproj` from `net10.0` to the new version (e.g. `net12.0`)
2. Update NuGet package references as needed
3. Build and test on the dev machine
4. Install the new version **ASP.NET Core Hosting Bundle** on the IIS server
5. Republish and deploy the application (see Step 6)
6. Run `iisreset`

> Both the old and new runtime can coexist on the same server. The app will use the version matching its `TargetFramework`.

### Application Code Updates

Deploying new application code (bug fixes, new features) requires only a republish — no hosting bundle changes:

1. Build and publish the updated project on the dev machine
2. Stop the PulseOps app pool in IIS Manager
3. Replace the files in the deployment folder (see Step 6)
4. Start the app pool

---

## Troubleshooting

| Symptom | Likely Cause | Resolution |
|---|---|---|
| HTTP 500.19 | `web.config` missing or malformed | Verify published output is complete |
| HTTP 500.21 | ANCM not registered | Run `iisreset` after reinstalling Hosting Bundle |
| HTTP 401 | Windows Auth not configured | Verify Anonymous Auth disabled, Windows Auth enabled |
| HTTP 502 | Kestrel process not starting | Check Windows Event Log for startup errors |
| SQL connection failure | AG Listener unreachable or wrong connection string | Verify network access and `appsettings.json` |
