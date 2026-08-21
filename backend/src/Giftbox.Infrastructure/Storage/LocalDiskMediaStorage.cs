using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Giftbox.Domain.Entities;
using Microsoft.Extensions.Options;
using Media = Giftbox.Domain.Entities.Media;

namespace Giftbox.Infrastructure.Storage;

public sealed class LocalMediaOptions
{
    public const string SectionName = "MediaStorage";

    /// <summary>Directory inside the container, mounted from a volume.</summary>
    public string RootPath { get; set; } = "/data/media";

    /// <summary>Public base the API advertises for stored files.</summary>
    public string PublicBaseUrl { get; set; } = "/media";
}

/// <summary>
/// Stores media on the server's own disk.
/// </summary>
/// <remarks>
/// A deliberate stopgap until Cloudflare Images credentials exist. It sits
/// behind <see cref="IMediaStorage"/> precisely so that swap is a registration
/// change and nothing above it moves. Unlike a hosted service, this one has to
/// do its own content sniffing — which it must do anyway, because a client's
/// declared content type is worth nothing.
/// </remarks>
public sealed class LocalDiskMediaStorage(IOptions<LocalMediaOptions> options)
    : IMediaStorage
{
    private readonly LocalMediaOptions _options = options.Value;

    public Task<UploadSession> CreateUploadSessionAsync(Media media, CancellationToken ct)
    {
        // The client PUTs to our own API rather than to a third party, so the
        // "session" is just the reserved id and a deadline.
        return Task.FromResult(new UploadSession(
            $"/api/v1/media/{media.Id}/content",
            DateTimeOffset.UtcNow.AddMinutes(30)));
    }

    public async Task<StoredMedia> StoreAsync(
        Media media,
        Stream content,
        string? declaredContentType,
        CancellationToken ct)
    {
        // Read the head first: the file's own bytes decide what it is.
        var header = new byte[32];
        var headerLength = await content.ReadAtLeastAsync(
            header, header.Length, throwOnEndOfStream: false, ct);

        var sniffed = Sniff(header.AsSpan(0, headerLength));
        if (sniffed is null)
        {
            throw AppException.BadRequest(
                ErrorCodes.MediaUnsupported,
                "The uploaded bytes are not an image we accept.");
        }

        var directory = Path.Combine(_options.RootPath, media.Type.ToString().ToLowerInvariant());
        Directory.CreateDirectory(directory);

        var key = $"{media.Type.ToString().ToLowerInvariant()}/{media.Id:N}{sniffed.Value.Extension}";
        var path = Path.Combine(_options.RootPath, key);

        long written;
        await using (var file = File.Create(path))
        {
            await file.WriteAsync(header.AsMemory(0, headerLength), ct);
            await content.CopyToAsync(file, ct);
            written = file.Length;
        }

        var (width, height) = Dimensions(path, sniffed.Value.ContentType);

        return new StoredMedia(key, sniffed.Value.ContentType, written, width, height);
    }

    public Task DeleteAsync(Media media, CancellationToken ct)
    {
        if (media.StorageKey is null) return Task.CompletedTask;
        var path = Path.Combine(_options.RootPath, media.StorageKey);
        if (File.Exists(path)) File.Delete(path);
        return Task.CompletedTask;
    }

    /// <summary>
    /// Identifies an image by its magic bytes.
    /// </summary>
    private static (string ContentType, string Extension)? Sniff(ReadOnlySpan<byte> header)
    {
        if (header.Length >= 3 &&
            header[0] == 0xFF && header[1] == 0xD8 && header[2] == 0xFF)
        {
            return ("image/jpeg", ".jpg");
        }

        if (header.Length >= 8 &&
            header[0] == 0x89 && header[1] == 0x50 && header[2] == 0x4E && header[3] == 0x47)
        {
            return ("image/png", ".png");
        }

        if (header.Length >= 12 &&
            header[0] == 'R' && header[1] == 'I' && header[2] == 'F' && header[3] == 'F' &&
            header[8] == 'W' && header[9] == 'E' && header[10] == 'B' && header[11] == 'P')
        {
            return ("image/webp", ".webp");
        }

        // HEIC/HEIF: an ISO-BMFF box whose brand starts with "hei" or "mif".
        if (header.Length >= 12 &&
            header[4] == 'f' && header[5] == 't' && header[6] == 'y' && header[7] == 'p')
        {
            var brand = System.Text.Encoding.ASCII.GetString(header.Slice(8, 4));
            if (brand.StartsWith("hei", StringComparison.OrdinalIgnoreCase) ||
                brand.StartsWith("mif", StringComparison.OrdinalIgnoreCase))
            {
                return ("image/heic", ".heic");
            }
        }

        return null;
    }

    /// <summary>
    /// Reads the pixel dimensions where they are cheap to find, so the client
    /// can lay out media before the bytes arrive. Unknown is acceptable.
    /// </summary>
    private static (int? Width, int? Height) Dimensions(string path, string contentType)
    {
        try
        {
            using var stream = File.OpenRead(path);
            Span<byte> buffer = stackalloc byte[32];
            if (stream.Read(buffer) < 32) return (null, null);

            if (contentType == "image/png")
            {
                var width = (buffer[16] << 24) | (buffer[17] << 16) | (buffer[18] << 8) | buffer[19];
                var height = (buffer[20] << 24) | (buffer[21] << 16) | (buffer[22] << 8) | buffer[23];
                return (width, height);
            }
        }
        catch
        {
            // Dimensions are a nicety; failing to read them is not a failure.
        }

        return (null, null);
    }
}
