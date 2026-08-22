namespace Giftbox.Domain.Entities;

/// <summary>Somebody opening somebody else's profile.</summary>
/// <remarks>
/// <para>
/// One row per visit rather than one row per visitor, because the two questions
/// people actually ask are different: "who has looked at me" wants distinct
/// people, and "how interested are they" wants how often and when. Collapsing
/// to one row per visitor answers the first and destroys the second.
/// </para>
/// <para>
/// Rows are only written past <see cref="Debounce"/>, so scrolling back to a
/// profile a second time in the same minute is one visit. Without it the count
/// measures navigation rather than interest, and the person who tapped back by
/// accident looks like an admirer.
/// </para>
/// </remarks>
public class ProfileView
{
    /// <summary>Version 7, so it sorts by time and pages without a tie-break.</summary>
    public Guid Id { get; set; } = Guid.CreateVersion7();

    /// <summary>Whose profile was opened.</summary>
    public Guid ProfileId { get; set; }

    /// <summary>Who opened it.</summary>
    public Guid ViewerId { get; set; }

    public DateTimeOffset ViewedAt { get; set; } = DateTimeOffset.UtcNow;

    /// <summary>Which slot of the day this visit falls in.</summary>
    /// <remarks>
    /// The debounce used to be "has this person looked in the last quarter of
    /// an hour", read and then written — and two requests arriving together
    /// both read "no" and both wrote. It happened in production within four
    /// hundred microseconds, and the only symptom is a visit count that reads
    /// a little high, which nobody would ever report.
    /// <para>
    /// Storing the slot instead makes the duplicate impossible rather than
    /// unlikely: one row per person per profile per slot, enforced by a unique
    /// index, so the database settles it and the application does not have to.
    /// The semantics shift slightly — two visits fourteen minutes apart can
    /// straddle a boundary and count twice — which is the honest trade for a
    /// count that is never wrong in the other direction.
    /// </para>
    /// </remarks>
    public DateTimeOffset Window { get; set; }

    /// <summary>The slot an instant belongs to.</summary>
    public static DateTimeOffset SlotOf(DateTimeOffset at)
    {
        var utc = at.ToUniversalTime();
        var ticks = utc.Ticks - (utc.Ticks % Debounce.Ticks);
        return new DateTimeOffset(ticks, TimeSpan.Zero);
    }

    public User? Profile { get; set; }
    public User? Viewer { get; set; }

    /// <summary>How long one slot lasts.</summary>
    public static readonly TimeSpan Debounce = TimeSpan.FromMinutes(15);

    /// <summary>
    /// How many of the most recent visitors a free account is shown.
    /// </summary>
    /// <remarks>
    /// Shown, not identified. Two rows arrive with their times and their visit
    /// counts and nothing else — no id, no name, no picture — so the list has
    /// something in it worth wanting without the paywall being a client-side
    /// blur over data the response already handed over.
    /// </remarks>
    public const int FreePreview = 2;
}
