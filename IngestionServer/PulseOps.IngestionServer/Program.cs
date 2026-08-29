using Microsoft.Data.SqlClient;
using System.Text.Json;

var builder = WebApplication.CreateBuilder(args);

var app = builder.Build();

app.UseHttpsRedirection();

var connectionString = app.Configuration.GetConnectionString("PulseOps")
    ?? throw new InvalidOperationException("Connection string 'PulseOps' not found in appsettings.json.");

// GET /api/config?target=SERVER01&tier=5min
// Returns the list of checks the agent should run for this target and tier.
app.MapGet("/api/config", async (string target, string tier) =>
{
    var checks = new List<object>();

    using var conn = new SqlConnection(connectionString);
    await conn.OpenAsync();

    var sql = """
        SELECT c.CheckName, cg.GroupName AS CheckGroup
        FROM   config.TargetCheckAssignment tca
        INNER JOIN config.Target     t  ON tca.TargetID    = t.TargetID
        INNER JOIN config.[Check]    c  ON tca.CheckID     = c.CheckID
        INNER JOIN config.CheckGroup cg ON c.CheckGroupID  = cg.CheckGroupID
        WHERE  t.TargetName    = @TargetName
          AND  c.FrequencyTier = @Tier
          AND  tca.IsEnabled   = 1
          AND  c.IsEnabled     = 1
          AND  t.IsEnabled     = 1
        """;

    using var cmd = new SqlCommand(sql, conn);
    cmd.Parameters.Add("@TargetName", System.Data.SqlDbType.NVarChar, 255).Value = target;
    cmd.Parameters.Add("@Tier",       System.Data.SqlDbType.NVarChar,  10).Value = tier;

    using var reader = await cmd.ExecuteReaderAsync();
    while (await reader.ReadAsync())
    {
        checks.Add(new { checkName = reader.GetString(0), checkGroup = reader.GetString(1) });
    }

    return Results.Ok(new { targetName = target, tier, checks });
});

// POST /api/results
// Receives the raw JSON payload from the agent and writes it to the staging table.
app.MapPost("/api/results", async (HttpRequest request) =>
{
    string rawJson;
    using (var reader = new StreamReader(request.Body))
    {
        rawJson = await reader.ReadToEndAsync();
    }

    JsonElement root;
    try
    {
        using var doc = JsonDocument.Parse(rawJson);
        root = doc.RootElement.Clone();
    }
    catch (JsonException)
    {
        return Results.BadRequest("Payload is not valid JSON.");
    }

    if (!root.TryGetProperty("targetName", out var targetProp) ||
        !root.TryGetProperty("tier",       out var tierProp))
    {
        return Results.BadRequest("Payload must contain 'targetName' and 'tier'.");
    }

    var targetName = targetProp.GetString() ?? string.Empty;
    var tier       = tierProp.GetString()   ?? string.Empty;

    using var conn = new SqlConnection(connectionString);
    await conn.OpenAsync();

    var sql = """
        INSERT INTO staging.MonitoringRaw (TargetName, Tier, Payload)
        VALUES (@TargetName, @Tier, @Payload)
        """;

    using var cmd = new SqlCommand(sql, conn);
    cmd.Parameters.Add("@TargetName", System.Data.SqlDbType.NVarChar,     255).Value = targetName;
    cmd.Parameters.Add("@Tier",       System.Data.SqlDbType.NVarChar,      10).Value = tier;
    cmd.Parameters.Add("@Payload",    System.Data.SqlDbType.NVarChar,      -1).Value = rawJson;

    await cmd.ExecuteNonQueryAsync();

    return Results.Ok();
});

app.Run();
