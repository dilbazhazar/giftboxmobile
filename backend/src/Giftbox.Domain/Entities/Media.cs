namespace Giftbox.Domain.Entities;

public enum MediaType { Avatar, Giftbox, Post, MessageAttachment }

public enum MediaVisibility { Public, Private }

/// <summary>
/// A stored image.
/// </summary>
/// <remarks>
/// One media table serves every feature, so no feature grows its own upload
/// path. The row is created when an upload is requested and only becomes
/// usable once <see cref="ConfirmedAt"/> is set — an unconfirmed row is an
/// upload that never landed, and the cleanup worker reclaims it.
/// </remarks>
public class Media
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    /// <summary>
    /// Owner. Deliberately an id without a navigation: pairing it with
    /// <see cref="User.Avatar"/> would read as a one-to-one, and a user has
    /// many media.
    /// </summary>
    public Guid OwnerId { get; set; }

    public MediaType Type { get; set; }
    public MediaVisibility Visibility { get; set; } = MediaVisibility.Public;

    /// <summary>Set once the bytes are stored, by whichever backend holds them.</summary>
    public string? StorageKey { get; set; }

    /// <summary>Cloudflare Images id, when that is the storage in use.</summary>
    public string? CloudflareImageId { get; set; }

    public string? ContentType { get; set; }
    public long? ByteSize { get; set; }
    public int? Width { get; set; }
    public int? Height { get; set; }

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    /// <summary>Null until the upload is verified.</summary>
    public DateTimeOffset? ConfirmedAt { get; set; }

    /// <summary>Soft delete, so the bytes can be reclaimed asynchronously.</summary>
    public DateTimeOffset? DeletedAt { get; set; }

    public bool IsUsable => ConfirmedAt is not null && DeletedAt is null;
}
