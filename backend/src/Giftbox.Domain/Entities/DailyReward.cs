namespace Giftbox.Domain.Entities;

/// <summary>A day somebody came back and took what was waiting.</summary>
/// <remarks>
/// One row per claim, keyed by the day it belongs to, so the same day cannot be
/// claimed twice however many devices are asking. The streak is not stored: it
/// is read from the rows, because a stored counter and a set of rows can
/// disagree and only one of them is what actually happened.
/// </remarks>
public class DailyReward
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid UserId { get; set; }

    /// <summary>The day claimed, in <see cref="Quotas.Zone"/>.</summary>
    public DateOnly Day { get; set; }

    /// <summary>Where in the seven-day run this was, 1 to 7.</summary>
    public int Streak { get; set; }

    /// <summary>What the free slot paid.</summary>
    public int FreeAmount { get; set; }

    /// <summary>What the premium slot paid, or zero if it was not taken.</summary>
    public int PremiumAmount { get; set; }

    public DateTimeOffset ClaimedAt { get; set; } = DateTimeOffset.UtcNow;

    public User? User { get; set; }
}

/// <summary>The seven days, and what each one pays.</summary>
public static class DailyRewards
{
    /// <summary>How long a run is before it starts again.</summary>
    public const int CycleLength = 7;

    /// <summary>
    /// The free slot, day one through seven.
    /// </summary>
    /// <remarks>
    /// It climbs steeply on purpose. The point of a run is the last day, and a
    /// gentle curve gives somebody nothing to lose by missing the fourth.
    /// </remarks>
    public static readonly IReadOnlyList<int> Free =
        [15, 30, 60, 155, 240, 500, 1000];

    /// <summary>
    /// The premium slot, every day of the run.
    /// </summary>
    /// <remarks>
    /// Flat rather than climbing: it is the subscription's daily grant, and a
    /// subscription that pays less on a Tuesday is a subscription somebody has
    /// to keep track of.
    /// <para>
    /// 150 is ten Discover opens a day, and the number was chosen as a swipe
    /// count rather than a coin count. The first version paid 1000, which
    /// worked out to eleven times the coins of the identically priced coin
    /// pack — a subscription that makes the shop it shares a screen with look
    /// like a scam is underpriced, not generous. Cut on 2026-08-27 with the
    /// user's sign-off.
    /// </para>
    /// </remarks>
    public const int PremiumDaily = 150;

    /// <summary>What the free slot pays on <paramref name="streak"/>.</summary>
    public static int FreeFor(int streak) =>
        Free[Math.Clamp(streak, 1, CycleLength) - 1];

    /// <summary>
    /// Where a run stands, given the last day claimed.
    /// </summary>
    /// <remarks>
    /// Consecutive days or nothing. Missing one puts somebody back on day one
    /// whatever they had reached, which is the whole mechanic: the run is worth
    /// something because it can be lost.
    /// </remarks>
    public static int NextStreak(DateOnly? lastClaimed, int lastStreak, DateOnly today)
    {
        if (lastClaimed is not { } last) return 1;
        if (last == today.AddDays(-1))
        {
            // Finishing the seventh starts a new run rather than stopping.
            return lastStreak >= CycleLength ? 1 : lastStreak + 1;
        }
        return 1;
    }
}
