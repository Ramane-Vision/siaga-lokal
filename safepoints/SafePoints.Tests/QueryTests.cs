using Microsoft.Extensions.Primitives;
using SafePoints.Api;

namespace SafePoints.Tests;

public class QueryTests
{
    private static (SafePointsQuery? Q, string? Err) P(params (string, string)[] kv) =>
        SafePointsQuery.Parse(kv.Select(x => new KeyValuePair<string, StringValues>(x.Item1, x.Item2)));

    [Fact]
    public void Default_radius_3000_limit_5_tanpa_exclude()
    {
        var (q, err) = P(("lat", "-7.5"), ("lng", "110.4"));
        Assert.Null(err);
        Assert.Equal(3000, q!.RadiusM);
        Assert.Equal(5, q.Limit);
        Assert.Empty(q.Exclude);
    }

    [Theory]
    [InlineData("-11.51", "110")]
    [InlineData("6.51", "110")]
    [InlineData("-7", "94.49")]
    [InlineData("-7", "141.51")]
    [InlineData("abc", "110")]
    [InlineData("NaN", "110")]
    [InlineData("-7", "")]
    public void Koordinat_di_luar_aturan_ditolak(string lat, string lng) =>
        Assert.NotNull(P(("lat", lat), ("lng", lng)).Err);

    [Theory]
    [InlineData("-11.5", "94.5")]
    [InlineData("6.5", "141.5")]
    public void Batas_koordinat_diterima(string lat, string lng) =>
        Assert.Null(P(("lat", lat), ("lng", lng)).Err);

    [Theory]
    [InlineData("radius_m", "199")]
    [InlineData("radius_m", "5001")]
    [InlineData("radius_m", "x")]
    [InlineData("limit", "0")]
    [InlineData("limit", "11")]
    [InlineData("exclude", "volcano,banjir")]
    public void Parameter_lain_di_luar_aturan_ditolak(string key, string value) =>
        Assert.NotNull(P(("lat", "-7"), ("lng", "110"), (key, value)).Err);

    [Fact]
    public void Exclude_dipisah_koma_dan_dirapikan()
    {
        var (q, err) = P(("lat", "-7"), ("lng", "110"), ("exclude", " volcano , tsunami,volcano"));
        Assert.Null(err);
        Assert.Equal(new[] { "tsunami", "volcano" }, q!.Exclude.OrderBy(x => x));
    }

    [Fact]
    public void Jarak_haversine_satu_derajat_lintang_sekitar_111_km() =>
        Assert.InRange(Geo.DistanceM(0, 110, 1, 110), 111_000, 111_400);
}
