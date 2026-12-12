namespace SafePoints.Api;

/// <summary>
/// Mengisi simpanan titik kumpul untuk lokasi yang ditentukan (WARMUP_LOCATIONS) saat instance Overpass sedang hidup,
/// lalu menyegarkannya berkala. Gagal tidak menghentikan layanan; dicoba lagi pada putaran berikutnya.
/// </summary>
public sealed class WarmupService(SafePointsService svc, SafePointsOptions opt, ILogger<WarmupService> log) : BackgroundService
{
    public const int Radius = 3000; // sama dengan bawaan radius_m
    public static readonly TimeSpan StartDelay = TimeSpan.FromSeconds(15);
    public static readonly TimeSpan Between = TimeSpan.FromSeconds(5);
    public static readonly TimeSpan Every = TimeSpan.FromMinutes(15);

    protected override async Task ExecuteAsync(CancellationToken stop)
    {
        var places = opt.WarmupLocations ?? [];
        if (places.Count == 0) return;
        try
        {
            await Task.Delay(StartDelay, stop);
            while (!stop.IsCancellationRequested)
            {
                foreach (var p in places)
                {
                    try { await svc.WarmAsync(p.Lat, p.Lng, Radius, stop); }
                    catch (UpstreamException e) { log.LogWarning("Pemanasan gagal: {Pesan}", e.Message); }
                    await Task.Delay(Between, stop);
                }
                await Task.Delay(Every, stop);
            }
        }
        catch (OperationCanceledException) { /* berhenti */ }
    }
}
