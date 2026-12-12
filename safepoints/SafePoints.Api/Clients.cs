using System.Globalization;
using System.Text.Json;

namespace SafePoints.Api;

public interface IOverpassClient
{
    Task<IReadOnlyList<Candidate>> FindAsync(double lat, double lng, int radiusM, CancellationToken ct);
}

public interface IRouteClient
{
    /// <summary>Rute jalan kaki. Melempar <see cref="UpstreamException"/> bila OSRM gagal.</summary>
    Task<Route?> RouteAsync(LatLng from, LatLng to, CancellationToken ct);
}

public interface IZoneClient
{
    /// <summary>Zona MAGMA di sebuah titik, lewat <c>GET {NODE_BASE_URL}/api/risk</c>. Tidak memanggil MAGMA langsung.</summary>
    Task<IReadOnlyList<Zone>> ZonesAsync(double lat, double lng, CancellationToken ct);
}

/// <summary>Menjaga jeda minimum antar panggilan (OSRM demo: sekitar 1 permintaan per detik).</summary>
public sealed class MinIntervalGate(TimeSpan interval)
{
    private readonly SemaphoreSlim _lock = new(1, 1);
    private DateTime _last = DateTime.MinValue;

    public async Task WaitAsync(CancellationToken ct)
    {
        await _lock.WaitAsync(ct);
        try
        {
            var wait = _last + interval - DateTime.UtcNow;
            if (wait > TimeSpan.Zero) await Task.Delay(wait, ct);
            _last = DateTime.UtcNow;
        }
        finally { _lock.Release(); }
    }
}

internal static class Http
{
    public static string N(double v) => v.ToString("0.######", CultureInfo.InvariantCulture);

    /// <summary>Ubah galat jaringan, timeout, dan JSON rusak menjadi <see cref="UpstreamException"/> tanpa membocorkan detail.</summary>
    public static async Task<T> Guard<T>(string what, CancellationToken ct, Func<Task<T>> call)
    {
        try { return await call(); }
        catch (OperationCanceledException) when (ct.IsCancellationRequested) { throw; }
        catch (UpstreamException) { throw; }
        catch (Exception e) when (e is HttpRequestException or OperationCanceledException or JsonException or InvalidOperationException)
        {
            throw new UpstreamException($"{what} tidak tersedia", e);
        }
    }
}

/// <summary>
/// Mengingat instance Overpass yang baru gagal agar dicoba paling akhir untuk beberapa saat.
/// Tanpa ini, instance yang menggantung memakan seluruh batas waktu di setiap permintaan.
/// </summary>
public sealed class EndpointHealth
{
    public static readonly TimeSpan DownFor = TimeSpan.FromMinutes(2);
    private readonly System.Collections.Concurrent.ConcurrentDictionary<string, DateTime> _downUntil = new();

    public void MarkDown(string url) => _downUntil[url] = DateTime.UtcNow + DownFor;
    public void MarkUp(string url) => _downUntil.TryRemove(url, out _);
    private bool IsDown(string url) => _downUntil.TryGetValue(url, out var t) && t > DateTime.UtcNow;

    /// <summary>Urutan percobaan: yang sehat dulu (urutan asli dipertahankan), yang baru gagal paling akhir.</summary>
    public IReadOnlyList<string> Order(IEnumerable<string> urls) =>
        urls.Select((u, i) => (u, i)).OrderBy(x => IsDown(x.u) ? 1 : 0).ThenBy(x => x.i).Select(x => x.u).ToList();
}

public sealed class OverpassClient(HttpClient http, SafePointsOptions opt, EndpointHealth? health = null) : IOverpassClient
{
    private readonly EndpointHealth _health = health ?? new();

    // Satu kueri per permintaan; serialkan agar tidak membebani instance publik.
    private static readonly SemaphoreSlim Gate = new(1, 1);

    public static string BuildQuery(double lat, double lng, int radiusM)
    {
        var around = $"(around:{radiusM},{Http.N(lat)},{Http.N(lng)})";
        return $"[out:json][timeout:10];(nwr[\"emergency\"=\"assembly_point\"]{around};nwr[\"amenity\"=\"shelter\"]{around};);out center tags 100;";
    }

    /// <summary>Batas per percobaan; instance publik yang penuh sering menggantung, jadi jangan menunggu lama sebelum pindah.</summary>
    public static readonly TimeSpan AttemptTimeout = TimeSpan.FromSeconds(10);

