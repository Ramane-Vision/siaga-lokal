namespace SafePoints.Api;

// Bentuk JSON mengikuti docs/layanan-titik-aman.md (snake_case lewat kebijakan penamaan di Program.cs).

public sealed record LatLng(double Lat, double Lng);

/// <summary>Zona resmi MAGMA yang mencakup sebuah titik. Teks diteruskan apa adanya.</summary>
public sealed record Zone(string Type, string? Label, string? Level);

/// <summary>
/// Rute OSRM. <c>Geometry</c> berpasangan [lat, lng] (bukan GeoJSON [lng, lat]).
/// <c>Profile</c> = "foot" hanya bila layanan yakin durasinya waktu jalan kaki; selain itu "unverified"
/// (mis. OSRM_BASE_URL menunjuk server demo yang hanya punya profil mobil). Klien tidak boleh menulis "jalan kaki" untuk "unverified".
/// </summary>
public sealed record Route(int DistanceM, int DurationS, double[][] Geometry, string Profile = Route.Unverified)
{
    public const string Foot = "foot";
    public const string Unverified = "unverified";

    /// <summary>Kecepatan rata-rata tertinggi yang masih wajar untuk berjalan kaki (3 m/s = 10,8 km/jam; berjalan normal sekitar 1,4 m/s).</summary>
    public const double MaxWalkingSpeedMps = 3.0;

    /// <summary>Profil yang boleh diklaim dari angka rute: rute mobil di jalan kota hampir selalu di atas batas ini.</summary>
    public static string ProfileFor(double distanceM, double durationS) =>
        distanceM <= 0 || (durationS > 0 && distanceM / durationS <= MaxWalkingSpeedMps) ? Foot : Unverified;
}

public sealed record SafePoint(
    string Id,
    string? Name,
    string Kind,
    double Lat,
    double Lng,
    int DistanceM,
    IReadOnlyList<Zone> Zones,
    Route? Route);

/// <summary>
/// <c>GeneratedAt</c> = saat respons dibuat. <c>FetchedAt</c> = saat daftar titik terakhir diambil dari OpenStreetMap.
/// <c>Stale</c> = true bila instance Overpass gagal dan daftar disajikan dari simpanan yang sudah melewati 24 jam.
/// </summary>
public sealed record SafePointsResponse(
    LatLng Origin,
    IReadOnlyList<SafePoint> Points,
    IReadOnlyList<string> Attribution,
    string GeneratedAt,
    string FetchedAt,
    bool Stale);

public sealed record ErrorBody(string Error);

/// <summary>Kandidat mentah dari Overpass sebelum zona dan rute ditambahkan.</summary>
public sealed record Candidate(string Id, string? Name, string Kind, double Lat, double Lng);

/// <summary>Layanan luar gagal atau menjawab di luar kontrak. Pesan aman ditampilkan ke Node.</summary>
public sealed class UpstreamException(string message, Exception? inner = null) : Exception(message, inner);
