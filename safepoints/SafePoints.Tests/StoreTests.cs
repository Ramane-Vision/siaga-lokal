using Microsoft.Extensions.Caching.Memory;
using SafePoints.Api;

namespace SafePoints.Tests;

public class StoreTests : IDisposable
{
    private readonly string _dir = Path.Combine(Path.GetTempPath(), "sp-test-" + Guid.NewGuid().ToString("N"));
    public void Dispose() { if (Directory.Exists(_dir)) Directory.Delete(_dir, true); }

    private static readonly Candidate C = new("node/1", "CONTOH", "shelter", -7.5, 110.4);

    [Fact]
    public async Task Simpan_lalu_muat_mengembalikan_isi_yang_sama()
    {
        var s = new FileOverpassStore(_dir);
        var t = new DateTime(2026, 12, 12, 3, 0, 0, DateTimeKind.Utc);
        await s.SaveAsync("op|-7.480|110.218|3000", new Stored(t, [C]), CancellationToken.None);
        var r = await s.LoadAsync("op|-7.480|110.218|3000", CancellationToken.None);
        Assert.Equal(t, r!.FetchedAtUtc);
        Assert.Equal(C, Assert.Single(r.Candidates));
    }

    [Fact]
    public async Task Berkas_belum_ada_atau_rusak_dianggap_tidak_ada()
    {
        var s = new FileOverpassStore(_dir);
        Assert.Null(await s.LoadAsync("tidak-ada", CancellationToken.None));
        Directory.CreateDirectory(_dir);
        await File.WriteAllTextAsync(Path.Combine(_dir, FileOverpassStore.FileName("rusak")), "{bukan json");
        Assert.Null(await s.LoadAsync("rusak", CancellationToken.None));
    }

    [Theory]
    [InlineData("../../etc/passwd")]
    [InlineData("op|-7.480|110.218|3000")]
    public void Nama_berkas_hanya_berisi_karakter_aman(string key)
    {
        var n = FileOverpassStore.FileName(key);
        Assert.DoesNotContain("/", n);
        Assert.DoesNotContain("\\", n);
        Assert.DoesNotContain("|", n);
        Assert.EndsWith(".json", n);
    }

    [Fact]
    public async Task Folder_tidak_bisa_ditulis_tidak_menggagalkan_penyimpanan()
    {
        var file = Path.Combine(Path.GetTempPath(), "sp-bukan-folder-" + Guid.NewGuid().ToString("N"));
        await File.WriteAllTextAsync(file, "x");
        try { await new FileOverpassStore(Path.Combine(file, "dalam")).SaveAsync("k", new Stored(DateTime.UtcNow, []), CancellationToken.None); }
        finally { File.Delete(file); }
    }
}

public class ServiceCacheTests
{
    private sealed class FakeStore : IOverpassStore
    {
        public readonly Dictionary<string, Stored> Data = new();
        public Task<Stored?> LoadAsync(string key, CancellationToken ct) => Task.FromResult(Data.GetValueOrDefault(key));
        public Task SaveAsync(string key, Stored v, CancellationToken ct) { Data[key] = v; return Task.CompletedTask; }
    }

    private sealed class FakeOverpass(Func<IReadOnlyList<Candidate>> f) : IOverpassClient
    {
        public int Calls;
        public Task<IReadOnlyList<Candidate>> FindAsync(double lat, double lng, int r, CancellationToken ct) { Calls++; return Task.FromResult(f()); }
    }

    private sealed class NoRoute : IRouteClient { public Task<Route?> RouteAsync(LatLng a, LatLng b, CancellationToken ct) => Task.FromResult<Route?>(null); }
    private sealed class NoZones : IZoneClient { public Task<IReadOnlyList<Zone>> ZonesAsync(double a, double b, CancellationToken ct) => Task.FromResult<IReadOnlyList<Zone>>([]); }

    private static readonly Candidate Near = new("node/7", "CONTOH", "shelter", -7.5005, 110.4005);
    private static readonly SafePointsQuery Q = SafePointsQuery.Parse(
        [new("lat", "-7.5"), new("lng", "110.4")]).Query!;
    private const string Key = "op|-7.500|110.400|3000";

    private static SafePointsService Svc(FakeOverpass op, FakeStore st) =>
        new(op, new NoRoute(), new NoZones(), new MemoryCache(new MemoryCacheOptions()), st);

    private static Stored Aged(TimeSpan age) => new(DateTime.UtcNow - age, [Near]);

