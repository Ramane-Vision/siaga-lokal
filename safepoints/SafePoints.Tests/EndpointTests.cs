using System.Net;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.DependencyInjection.Extensions;
using SafePoints.Api;

namespace SafePoints.Tests;

public class EndpointTests : IClassFixture<EndpointTests.Factory>
{
    private const string Key = "kunci-uji-1234567890";

    public sealed class Factory : WebApplicationFactory<Program>
    {
        public Func<double, double, int, IReadOnlyList<Candidate>> Overpass = (_, _, _) => [];
        public Func<double, double, IReadOnlyList<Zone>> Zones = (_, _) => [];
        public Func<Route?> Route = () => null;

        public Factory()
        {
            Environment.SetEnvironmentVariable("INTERNAL_KEY", Key);
            Environment.SetEnvironmentVariable("NODE_BASE_URL", "http://node.invalid");
        }

        protected override void ConfigureWebHost(Microsoft.AspNetCore.Hosting.IWebHostBuilder b) =>
            b.ConfigureTestServices(s =>
            {
                s.RemoveAll<IOverpassClient>(); s.RemoveAll<IRouteClient>(); s.RemoveAll<IZoneClient>();
                s.AddTransient<IOverpassClient>(_ => new Stub(this));
                s.AddTransient<IRouteClient>(_ => new Stub(this));
                s.AddTransient<IZoneClient>(_ => new Stub(this));
                s.RemoveAll<Microsoft.Extensions.Caching.Memory.IMemoryCache>();
                s.AddTransient<Microsoft.Extensions.Caching.Memory.IMemoryCache>(_ => new Microsoft.Extensions.Caching.Memory.MemoryCache(new Microsoft.Extensions.Caching.Memory.MemoryCacheOptions()));
            });
    }

    private sealed class Stub(Factory f) : IOverpassClient, IRouteClient, IZoneClient
    {
        public Task<IReadOnlyList<Candidate>> FindAsync(double lat, double lng, int r, CancellationToken ct) => Task.FromResult(f.Overpass(lat, lng, r));
        public Task<Route?> RouteAsync(LatLng a, LatLng b, CancellationToken ct) => Task.FromResult(f.Route());
        public Task<IReadOnlyList<Zone>> ZonesAsync(double lat, double lng, CancellationToken ct) => Task.FromResult(f.Zones(lat, lng));
    }

    private readonly Factory _f;
    public EndpointTests(Factory f) { _f = f; Reset(); }

    private void Reset()
    {
        _f.Overpass = (_, _, _) =>
        [
            new Candidate("node/2", null, "shelter", -7.4950, 110.4300),        // jauh
            new Candidate("node/1", "CONTOH A", "assembly_point", -7.5080, 110.4050), // dekat
        ];
        _f.Zones = (_, _) => [];
        _f.Route = () => new Route(1350, 980, [[-7.5, 110.4], [-7.508, 110.405]], Route.Foot);
    }

    private HttpClient Client(string? key = Key)
    {
        var c = _f.CreateClient();
        if (key is not null) c.DefaultRequestHeaders.Add("X-Internal-Key", key);
        return c;
    }

    private static async Task<JsonElement> Json(HttpResponseMessage r) =>
        JsonDocument.Parse(await r.Content.ReadAsStringAsync()).RootElement;

    private const string Url = "/safe-points?lat=-7.5&lng=110.4&radius_m=5000";

    [Fact]
    public async Task Health_terbuka_tanpa_kunci() =>
        Assert.Equal(HttpStatusCode.OK, (await Client(null).GetAsync("/health")).StatusCode);

    [Theory]
    [InlineData(null)]
    [InlineData("salah")]
    [InlineData("kunci-uji-1234567891")] // panjang sama, isi beda
    public async Task Tanpa_atau_dengan_kunci_salah_401(string? key) =>
        Assert.Equal(HttpStatusCode.Unauthorized, (await Client(key).GetAsync(Url)).StatusCode);

    [Fact]
    public async Task Input_tidak_valid_400_dengan_pesan_error()
    {
        var r = await Client().GetAsync("/safe-points?lat=99&lng=110");
        Assert.Equal(HttpStatusCode.BadRequest, r.StatusCode);
        Assert.True((await Json(r)).TryGetProperty("error", out _));
    }

