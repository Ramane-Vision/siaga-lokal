using SafePoints.Api;

namespace SafePoints.Tests;

public class ParsingTests
{
    [Fact]
    public void Overpass_node_way_center_dan_elemen_tanpa_koordinat()
    {
        const string json = """
        {"elements":[
          {"type":"node","id":1,"lat":-7.5,"lon":110.4,"tags":{"emergency":"assembly_point","name":"Lapangan A"}},
          {"type":"way","id":2,"center":{"lat":-7.51,"lon":110.41},"tags":{"amenity":"shelter"}},
          {"type":"relation","id":3,"tags":{"amenity":"shelter"}},
          {"type":"node","id":4,"lat":-7.52,"lon":110.42,"tags":{"emergency":"assembly_point","name":"  "}}
        ]}
        """;
        var r = OverpassClient.ParseOverpass(json);
        Assert.Equal(3, r.Count);
        Assert.Equal(new Candidate("node/1", "Lapangan A", "assembly_point", -7.5, 110.4), r[0]);
        Assert.Equal(new Candidate("way/2", null, "shelter", -7.51, 110.41), r[1]);
        Assert.Null(r[2].Name); // nama kosong -> null
    }

    [Fact]
    public void Overpass_tanpa_elements_dianggap_di_luar_kontrak() =>
        Assert.Throws<UpstreamException>(() => OverpassClient.ParseOverpass("""{"remark":"runtime error"}"""));

    [Fact]
    public void Overpass_remark_runtime_error_dianggap_gagal_walau_status_200() =>
        Assert.Throws<UpstreamException>(() => OverpassClient.ParseOverpass(
            """{"elements":[],"remark":"runtime error: Query timed out in \"query\" at line 1 after 11 seconds."}"""));

    [Fact]
    public void Overpass_kueri_memuat_radius_dan_dua_jenis_tag()
    {
        var q = OverpassClient.BuildQuery(-7.5, 110.4, 3000);
        Assert.Contains("(around:3000,-7.5,110.4)", q);
        Assert.Contains("assembly_point", q);
        Assert.Contains("shelter", q);
        Assert.Contains("out center tags", q);
    }

    [Fact]
    public void Osrm_geometri_diubah_dari_lnglat_ke_latlng()
    {
        const string json = """
        {"code":"Ok","routes":[{"distance":1492.1,"duration":1193.8,"geometry":{"coordinates":[[110.39968,-7.499772],[110.40407,-7.502252]]}}]}
        """;
        var r = OsrmClient.ParseRoute(json)!;
        Assert.Equal(1492, r.DistanceM);
        Assert.Equal(1194, r.DurationS);
        Assert.Equal(new[] { -7.499772, 110.39968 }, r.Geometry[0]);
    }

    [Fact]
    public void Osrm_durasi_jalan_kaki_ditandai_foot()
    {
        // 1492 m dalam 1194 s = 1,25 m/s (jalan kaki)
        const string json = """{"code":"Ok","routes":[{"distance":1492.1,"duration":1193.8,"geometry":{"coordinates":[[110.4,-7.5]]}}]}""";
        Assert.Equal("foot", OsrmClient.ParseRoute(json)!.Profile);
    }

    [Fact]
    public void Osrm_durasi_mobil_tidak_boleh_diklaim_jalan_kaki()
    {
        // 1492 m dalam 150 s = 10 m/s (36 km/jam): profil mobil dari server demo
        const string json = """{"code":"Ok","routes":[{"distance":1492.1,"duration":150,"geometry":{"coordinates":[[110.4,-7.5]]}}]}""";
        Assert.Equal("unverified", OsrmClient.ParseRoute(json)!.Profile);
    }

    [Theory]
    [InlineData(0, 0, "foot")]       // titik sama
    [InlineData(300, 100, "foot")]   // tepat 3 m/s
    [InlineData(301, 100, "unverified")]
    [InlineData(500, 0, "unverified")] // durasi 0 untuk jarak > 0: tidak masuk akal
    public void Profil_menurut_kecepatan_rata_rata(double dist, double dur, string expected) =>
        Assert.Equal(expected, Route.ProfileFor(dist, dur));

    [Fact]
    public void Osrm_tanpa_rute_menghasilkan_null() =>
        Assert.Null(OsrmClient.ParseRoute("""{"code":"NoRoute","routes":[]}"""));

    [Fact]
    public void Zona_dipetakan_apa_adanya_dari_respons_nyata_magma()
    {
        // Bentuk respons nyata /api/risk (Boyolali, 12 Des 2026), teks dipendekkan.
        const string json = """
        {"data":{"success":true,"data":{"provinsi":"JAWA TENGAH","kab_kota":"BOYOLALI",
          "volcano":{"namobj":"MERAPI","remark":"sering terlanda aliran awan panas","indga":3},
          "volcano_advisory":null,
          "ground_movement":{"unsur":"Tinggi","keterangan":"Daerah yang mempunyai tingkat kerentanan tinggi"},
          "earthquake":{"kelas":"Kawasan Rawan Bencana Gempabumi Rendah","namobj":"Kawasan berpotensi goncangan"},
          "tsunami":null}},"meta":{}}
        """;
        var z = NodeZoneClient.ParseZones(json);
        Assert.Equal(new[] { "volcano", "ground_movement", "earthquake" }, z.Select(x => x.Type));
        Assert.Equal(new Zone("volcano", "sering terlanda aliran awan panas", "KRB 3"), z[0]);
        Assert.Equal(new Zone("ground_movement", "Daerah yang mempunyai tingkat kerentanan tinggi", "Tinggi"), z[1]);
        Assert.Equal("Kawasan Rawan Bencana Gempabumi Rendah", z[2].Level);
    }

