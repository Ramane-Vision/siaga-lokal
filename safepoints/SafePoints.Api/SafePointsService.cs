using Microsoft.Extensions.Caching.Memory;

namespace SafePoints.Api;

/// <summary>Daftar kandidat beserta asalnya. <c>Stale</c>: disajikan dari simpanan lama karena Overpass gagal.</summary>
public sealed record CandidateSet(DateTime FetchedAtUtc, IReadOnlyList<Candidate> Items, bool Stale);

public sealed class SafePointsService(IOverpassClient overpass, IRouteClient routes, IZoneClient zones, IMemoryCache cache, IOverpassStore store)
{
    /// <summary>Simpanan yang lebih tua dari ini tidak disajikan walau Overpass mati (titik kumpul jarang berubah, tapi tidak selamanya).</summary>
    public static readonly TimeSpan MaxStale = TimeSpan.FromDays(7);
    /// <summary>Pemanasan menyegarkan simpanan yang lebih tua dari ini, sebelum kedaluwarsa 24 jam.</summary>
    public static readonly TimeSpan WarmRefreshAfter = TimeSpan.FromHours(20);
    private static readonly TimeSpan StaleRetry = TimeSpan.FromMinutes(2);

    private static readonly TimeSpan CacheTtl = TimeSpan.FromHours(24);
    private const int MaxParallelZoneChecks = 3;

    public static readonly string[] Attribution = ["© OpenStreetMap contributors (ODbL)", "Rute: OSRM"];

    public async Task<SafePointsResponse> GetAsync(SafePointsQuery q, CancellationToken ct)
    {
        // Sel koordinat: 3 desimal (~110 m) + radius. Kueri Overpass memakai titik sel yang sama agar hasil cache konsisten.
        var (cellLat, cellLng) = Cell(q.Lat, q.Lng);
        var set = await GetCandidatesAsync(cellLat, cellLng, q.RadiusM, ct);
        var candidates = set.Items;

        // Urut jarak terdekat dulu; tidak ada skor "keamanan" buatan sendiri.
        var nearest = candidates
            .Select(c => (c, d: Geo.DistanceM(q.Lat, q.Lng, c.Lat, c.Lng)))
            .Where(x => x.d <= q.RadiusM)
            .OrderBy(x => x.d)
            .Take(q.Limit)
            .ToList();

        // Cek zona maksimal sebanyak `limit` titik, paralel dibatasi 3. Gagal = 502 (zona tak dikenal bukan "tidak tercatat").
        using var sem = new SemaphoreSlim(MaxParallelZoneChecks);
        var zoneResults = await Task.WhenAll(nearest.Select(async x =>
        {
            await sem.WaitAsync(ct);
            try { return await zones.ZonesAsync(x.c.Lat, x.c.Lng, ct); }
            finally { sem.Release(); }
        }));

        var kept = nearest
            .Select((x, i) => (x.c, x.d, z: zoneResults[i]))
            .Where(x => !x.z.Any(z => q.Exclude.Contains(z.Type)))
            .ToList();

        var origin = new LatLng(q.Lat, q.Lng);
        var points = new List<SafePoint>();
        var routingDown = false;
        foreach (var (c, d, z) in kept)
        {
            Route? route = null;
            if (!routingDown)
            {
                try
                {
                    route = await cache.GetOrCreateAsync($"rt|{cellLat:0.000}|{cellLng:0.000}|{c.Id}", async e =>
                    {
                        e.AbsoluteExpirationRelativeToNow = CacheTtl;
                        return await routes.RouteAsync(origin, new LatLng(c.Lat, c.Lng), ct);
                    });
                }
                catch (UpstreamException)
                {
                    routingDown = true; // jangan mengulang tanpa jeda; sisa titik jatuh ke jarak garis lurus
                }
            }
            points.Add(new SafePoint(c.Id, c.Name, c.Kind, c.Lat, c.Lng, (int)Math.Round(d), z, route));
        }

        return new SafePointsResponse(origin, points, Attribution, Iso(DateTime.UtcNow), Iso(set.FetchedAtUtc), set.Stale);
    }

    private static string Iso(DateTime utc) => utc.ToString("yyyy-MM-ddTHH:mm:ssZ");
    private static (double Lat, double Lng) Cell(double lat, double lng) => (Math.Round(lat, 3), Math.Round(lng, 3));
    private static string Key(double cellLat, double cellLng, int radiusM) => $"op|{cellLat:0.000}|{cellLng:0.000}|{radiusM}";
    private static TimeSpan Age(Stored s) => DateTime.UtcNow - s.FetchedAtUtc;

    /// <summary>
    /// Memori (24 jam) -> simpanan disk yang masih segar -> Overpass. Bila Overpass gagal, simpanan yang lebih tua
    /// (sampai <see cref="MaxStale"/>) disajikan dengan <c>Stale = true</c>; tanpa simpanan: galat 502.
    /// </summary>
    private async Task<CandidateSet> GetCandidatesAsync(double cellLat, double cellLng, int radiusM, CancellationToken ct)
    {
        var key = Key(cellLat, cellLng, radiusM);
        return (await cache.GetOrCreateAsync(key, async e =>
        {
            var stored = await store.LoadAsync(key, ct);
            if (stored is not null && Age(stored) < CacheTtl)
            {
                e.AbsoluteExpirationRelativeToNow = CacheTtl - Age(stored);
                return new CandidateSet(stored.FetchedAtUtc, stored.Candidates, false);
            }
            try
            {
                var fresh = await overpass.FindAsync(cellLat, cellLng, radiusM, ct);
                var now = DateTime.UtcNow;
                await store.SaveAsync(key, new Stored(now, fresh), ct);
                e.AbsoluteExpirationRelativeToNow = CacheTtl;
                return new CandidateSet(now, fresh, false);
            }
            catch (UpstreamException) when (stored is not null && Age(stored) < MaxStale)
            {
                e.AbsoluteExpirationRelativeToNow = StaleRetry; // coba Overpass lagi sebentar lagi
                return new CandidateSet(stored.FetchedAtUtc, stored.Candidates, true);
            }
        }))!;
    }

    /// <summary>
    /// Isi simpanan lebih dulu untuk satu lokasi (dipakai pemanasan). Tidak melakukan apa-apa bila simpanan masih segar.
    /// Melempar <see cref="UpstreamException"/> bila Overpass gagal; pemanggil mencatatnya.
    /// </summary>
    public async Task WarmAsync(double lat, double lng, int radiusM, CancellationToken ct)
    {
        var (cellLat, cellLng) = Cell(lat, lng);
        var key = Key(cellLat, cellLng, radiusM);
        var stored = await store.LoadAsync(key, ct);
        if (stored is not null && Age(stored) < WarmRefreshAfter) return;
        var fresh = await overpass.FindAsync(cellLat, cellLng, radiusM, ct);
        var now = DateTime.UtcNow;
        await store.SaveAsync(key, new Stored(now, fresh), ct);
        cache.Set(key, new CandidateSet(now, fresh, false), CacheTtl);
    }
}
