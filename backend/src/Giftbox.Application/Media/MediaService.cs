using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Media = Giftbox.Domain.Entities.Media;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;

namespace Giftbox.Application.MediaAssets;

/// <summary>
/// Upload limits per purpose. A cropped avatar and a Giftbox photo have very
/// different reasonable sizes, and one shared ceiling would be wrong for both.
/// </summary>
public static class MediaLimits
{
    public const long AvatarMaxBytes = 2 * 1024 * 1024;
    public const long GiftboxMaxBytes = 8 * 1024 * 1024;
    public const long AttachmentMaxBytes = 8 * 1024 * 1024;

    public static long For(MediaType type) => type switch
    {
        MediaType.Avatar => AvatarMaxBytes,
        MediaType.Giftbox => GiftboxMaxBytes,
        _ => AttachmentMaxBytes
    };

    /// <summary>
    /// What we accept. The declared content type is a hint; the storage layer
    /// verifies the bytes themselves.
    /// </summary>
    public static readonly HashSet<string> AllowedContentTypes =
        new(StringComparer.OrdinalIgnoreCase)
        {
            "image/jpeg", "image/png", "image/webp", "image/heic", "image/heif"
        };
}

public sealed class MediaAppService(
    IMediaRepository repository,
    IMediaStorage storage,
    IUnitOfWork unitOfWork)
{
    /// <summary>
    /// Reserves a media row and returns a one-time upload target.
    /// </summary>
    public async Task<MediaUploadSessionResponse> CreateUploadSessionAsync(
        Guid userId,
        string type,
        CancellationToken ct)
    {
        // The wire spells compound names MESSAGE_ATTACHMENT; the enum spells
        // them MessageAttachment.
        var name = (type ?? string.Empty).Replace("_", string.Empty);
        if (!Enum.TryParse<MediaType>(name, ignoreCase: true, out var mediaType))
        {
            throw AppException.BadRequest(ErrorCodes.MediaTypeInvalid);
        }

        var media = new Media
        {
            OwnerId = userId,
            Type = mediaType,
            Visibility = MediaVisibility.Public
        };

        await repository.AddAsync(media, ct);
        await unitOfWork.SaveChangesAsync(ct);

        var session = await storage.CreateUploadSessionAsync(media, ct);
        return new MediaUploadSessionResponse(
            media.Id.ToString(),
            session.UploadUrl,
            session.ExpiresAt);
    }

    /// <summary>
    /// Accepts the bytes for a reserved media row.
    /// </summary>
    /// <remarks>
    /// Everything the client claims is re-checked here: that the row is theirs,
    /// that it has not already been filled, that the size is within the limit
    /// for its purpose, and that the bytes really are an image of a type we
    /// accept. A client saying "image/jpeg" proves nothing.
    /// </remarks>
    public async Task<MediaResponse> UploadAsync(
        Guid userId,
        Guid mediaId,
        Stream content,
        long length,
        string? declaredContentType,
        CancellationToken ct)
    {
        var media = await repository.FindAsync(mediaId, ct)
            ?? throw AppException.NotFound(ErrorCodes.MediaNotFound);

        if (media.OwnerId != userId || media.DeletedAt is not null)
        {
            throw AppException.Unauthorized(ErrorCodes.Unauthorized);
        }

        if (media.ConfirmedAt is not null)
        {
            throw AppException.Conflict(ErrorCodes.MediaAlreadyUploaded);
        }

        var limit = MediaLimits.For(media.Type);
        if (length <= 0 || length > limit)
        {
            throw AppException.BadRequest(ErrorCodes.MediaTooLarge);
        }

        var stored = await storage.StoreAsync(media, content, declaredContentType, ct);

        media.StorageKey = stored.StorageKey;
        media.ContentType = stored.ContentType;
        media.ByteSize = stored.ByteSize;
        media.Width = stored.Width;
        media.Height = stored.Height;
        media.ConfirmedAt = DateTimeOffset.UtcNow;

        await unitOfWork.SaveChangesAsync(ct);
        return MediaMapper.ToResponse(media)!;
    }

    public async Task DeleteAsync(Guid userId, Guid mediaId, CancellationToken ct)
    {
        var media = await repository.FindAsync(mediaId, ct)
            ?? throw AppException.NotFound(ErrorCodes.MediaNotFound);

        if (media.OwnerId != userId)
        {
            throw AppException.Unauthorized(ErrorCodes.Unauthorized);
        }

        // Soft delete first; the bytes are reclaimed by the cleanup worker, so
        // a storage hiccup cannot leave the row pointing at nothing.
        media.DeletedAt = DateTimeOffset.UtcNow;
        await unitOfWork.SaveChangesAsync(ct);
    }
}
