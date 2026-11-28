using System.Security.Cryptography;
using System.Text;

namespace SmartResidence.Web.Services;

public sealed record StoredDocument(Guid Key, int Length, string Hash);

public sealed class ProtectedDocuments(IConfiguration config, IWebHostEnvironment environment)
{
    public const int MaxBytes = 10 * 1024 * 1024;

    public async Task<StoredDocument> SavePdfAsync(IFormFile source, CancellationToken token)
    {
        if (source.Length is < 16 or > MaxBytes)
            throw new FormatException("Dosya boyutu geçersiz. En fazla 10 MB PDF yüklenebilir.");
        if (!string.Equals(Path.GetExtension(source.FileName), ".pdf", StringComparison.OrdinalIgnoreCase))
            throw new FormatException("Yalnızca PDF dosyaları yüklenebilir.");

        using var data = new MemoryStream((int)source.Length);
        await using var input = source.OpenReadStream();
        await input.CopyToAsync(data, token);
        if (data.Length != source.Length || !HasPdfMarkers(data.GetBuffer().AsSpan(0, (int)data.Length)))
            throw new FormatException("Dosyanın PDF başlığı veya kapanış işareti geçersiz.");

        var key = Guid.NewGuid();
        var filename = Resolve(key);
        await using var output = new FileStream(filename, FileMode.CreateNew, FileAccess.Write, FileShare.None,
            bufferSize: 81920, FileOptions.Asynchronous);
        try
        {
            data.Position = 0;
            await data.CopyToAsync(output, token);
            await output.FlushAsync(token);
        }
        catch
        {
            await output.DisposeAsync();
            File.Delete(filename);
            throw;
        }

        return new StoredDocument(key, (int)data.Length, Convert.ToHexString(SHA256.HashData(data.GetBuffer().AsSpan(0, (int)data.Length))));
    }

    public async Task<byte[]?> ReadAsync(Guid key, int length, string hash, CancellationToken token)
    {
        var path = Resolve(key);
        if (!File.Exists(path)) return null;
        if (File.GetAttributes(path).HasFlag(FileAttributes.ReparsePoint)) return null;
        await using var input = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.Read,
            bufferSize: 81920, FileOptions.Asynchronous);
        if (length is < 16 or > MaxBytes || input.Length != length) return null;
        var bytes = new byte[length];
        await input.ReadExactlyAsync(bytes, token);
        return string.Equals(Convert.ToHexString(SHA256.HashData(bytes)), hash, StringComparison.Ordinal)
            ? bytes : null;
    }

    public void DeleteUnregistered(Guid key) => File.Delete(Resolve(key));

    private string Resolve(Guid key)
    {
        var configured = config["Documents:Root"] ?? throw new InvalidOperationException("Korumalı belge dizini yapılandırılmadı.");
        if (!Path.IsPathFullyQualified(configured) || configured.StartsWith(@"\\", StringComparison.Ordinal))
            throw new InvalidOperationException("Belge dizini yerel ve tam bir yol olmalıdır.");
        var root = Path.TrimEndingDirectorySeparator(Path.GetFullPath(configured));
        var web = Path.TrimEndingDirectorySeparator(Path.GetFullPath(environment.WebRootPath));
        if (root.Equals(web, StringComparison.OrdinalIgnoreCase)
            || root.StartsWith(web + Path.DirectorySeparatorChar, StringComparison.OrdinalIgnoreCase))
            throw new InvalidOperationException("Belge dizini web kökünün dışında olmalıdır.");

        for (var directory = new DirectoryInfo(root); directory is not null; directory = directory.Parent)
        {
            if (directory.Exists && directory.Attributes.HasFlag(FileAttributes.ReparsePoint))
                throw new InvalidOperationException("Belge dizini bir dosya sistemi bağlantısı içeriyor.");
        }

        Directory.CreateDirectory(root);
        return Path.Combine(root, key.ToString("N") + ".pdf");
    }

    private static bool HasPdfMarkers(ReadOnlySpan<byte> contents)
    {
        if (!contents.StartsWith("%PDF-"u8)) return false;
        var prefix = Encoding.ASCII.GetString(contents[..8]);
        if (prefix is not ("%PDF-1.0" or "%PDF-1.1" or "%PDF-1.2" or "%PDF-1.3" or "%PDF-1.4"
            or "%PDF-1.5" or "%PDF-1.6" or "%PDF-1.7" or "%PDF-2.0")) return false;
        while (contents.Length > 0 && contents[^1] is 9 or 10 or 12 or 13 or 32)
            contents = contents[..^1];
        return contents.EndsWith("%%EOF"u8);
    }
}