    [Fact]
    public void Zona_kosong_bila_semua_null() =>
        Assert.Empty(NodeZoneClient.ParseZones("""{"data":{"success":true,"data":{"volcano":null,"ground_movement":null,"earthquake":null,"tsunami":null}}}"""));

    [Fact]
    public void Respons_zona_di_luar_kontrak_ditolak() =>
        Assert.Throws<UpstreamException>(() => NodeZoneClient.ParseZones("""{"data":"rusak"}"""));
}

public class OverpassFailoverTests
{
    private sealed class Handler(Func<HttpRequestMessage, HttpResponseMessage> f) : HttpMessageHandler
    {
        public List<string> Hosts { get; } = [];
        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage r, CancellationToken ct)
        {
            Hosts.Add(r.RequestUri!.Host);
            return Task.FromResult(f(r));
        }
    }

    private static HttpResponseMessage Json(string body) => new(System.Net.HttpStatusCode.OK) { Content = new StringContent(body) };

    private static SafePointsOptions Opt(params string[] urls) =>
        new("k", "http://n", urls, "http://o", "uji");

    private const string Ok = """{"elements":[{"type":"node","id":9,"lat":-7.5,"lon":110.4,"tags":{"amenity":"shelter"}}]}""";

    [Fact]
    public async Task Pindah_ke_instance_berikutnya_bila_pertama_502_atau_membalas_html()
    {
        var h = new Handler(r => r.RequestUri!.Host switch
        {
            "a.test" => new(System.Net.HttpStatusCode.BadGateway),
            "b.test" => Json("<html>runtime error</html>"),
            _ => Json(Ok),
        });
        var c = new OverpassClient(new HttpClient(h), Opt("https://a.test/i", "https://b.test/i", "https://c.test/i"));
        var r = await c.FindAsync(-7.5, 110.4, 3000, CancellationToken.None);
        Assert.Single(r);
        Assert.Equal(new[] { "a.test", "b.test", "c.test" }, h.Hosts);
    }

    [Fact]
    public async Task Berhenti_di_instance_pertama_yang_berhasil()
    {
        var h = new Handler(_ => Json(Ok));
        var c = new OverpassClient(new HttpClient(h), Opt("https://a.test/i", "https://b.test/i"));
        await c.FindAsync(-7.5, 110.4, 3000, CancellationToken.None);
        Assert.Equal(new[] { "a.test" }, h.Hosts);
    }

    [Fact]
    public async Task Semua_gagal_melempar_UpstreamException()
    {
        var h = new Handler(_ => new(System.Net.HttpStatusCode.GatewayTimeout));
        var c = new OverpassClient(new HttpClient(h), Opt("https://a.test/i", "https://b.test/i"));
        await Assert.ThrowsAsync<UpstreamException>(() => c.FindAsync(-7.5, 110.4, 3000, CancellationToken.None));
        Assert.Equal(2, h.Hosts.Count);
    }

    [Fact]
    public void Daftar_url_kosong_memakai_bawaan_dan_url_rusak_ditolak()
    {
        Assert.Equal(SafePointsOptions.DefaultOverpassUrls, SafePointsOptions.ParseUrls("  "));
        Assert.Equal(2, SafePointsOptions.ParseUrls("https://a.test/i, http://b.test/i").Length);
        Assert.Throws<InvalidOperationException>(() => SafePointsOptions.ParseUrls("ftp://x"));
        Assert.Throws<InvalidOperationException>(() => SafePointsOptions.ParseUrls("bukan-url"));
    }

    [Fact]
    public async Task Instance_yang_baru_gagal_dicoba_paling_akhir_pada_permintaan_berikutnya()
    {
        var h = new Handler(r => r.RequestUri!.Host == "mati.test" ? new(System.Net.HttpStatusCode.GatewayTimeout) : Json(Ok));
        var c = new OverpassClient(new HttpClient(h), Opt("https://mati.test/i", "https://sehat.test/i"), new EndpointHealth());
        await c.FindAsync(-7.5, 110.4, 3000, CancellationToken.None);
        Assert.Equal(new[] { "mati.test", "sehat.test" }, h.Hosts); // permintaan pertama: urutan asli
        h.Hosts.Clear();
        await c.FindAsync(-7.5, 110.4, 3000, CancellationToken.None);
        Assert.Equal(new[] { "sehat.test" }, h.Hosts); // berikutnya: langsung ke yang sehat
    }

    [Fact]
    public void EndpointHealth_mengurutkan_sehat_dulu_dan_pulih_setelah_berhasil()
    {
        var hl = new EndpointHealth();
        string[] urls = ["a", "b", "c"];
        Assert.Equal(urls, hl.Order(urls));
        hl.MarkDown("a");
        Assert.Equal(new[] { "b", "c", "a" }, hl.Order(urls));
        hl.MarkUp("a");
        Assert.Equal(urls, hl.Order(urls));
    }
}