    [Fact]
    public async Task Berhasil_disimpan_ke_disk_dengan_waktu_pengambilan()
    {
        var st = new FakeStore();
        var r = await Svc(new FakeOverpass(() => [Near]), st).GetAsync(Q, CancellationToken.None);
        Assert.False(r.Stale);
        Assert.True(st.Data.ContainsKey(Key));
        Assert.Equal(st.Data[Key].FetchedAtUtc.ToString("yyyy-MM-ddTHH:mm:ssZ"), r.FetchedAt);
    }

    [Fact]
    public async Task Simpanan_segar_dipakai_tanpa_memanggil_Overpass()
    {
        var st = new FakeStore { Data = { [Key] = Aged(TimeSpan.FromHours(3)) } };
        var op = new FakeOverpass(() => throw new UpstreamException("jangan dipanggil"));
        var r = await Svc(op, st).GetAsync(Q, CancellationToken.None);
        Assert.Equal(0, op.Calls);
        Assert.False(r.Stale);
        Assert.Single(r.Points);
    }

    [Fact]
    public async Task Overpass_gagal_simpanan_lama_disajikan_dengan_stale_true_dan_umur_aslinya()
    {
        var old = Aged(TimeSpan.FromDays(2));
        var st = new FakeStore { Data = { [Key] = old } };
        var r = await Svc(new FakeOverpass(() => throw new UpstreamException("mati")), st).GetAsync(Q, CancellationToken.None);
        Assert.True(r.Stale);
        Assert.Single(r.Points);
        Assert.Equal(old.FetchedAtUtc.ToString("yyyy-MM-ddTHH:mm:ssZ"), r.FetchedAt); // umur sebenarnya, bukan "sekarang"
    }

    [Fact]
    public async Task Overpass_gagal_dan_simpanan_terlalu_tua_atau_tidak_ada_tetap_galat()
    {
        var tua = new FakeStore { Data = { [Key] = Aged(TimeSpan.FromDays(8)) } };
        await Assert.ThrowsAsync<UpstreamException>(() => Svc(new FakeOverpass(() => throw new UpstreamException("mati")), tua).GetAsync(Q, CancellationToken.None));
        await Assert.ThrowsAsync<UpstreamException>(() => Svc(new FakeOverpass(() => throw new UpstreamException("mati")), new FakeStore()).GetAsync(Q, CancellationToken.None));
    }

    [Fact]
    public async Task Pemanasan_mengisi_simpanan_dan_melewati_yang_masih_segar()
    {
        var st = new FakeStore();
        var op = new FakeOverpass(() => [Near]);
        var svc = Svc(op, st);
        await svc.WarmAsync(-7.5, 110.4, 3000, CancellationToken.None);
        Assert.Equal(1, op.Calls);
        Assert.True(st.Data.ContainsKey(Key));
        await svc.WarmAsync(-7.5, 110.4, 3000, CancellationToken.None); // segar: dilewati
        Assert.Equal(1, op.Calls);
        // Sesudah dipanaskan, permintaan pengguna tidak memanggil Overpass lagi.
        await svc.GetAsync(Q, CancellationToken.None);
        Assert.Equal(1, op.Calls);
    }

    [Fact]
    public async Task Pemanasan_menyegarkan_simpanan_yang_lebih_tua_dari_20_jam()
    {
        var st = new FakeStore { Data = { [Key] = Aged(TimeSpan.FromHours(21)) } };
        var op = new FakeOverpass(() => [Near]);
        await Svc(op, st).WarmAsync(-7.5, 110.4, 3000, CancellationToken.None);
        Assert.Equal(1, op.Calls);
        Assert.True(DateTime.UtcNow - st.Data[Key].FetchedAtUtc < TimeSpan.FromMinutes(1));
    }

    [Fact]
    public void Lokasi_pemanasan_divalidasi()
    {
        Assert.Empty(SafePointsOptions.ParseLocations(" "));
        Assert.Equal(2, SafePointsOptions.ParseLocations("-7.4797,110.2177; -6.9175,107.6191").Length);
        Assert.Throws<InvalidOperationException>(() => SafePointsOptions.ParseLocations("40,110"));
        Assert.Throws<InvalidOperationException>(() => SafePointsOptions.ParseLocations("abc"));
        Assert.Throws<InvalidOperationException>(() => SafePointsOptions.ParseLocations("-7.5;110"));
    }
}
