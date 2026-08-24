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

    /// <summary>
    /// The town it was dropped in, as the phone that dropped it named it.
    /// </summary>
    /// <remarks>
    /// Resolved on the device, where a geocoder is already installed and free,
    /// and stored rather than looked up on read: Discover would otherwise
    /// geocode a hundred coordinates per swipe against a service that bills
    /// per call and is not always reachable.
    /// <para>
    /// It exists because Discover is not allowed to publish the pin. A city is
    /// what somebody actually wants to know about a Giftbox four hundred
    /// kilometres away, and it is the most that can be said about a stranger's
    /// whereabouts without saying where they are.
    /// </para>
    /// <para>
    /// Null when the device could not answer — offline, or a permission the
    /// map does not need. The card falls back to a distance then, which is
    /// vaguer still and never wrong.
    /// </para>
    /// </remarks>
    public string? City { get; set; }

    /// <summary>
    /// The creator's <see cref="Gender"/>, copied in when the box is dropped.
    /// </summary>
    /// <remarks>
    /// Stamped rather than joined, because the map filter runs over every box
    /// in a 30 km circle on every pan and a join to Users for a single enum is
    /// a join paid for thousands of times a minute.
    /// <para>
    /// A copy can go stale, and here that is the correct behaviour rather than
    /// a tolerated one: the account cannot change its answer, so the only way
    /// this diverges is a moderator correcting somebody, and a correction
    /// should reach their old boxes too. Backfilled when that happens.
    /// </para>
    /// <para>
    /// Null on boxes dropped before anyone was asked. Those show under "all"
    /// and under neither side, which is the honest answer for a box whose
    /// owner has not said.
    /// </para>
    /// </remarks>
    public Gender? CreatorGender { get; set; }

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
