using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using Microsoft.AspNetCore.Http.Json;
using SafePoints.Api;

var builder = WebApplication.CreateBuilder(args);

builder.Services.Configure<JsonOptions>(o =>
{
    o.SerializerOptions.PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower;
    o.SerializerOptions.DictionaryKeyPolicy = JsonNamingPolicy.SnakeCaseLower;
});

// Opsi dibaca saat pertama dipakai (bukan saat konfigurasi) agar dapat diganti di tes; divalidasi ulang di bawah sebelum Run().
builder.Services.AddSingleton(sp => SafePointsOptions.From(sp.GetRequiredService<IConfiguration>()));
builder.Services.AddMemoryCache();
builder.Services.AddSingleton<EndpointHealth>();
builder.Services.AddSingleton(new MinIntervalGate(TimeSpan.FromMilliseconds(1100)));

builder.Services.AddHttpClient<IOverpassClient, OverpassClient>((sp, c) =>
{
    c.Timeout = TimeSpan.FromSeconds(15);
    c.DefaultRequestHeaders.UserAgent.ParseAdd(sp.GetRequiredService<SafePointsOptions>().UserAgent);
});
builder.Services.AddHttpClient<IRouteClient, OsrmClient>((sp, c) =>
{
    c.Timeout = TimeSpan.FromSeconds(8);
    c.DefaultRequestHeaders.UserAgent.ParseAdd(sp.GetRequiredService<SafePointsOptions>().UserAgent);
});
builder.Services.AddHttpClient<IZoneClient, NodeZoneClient>(c => c.Timeout = TimeSpan.FromSeconds(15));
builder.Services.AddSingleton<IOverpassStore>(sp =>
    sp.GetRequiredService<SafePointsOptions>().DataDir is { } dir ? new FileOverpassStore(dir) : new NullOverpassStore());
builder.Services.AddTransient<SafePointsService>();
builder.Services.AddHostedService<WarmupService>();

var app = builder.Build();
_ = app.Services.GetRequiredService<SafePointsOptions>(); // gagal cepat bila INTERNAL_KEY / NODE_BASE_URL belum diatur

// Hanya backend Node yang boleh memanggil /safe-points: kunci bersama lewat header, dibandingkan dengan waktu tetap.
app.Use(async (ctx, next) =>
{
    if (ctx.Request.Path.StartsWithSegments("/safe-points"))
    {
        var expected = Encoding.UTF8.GetBytes(ctx.RequestServices.GetRequiredService<SafePointsOptions>().InternalKey);
        var given = Encoding.UTF8.GetBytes(ctx.Request.Headers["X-Internal-Key"].ToString());
        if (given.Length != expected.Length || !CryptographicOperations.FixedTimeEquals(given, expected))
        {
            ctx.Response.StatusCode = StatusCodes.Status401Unauthorized;
            await ctx.Response.WriteAsJsonAsync(new ErrorBody("Kunci internal tidak valid"));
            return;
        }
    }
    await next();
});

app.MapGet("/health", () => Results.Ok(new { ok = true }));

app.MapGet("/safe-points", async (HttpContext ctx, SafePointsService svc, ILogger<Program> log, CancellationToken ct) =>
{
    var (query, error) = SafePointsQuery.Parse(ctx.Request.Query);
    if (query is null) return Results.Json(new ErrorBody(error!), statusCode: StatusCodes.Status400BadRequest);
    try
    {
        return Results.Json(await svc.GetAsync(query, ct));
    }
    catch (UpstreamException e)
    {
        // Koordinat pengguna sengaja tidak dicatat.
        log.LogWarning(e, "Layanan luar gagal");
        return Results.Json(new ErrorBody(e.Message), statusCode: StatusCodes.Status502BadGateway);
    }
});

app.Run();

public partial class Program;
