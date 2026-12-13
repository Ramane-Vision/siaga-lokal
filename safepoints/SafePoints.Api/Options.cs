namespace SafePoints.Api;

/// <summary>Konfigurasi dari environment variable. Tidak ada secret di kode.</summary>
public sealed record SafePointsOptions(
    string InternalKey,
    string NodeBaseUrl,
    IReadOnlyList<string> OverpassUrls,
    string OsrmBaseUrl,
    string UserAgent)
{
    /// <summary>Instance Overpass publik yang didokumentasikan; dicoba berurutan bila yang pertama gagal.</summary>
    public static readonly string[] DefaultOverpassUrls =
    [
        "https://overpass.openstreetmap.fr/api/interpreter",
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
            Or(c["USER_AGENT"]) ?? DefaultUserAgent);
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
}