    /// <summary>Anggaran total semua percobaan. Harus di bawah batas waktu Node (25 detik) agar jawaban gagal sampai ke klien.</summary>
    public static readonly TimeSpan TotalBudget = TimeSpan.FromSeconds(22);

    public async Task<IReadOnlyList<Candidate>> FindAsync(double lat, double lng, int radiusM, CancellationToken ct)
    {
        await Gate.WaitAsync(ct);
        try
        {
            using var budget = CancellationTokenSource.CreateLinkedTokenSource(ct);
            budget.CancelAfter(TotalBudget);
            UpstreamException? last = null;
            foreach (var url in _health.Order(opt.OverpassUrls))
            {
                if (budget.IsCancellationRequested) break;
                try
                {
                    var found = await TryAsync(url, lat, lng, radiusM, budget.Token);
                    _health.MarkUp(url);
                    return found;
                }
                catch (UpstreamException e) { last = e; _health.MarkDown(url); } // coba instance berikutnya
                catch (OperationCanceledException) when (!ct.IsCancellationRequested) { break; } // anggaran habis
            }
            throw last ?? new UpstreamException("Layanan Overpass tidak tersedia");
        }
        finally { Gate.Release(); }
    }

    private Task<IReadOnlyList<Candidate>> TryAsync(string url, double lat, double lng, int radiusM, CancellationToken ct) =>
        Http.Guard("Layanan Overpass", ct, async () =>
        {
            using var cts = CancellationTokenSource.CreateLinkedTokenSource(ct);
            cts.CancelAfter(AttemptTimeout);
            using var req = new HttpRequestMessage(HttpMethod.Post, url)
            {
                Content = new FormUrlEncodedContent([new("data", BuildQuery(lat, lng, radiusM))]),
            };
            using var res = await http.SendAsync(req, cts.Token);
            if (!res.IsSuccessStatusCode) throw new UpstreamException($"Layanan Overpass tidak tersedia (HTTP {(int)res.StatusCode})");
            // Instance yang rusak kadang membalas HTML dengan status 200: JsonException -> dianggap gagal -> pindah.
            return ParseOverpass(await res.Content.ReadAsStringAsync(cts.Token));
        });

    /// <summary>Ubah respons Overpass (<c>out center tags</c>) menjadi kandidat. Elemen tanpa koordinat dibuang.</summary>
    public static IReadOnlyList<Candidate> ParseOverpass(string json)
    {
        using var doc = JsonDocument.Parse(json);
        // Overpass membalas 200 dengan "remark": "runtime error: ..." bila kueri timeout/kehabisan memori; isinya parsial.
        // Jangan dianggap hasil (dan jangan di-cache 24 jam): perlakukan sebagai gagal.
        if (doc.RootElement.TryGetProperty("remark", out var remark) && remark.ValueKind == JsonValueKind.String
            && remark.GetString()!.Contains("runtime error", StringComparison.OrdinalIgnoreCase))
            throw new UpstreamException("Layanan Overpass tidak tersedia (kueri gagal di server)");
        if (!doc.RootElement.TryGetProperty("elements", out var elements) || elements.ValueKind != JsonValueKind.Array)
            throw new UpstreamException("Layanan Overpass tidak tersedia (respons di luar kontrak)");

        var list = new List<Candidate>();
        foreach (var e in elements.EnumerateArray())
        {
            if (!e.TryGetProperty("type", out var t) || !e.TryGetProperty("id", out var id)) continue;

            JsonElement src = e;
            if (!(e.TryGetProperty("lat", out _) && e.TryGetProperty("lon", out _)))
            {
                if (!e.TryGetProperty("center", out src)) continue;
            }
            if (!src.TryGetProperty("lat", out var la) || !src.TryGetProperty("lon", out var lo)) continue;

            string? Tag(string k) =>
                e.TryGetProperty("tags", out var tags) && tags.TryGetProperty(k, out var v) && v.ValueKind == JsonValueKind.String
                    ? v.GetString() : null;

            var kind = Tag("emergency") == "assembly_point" ? "assembly_point" : Tag("amenity") ?? "shelter";
            var name = Tag("name");
            list.Add(new Candidate($"{t.GetString()}/{id.GetInt64()}", string.IsNullOrWhiteSpace(name) ? null : name, kind, la.GetDouble(), lo.GetDouble()));
        }
        return list;
    }
}

