namespace Giftbox.Domain.Entities;

public enum FriendshipStatus { Pending, Accepted, Declined }

/// <summary>
/// The relationship between two people.
/// </summary>
/// <remarks>
/// Stored once per pair, not once per direction. The two ids are kept in a
/// fixed order (<see cref="UserAId"/> always the lower of the two) so a unique
/// index on the pair is enough to make "A asks B" and "B asks A" collide in
/// the database rather than in whichever service method happened to check
/// first. Who asked is recorded separately, in <see cref="InitiatedById"/>.
/// </remarks>
public class Friendship
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    /// <summary>The lower of the two ids. Never assigned by hand — see
    /// <see cref="Pair"/>.</summary>
    public Guid UserAId { get; set; }

    /// <summary>The higher of the two ids.</summary>
    public Guid UserBId { get; set; }

    /// <summary>Who sent the request. Always one of A or B.</summary>
    public Guid InitiatedById { get; set; }

    public FriendshipStatus Status { get; set; } = FriendshipStatus.Pending;

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    /// <summary>When it was accepted or declined.</summary>
    public DateTimeOffset? RespondedAt { get; set; }

    public User? UserA { get; set; }
    public User? UserB { get; set; }

    /// <summary>The two ids in their canonical order.</summary>
    public static (Guid A, Guid B) Pair(Guid first, Guid second) =>
        first.CompareTo(second) <= 0 ? (first, second) : (second, first);

    /// <summary>The other party, seen from <paramref name="userId"/>.</summary>
    public Guid OtherId(Guid userId) => userId == UserAId ? UserBId : UserAId;

    public User? Other(Guid userId) => userId == UserAId ? UserB : UserA;

    /// <summary>
    /// How long a declined request stands before it may be sent again.
    /// </summary>
    /// <remarks>
    /// A decline that could be undone by immediately asking again is not a
    /// decline. Blocking exists for genuine harassment; this is the quieter
    /// answer for someone who simply is not interested.
    /// </remarks>
    public static readonly TimeSpan DeclineCooldown = TimeSpan.FromDays(7);
}

/// <summary>
/// One person refusing contact from another.
/// </summary>
/// <remarks>
/// Deliberately its own table rather than a status on <see cref="Friendship"/>:
/// blocking is one-directional, survives the friendship being deleted, and is
/// consulted by messaging and profile visibility as well — none of which have
/// anything to do with whether the two were ever friends.
/// </remarks>
public class UserBlock
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid BlockerId { get; set; }
    public Guid BlockedId { get; set; }

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    public User? Blocker { get; set; }
    public User? Blocked { get; set; }
}
