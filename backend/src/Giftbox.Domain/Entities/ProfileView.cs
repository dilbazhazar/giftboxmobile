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

    public User? Profile { get; set; }
    public User? Viewer { get; set; }

    /// <summary>How soon the same person looking again is the same visit.</summary>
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
