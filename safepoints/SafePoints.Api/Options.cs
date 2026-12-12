namespace SafePoints.Api;

/// <summary>Konfigurasi dari environment variable. Tidak ada secret di kode.</summary>
public sealed record SafePointsOptions(
    string InternalKey,
    string NodeBaseUrl,
    IReadOnlyList<string> OverpassUrls,
    string OsrmBaseUrl,
    string UserAgent,
    string? DataDir = null,
    IReadOnlyList<LatLng>? WarmupLocations = null)
{
    /// <summary>Instance Overpass publik yang didokumentasikan; dicoba berurutan bila yang pertama gagal.</summary>
    public static readonly string[] DefaultOverpassUrls =
    [
        "https://overpass-api.de/api/interpreter",
        "https://overpass.private.coffee/api/interpreter",
        "https://overpass.kumi.systems/api/interpreter",
    ];

    public const string DefaultUserAgent = "SiagaLokal-SafePoints/1.0 (+https://github.com/Ramane-Vision/siaga-lokal)";

    public static SafePointsOptions From(IConfiguration c)
    {
        var key = c["INTERNAL_KEY"];
        if (string.IsNullOrWhiteSpace(key) || key.Length < 16)
            throw new InvalidOperationException("INTERNAL_KEY wajib diisi, minimal 16 karakter");
        var node = c["NODE_BASE_URL"];
        if (string.IsNullOrWhiteSpace(node) || !Uri.TryCreate(node, UriKind.Absolute, out _))
            throw new InvalidOperationException("NODE_BASE_URL wajib diisi dengan URL lengkap, mis. http://backend:8080");

        return new SafePointsOptions(
            key,
            node.TrimEnd('/'),
            ParseUrls(c["OVERPASS_URL"]),
            (Or(c["OSRM_BASE_URL"]) ?? "https://routing.openstreetmap.de/routed-foot").TrimEnd('/'),
            Or(c["USER_AGENT"]) ?? DefaultUserAgent,
            Or(c["DATA_DIR"]),
            ParseLocations(c["WARMUP_LOCATIONS"]));
    }

    private static string? Or(string? v) => string.IsNullOrWhiteSpace(v) ? null : v.Trim();

    /// <summary>Daftar URL dipisah koma; kosong = bawaan. URL yang tidak valid menghentikan layanan saat start.</summary>
    public static string[] ParseUrls(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return DefaultOverpassUrls;
        var urls = raw.Split(',', StringSplitOptions.TrimEntries | StringSplitOptions.RemoveEmptyEntries);
        foreach (var u in urls)
            if (!Uri.TryCreate(u, UriKind.Absolute, out var uri) || uri.Scheme is not ("http" or "https"))
                throw new InvalidOperationException($"OVERPASS_URL tidak valid: {u}");
        return urls.Length == 0 ? DefaultOverpassUrls : urls;
    }

    /// <summary>"lat,lng;lat,lng" (di dalam wilayah Indonesia). Kosong = tanpa pemanasan. Nilai salah menghentikan layanan saat start.</summary>
    public static LatLng[] ParseLocations(string? raw)
    {
        if (string.IsNullOrWhiteSpace(raw)) return [];
        var list = new List<LatLng>();
        foreach (var part in raw.Split(';', StringSplitOptions.TrimEntries | StringSplitOptions.RemoveEmptyEntries))
        {
            var xy = part.Split(',', StringSplitOptions.TrimEntries);
            if (xy.Length != 2
                || !double.TryParse(xy[0], System.Globalization.NumberStyles.Float, System.Globalization.CultureInfo.InvariantCulture, out var lat)
                || !double.TryParse(xy[1], System.Globalization.NumberStyles.Float, System.Globalization.CultureInfo.InvariantCulture, out var lng)
                || lat is < SafePointsQuery.MinLat or > SafePointsQuery.MaxLat
                || lng is < SafePointsQuery.MinLng or > SafePointsQuery.MaxLng)
                throw new InvalidOperationException($"WARMUP_LOCATIONS tidak valid: '{part}' (format lat,lng; wilayah Indonesia)");
            list.Add(new LatLng(lat, lng));
        }
        return [.. list];
    }
}
