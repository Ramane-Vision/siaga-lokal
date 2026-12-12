using Microsoft.Extensions.Caching.Memory;

namespace SafePoints.Api;

public sealed class SafePointsService(IOverpassClient overpass, IRouteClient routes, IZoneClient zones, IMemoryCache cache)
{
    private static readonly TimeSpan CacheTtl = TimeSpan.FromHours(24);
    private const int MaxParallelZoneChecks = 3;

    public static readonly string[] Attribution = ["© OpenStreetMap contributors (ODbL)", "Rute: OSRM"];

    public async Task<SafePointsResponse> GetAsync(SafePointsQuery q, CancellationToken ct)
    {
        // Sel koordinat: 3 desimal (~110 m) + radius. Kueri Overpass memakai titik sel yang sama agar hasil cache konsisten.
        var cellLat = Math.Round(q.Lat, 3);
        var cellLng = Math.Round(q.Lng, 3);
        var candidates = await cache.GetOrCreateAsync($"op|{cellLat:0.000}|{cellLng:0.000}|{q.RadiusM}", async e =>
        {
            e.AbsoluteExpirationRelativeToNow = CacheTtl;
            return await overpass.FindAsync(cellLat, cellLng, q.RadiusM, ct);
        }) ?? [];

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

        return new SafePointsResponse(origin, points, Attribution, DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ssZ"));
    }
}
