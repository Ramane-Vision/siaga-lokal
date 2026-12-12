using System.Text.Json;

namespace SafePoints.Api;

/// <summary>Hasil Overpass beserta waktu pengambilannya (UTC), agar umur data dapat dilaporkan jujur.</summary>
public sealed record Stored(DateTime FetchedAtUtc, IReadOnlyList<Candidate> Candidates);

/// <summary>Penyimpanan hasil Overpass yang bertahan melewati restart dan gangguan instance publik.</summary>
public interface IOverpassStore
{
    Task<Stored?> LoadAsync(string key, CancellationToken ct);
    Task SaveAsync(string key, Stored value, CancellationToken ct);
}

/// <summary>Tanpa penyimpanan (DATA_DIR kosong): perilaku sama seperti sebelum ada cache disk.</summary>
public sealed class NullOverpassStore : IOverpassStore
{
    public Task<Stored?> LoadAsync(string key, CancellationToken ct) => Task.FromResult<Stored?>(null);
    public Task SaveAsync(string key, Stored value, CancellationToken ct) => Task.CompletedTask;
}

public sealed class FileOverpassStore(string dir) : IOverpassStore
{
    /// <summary>Nama berkas dari kunci; hanya karakter aman, tidak bisa keluar dari folder.</summary>
    public static string FileName(string key) =>
        new string(key.Select(c => char.IsAsciiLetterOrDigit(c) || c is '.' or '-' ? c : '_').ToArray()) + ".json";

    public async Task<Stored?> LoadAsync(string key, CancellationToken ct)
    {
        try
        {
            var path = Path.Combine(dir, FileName(key));
            if (!File.Exists(path)) return null;
            await using var s = File.OpenRead(path);
            return await JsonSerializer.DeserializeAsync<Stored>(s, cancellationToken: ct);
        }
        catch (Exception e) when (e is IOException or JsonException or UnauthorizedAccessException)
        {
            return null; // berkas rusak = anggap tidak ada; akan ditimpa pada penyimpanan berikutnya
        }
    }

    public async Task SaveAsync(string key, Stored value, CancellationToken ct)
    {
        try
        {
            Directory.CreateDirectory(dir);
            var path = Path.Combine(dir, FileName(key));
            var tmp = path + "." + Guid.NewGuid().ToString("N") + ".tmp";
            await using (var s = File.Create(tmp)) await JsonSerializer.SerializeAsync(s, value, cancellationToken: ct);
            File.Move(tmp, path, overwrite: true); // tulis atomik: pembaca tidak pernah melihat berkas setengah jadi
        }
        catch (Exception e) when (e is IOException or UnauthorizedAccessException)
        {
            // Gagal menyimpan tidak boleh menggagalkan permintaan; hasil tetap dipakai dari memori.
        }
    }
}
