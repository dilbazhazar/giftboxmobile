using NetTopologySuite.Geometries;

namespace Giftbox.Domain.Entities;

public enum GiftboxStatus { Active, Expired, Hidden, Removed }

/// <summary>
/// A Giftbox: one or two photos and an optional caption, left at a real place
/// for 24 hours.
/// </summary>
/// <remarks>
/// The location is set once, from where the creator actually stood, and there
/// is deliberately no way to change it — no picker, no PATCH. There is no type
/// or category either. See mvp.md §2.
/// </remarks>
public class Giftbox
{
    public const int LifetimeHours = 24;

    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid CreatorId { get; set; }
    public User? Creator { get; set; }

    /// <summary>
    /// WGS84 point. Immutable after creation — the whole product rests on it.
    /// </summary>
    public required Point Location { get; set; }

    public string? Caption { get; set; }

    public string IconId { get; set; } = "basic";

    public GiftboxStatus Status { get; set; } = GiftboxStatus.Active;

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    /// <summary>Always <see cref="CreatedAt"/> + 24h. Never client-chosen.</summary>
    public DateTimeOffset ExpiresAt { get; set; }

    public List<GiftboxMedia> Media { get; set; } = [];
    public List<GiftboxView> Views { get; set; } = [];

    public bool IsExpired => DateTimeOffset.UtcNow >= ExpiresAt;
    public bool IsVisible => Status == GiftboxStatus.Active && !IsExpired;
}

/// <summary>Join row keeping the photo order the creator chose.</summary>
public class GiftboxMedia
{
    public Guid GiftboxId { get; set; }
    public Giftbox? Giftbox { get; set; }

    public Guid MediaId { get; set; }
    public Media? Media { get; set; }

    public int Position { get; set; }
}

/// <summary>
/// Who opened a Giftbox. Unique per viewer, so refreshing cannot inflate the
/// creator's numbers.
/// </summary>
public class GiftboxView
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid GiftboxId { get; set; }
    public Giftbox? Giftbox { get; set; }

    public Guid ViewerId { get; set; }
    public User? Viewer { get; set; }

    public DateTimeOffset OpenedAt { get; set; } = DateTimeOffset.UtcNow;
}
