using System.Globalization;
using Microsoft.Extensions.Primitives;

namespace SafePoints.Api;

public sealed record SafePointsQuery(double Lat, double Lng, int RadiusM, int Limit, IReadOnlySet<string> Exclude)
{
    public static readonly IReadOnlySet<string> ZoneTypes =
        new HashSet<string> { "volcano", "ground_movement", "earthquake", "tsunami" };

    public const double MinLat = -11.5, MaxLat = 6.5, MinLng = 94.5, MaxLng = 141.5;

    /// <summary>Validasi parameter sesuai tabel kontrak. Mengembalikan pesan galat bila tidak valid.</summary>
    public static (SafePointsQuery? Query, string? Error) Parse(IEnumerable<KeyValuePair<string, StringValues>> query)
    {
        var q = query.ToDictionary(k => k.Key, k => k.Value.ToString(), StringComparer.OrdinalIgnoreCase);

        if (!TryDouble(q, "lat", out var lat) || lat is < MinLat or > MaxLat)
            return (null, $"lat wajib angka antara {MinLat} dan {MaxLat}");
        if (!TryDouble(q, "lng", out var lng) || lng is < MinLng or > MaxLng)
            return (null, $"lng wajib angka antara {MinLng} dan {MaxLng}");

        var radius = 3000;
        if (q.ContainsKey("radius_m") && (!TryInt(q, "radius_m", out radius) || radius is < 200 or > 5000))
            return (null, "radius_m wajib bilangan bulat 200 sampai 5000");

        var limit = 5;
        if (q.ContainsKey("limit") && (!TryInt(q, "limit", out limit) || limit is < 1 or > 10))
            return (null, "limit wajib bilangan bulat 1 sampai 10");

        var exclude = new HashSet<string>();
        if (q.TryGetValue("exclude", out var raw) && raw.Length > 0)
        {
            foreach (var part in raw.Split(',', StringSplitOptions.TrimEntries | StringSplitOptions.RemoveEmptyEntries))
            {
                if (!ZoneTypes.Contains(part)) return (null, "exclude hanya boleh berisi volcano, ground_movement, earthquake, tsunami");
                exclude.Add(part);
            }
        }

        return (new SafePointsQuery(lat, lng, radius, limit, exclude), null);
    }

    private static bool TryDouble(Dictionary<string, string> q, string key, out double value)
    {
        value = 0;
        return q.TryGetValue(key, out var s)
            && double.TryParse(s, NumberStyles.Float, CultureInfo.InvariantCulture, out value)
            && double.IsFinite(value);
    }

    private static bool TryInt(Dictionary<string, string> q, string key, out int value)
    {
        value = 0;
        return q.TryGetValue(key, out var s) && int.TryParse(s, NumberStyles.Integer, CultureInfo.InvariantCulture, out value);
    }
}