    [Fact]
    public async Task Respons_sesuai_kontrak_urut_terdekat_dan_snake_case()
    {
        var r = await Client().GetAsync(Url);
        Assert.Equal(HttpStatusCode.OK, r.StatusCode);
        var j = await Json(r);
        Assert.Equal(-7.5, j.GetProperty("origin").GetProperty("lat").GetDouble());
        var pts = j.GetProperty("points");
        Assert.Equal(2, pts.GetArrayLength());
        Assert.Equal("node/1", pts[0].GetProperty("id").GetString()); // terdekat dulu
        Assert.True(pts[0].GetProperty("distance_m").GetInt32() < pts[1].GetProperty("distance_m").GetInt32());
        Assert.Equal(0, pts[0].GetProperty("zones").GetArrayLength());  // kosong = tidak tercatat, bukan "aman"
        Assert.Equal(1350, pts[0].GetProperty("route").GetProperty("distance_m").GetInt32());
        Assert.Equal("foot", pts[0].GetProperty("route").GetProperty("profile").GetString());
        Assert.Equal(JsonValueKind.Null, pts[1].GetProperty("name").ValueKind);
        Assert.Contains("OpenStreetMap", j.GetProperty("attribution")[0].GetString());
        Assert.EndsWith("Z", j.GetProperty("generated_at").GetString());
        Assert.EndsWith("Z", j.GetProperty("fetched_at").GetString());
        Assert.False(j.GetProperty("stale").GetBoolean());
    }

    [Fact]
    public async Task Exclude_membuang_titik_di_zona_jenis_itu()
    {
        _f.Zones = (lat, _) => lat < -7.5 ? [new Zone("volcano", "teks MAGMA", "KRB 3")] : [new Zone("earthquake", "x", "Rendah")];
        var j = await Json(await Client().GetAsync(Url + "&exclude=volcano"));
        var pts = j.GetProperty("points");
        Assert.Equal(1, pts.GetArrayLength());
        Assert.Equal("node/2", pts[0].GetProperty("id").GetString());
        Assert.Equal("earthquake", pts[0].GetProperty("zones")[0].GetProperty("type").GetString());
    }

    [Fact]
    public async Task Tanpa_exclude_zona_tetap_ditampilkan_dengan_teks_apa_adanya()
    {
        _f.Zones = (_, _) => [new Zone("volcano", "teks MAGMA", "KRB 3")];
        var j = await Json(await Client().GetAsync(Url));
        Assert.Equal(2, j.GetProperty("points").GetArrayLength());
        Assert.Equal("KRB 3", j.GetProperty("points")[0].GetProperty("zones")[0].GetProperty("level").GetString());
    }

    [Fact]
    public async Task Rute_gagal_titik_tetap_dikembalikan_dengan_route_null()
    {
        _f.Route = () => throw new UpstreamException("Layanan rute OSRM tidak tersedia");
        var j = await Json(await Client().GetAsync(Url));
        var pts = j.GetProperty("points");
        Assert.Equal(2, pts.GetArrayLength());
        Assert.Equal(JsonValueKind.Null, pts[0].GetProperty("route").ValueKind);
        Assert.True(pts[0].GetProperty("distance_m").GetInt32() > 0); // jarak garis lurus
    }

    [Fact]
    public async Task Tidak_ada_titik_di_radius_200_dengan_points_kosong()
    {
        _f.Overpass = (_, _, _) => [];
        var r = await Client().GetAsync("/safe-points?lat=-7.5&lng=110.4&radius_m=300");
        Assert.Equal(HttpStatusCode.OK, r.StatusCode);
        Assert.Equal(0, (await Json(r)).GetProperty("points").GetArrayLength());
    }

    [Fact]
    public async Task Overpass_mati_502_dengan_pesan_error()
    {
        _f.Overpass = (_, _, _) => throw new UpstreamException("Layanan Overpass tidak tersedia");
        var r = await Client().GetAsync(Url);
        Assert.Equal(HttpStatusCode.BadGateway, r.StatusCode);
        Assert.Equal("Layanan Overpass tidak tersedia", (await Json(r)).GetProperty("error").GetString());
    }

    [Fact]
    public async Task Cek_zona_gagal_502_bukan_dianggap_tidak_tercatat()
    {
        _f.Zones = (_, _) => throw new UpstreamException("Pengecekan zona tidak tersedia");
        Assert.Equal(HttpStatusCode.BadGateway, (await Client().GetAsync(Url)).StatusCode);
    }

    [Fact]
    public async Task Limit_membatasi_jumlah_titik_dan_pengecekan_zona()
    {
        var checkedZones = 0;
        _f.Zones = (_, _) => { Interlocked.Increment(ref checkedZones); return []; };
        var j = await Json(await Client().GetAsync(Url + "&limit=1"));
        Assert.Equal(1, j.GetProperty("points").GetArrayLength());
        Assert.Equal(1, checkedZones);
    }
}