public sealed class OsrmClient(HttpClient http, SafePointsOptions opt, MinIntervalGate gate) : IRouteClient
{
    public Task<Route?> RouteAsync(LatLng from, LatLng to, CancellationToken ct) =>
        Http.Guard("Layanan rute OSRM", ct, async () =>
        {
            await gate.WaitAsync(ct);
            var url = $"{opt.OsrmBaseUrl}/route/v1/foot/{Http.N(from.Lng)},{Http.N(from.Lat)};{Http.N(to.Lng)},{Http.N(to.Lat)}?overview=simplified&geometries=geojson";
            using var res = await http.GetAsync(url, ct);
            if (!res.IsSuccessStatusCode) throw new UpstreamException($"Layanan rute OSRM tidak tersedia (HTTP {(int)res.StatusCode})");
            return ParseRoute(await res.Content.ReadAsStringAsync(ct));
        });

    /// <summary>Rute pertama dari respons OSRM. GeoJSON [lng, lat] diubah menjadi [lat, lng]. Tanpa rute: null.</summary>
    public static Route? ParseRoute(string json)
    {
        using var doc = JsonDocument.Parse(json);
        var root = doc.RootElement;
        if (root.GetProperty("code").GetString() != "Ok") return null;
        var routes = root.GetProperty("routes");
        if (routes.GetArrayLength() == 0) return null;
        var r = routes[0];
        var geometry = r.GetProperty("geometry").GetProperty("coordinates").EnumerateArray()
            .Select(c => new[] { c[1].GetDouble(), c[0].GetDouble() })
            .ToArray();
        var distance = r.GetProperty("distance").GetDouble();
        var duration = r.GetProperty("duration").GetDouble();
        return new Route((int)Math.Round(distance), (int)Math.Round(duration), geometry, Route.ProfileFor(distance, duration));
    }
}

public sealed class NodeZoneClient(HttpClient http, SafePointsOptions opt) : IZoneClient
{
    public Task<IReadOnlyList<Zone>> ZonesAsync(double lat, double lng, CancellationToken ct) =>
        Http.Guard("Pengecekan zona", ct, async () =>
        {
            using var req = new HttpRequestMessage(HttpMethod.Get, $"{opt.NodeBaseUrl}/api/risk?lat={Http.N(lat)}&lng={Http.N(lng)}");
            req.Headers.Add("X-Internal-Key", opt.InternalKey);
            using var res = await http.SendAsync(req, ct);
            if (!res.IsSuccessStatusCode) throw new UpstreamException($"Pengecekan zona tidak tersedia (HTTP {(int)res.StatusCode})");
            return ParseZones(await res.Content.ReadAsStringAsync(ct));
        });

    /// <summary>
    /// Petakan respons Node (<c>{data:{success,data:{...}}}</c>) menjadi zona. Teks diteruskan apa adanya dari MAGMA:
    /// tidak ada kata "aman", prediksi, atau skor. Objek bernilai null berarti tidak ada zona jenis itu.
    /// </summary>
    public static IReadOnlyList<Zone> ParseZones(string json)
    {
        using var doc = JsonDocument.Parse(json);
        var d = doc.RootElement;
        if (d.TryGetProperty("data", out var a)) d = a;
        if (d.ValueKind == JsonValueKind.Object && d.TryGetProperty("data", out var b)) d = b;
        if (d.ValueKind != JsonValueKind.Object) throw new UpstreamException("Pengecekan zona tidak tersedia (respons di luar kontrak)");

        static string? S(JsonElement o, string k) =>
            o.TryGetProperty(k, out var v) && v.ValueKind == JsonValueKind.String && v.GetString() is { Length: > 0 } s ? s : null;
        static JsonElement? Obj(JsonElement o, string k) =>
            o.TryGetProperty(k, out var v) && v.ValueKind == JsonValueKind.Object ? v : null;

        var zones = new List<Zone>();
        if (Obj(d, "volcano") is { } v)
            zones.Add(new Zone("volcano", S(v, "remark") ?? S(v, "namobj"),
                v.TryGetProperty("indga", out var ind) && ind.ValueKind == JsonValueKind.Number ? $"KRB {ind.GetInt32()}" : null));
        if (Obj(d, "ground_movement") is { } g)
            zones.Add(new Zone("ground_movement", S(g, "keterangan"), S(g, "unsur")));
        if (Obj(d, "earthquake") is { } e)
            zones.Add(new Zone("earthquake", S(e, "namobj"), S(e, "kelas")));
        if (Obj(d, "tsunami") is { } t)
            zones.Add(new Zone("tsunami", S(t, "keterangan") ?? S(t, "namobj"), S(t, "kelas") ?? S(t, "unsur")));
        return zones;
    }
}
