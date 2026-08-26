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

    /// <summary>What the free slot pays on <paramref name="streak"/>.</summary>
    public static int FreeFor(int streak) =>
        Free[Math.Clamp(streak, 1, CycleLength) - 1];

    /// <summary>
    /// The premium slot: exactly what the free slot pays that day, again.
    /// </summary>
    /// <remarks>
    /// A doubling, not a number — and it became one after two numbers failed
    /// in opposite directions. A flat 1000 handed the weekly subscription
    /// eleven times the coins of the identically priced coin pack, which made
    /// the shop unsellable to anyone who did the division. A flat 150 fixed
    /// the arithmetic and broke the theatre: the board draws the premium slot
    /// directly under the free one, and on day seven that put 150 under
    /// 1000 — the paid slot looking like the consolation prize.
    /// <para>
    /// Mirroring the free slot cannot lose that comparison, because it is
    /// never in one: 15 under 15, 1000 under 1000. The week's premium extra
    /// is the free track over again — 2000 — which is a quarter of what the
    /// flat 1000 gave away, and the pitch is one word instead of a figure
    /// that has to be defended: double.
    /// </para>
    /// <para>
    /// And it pays at claim time only, never retroactively. Somebody who
    /// collects six days free and subscribes on the seventh gets the seventh
    /// doubled and nothing back-paid: a claimed day is a closed row. This is
    /// the conversion pressure, not a meanness — with back-pay the smart move
    /// is always to wait for day seven, and nobody subscribes early for a
    /// benefit that waiting hands them anyway. Under this rule every day
    /// unsubscribed is premium coin left on the table, which is the argument
    /// the board makes daily.
    /// </para>
    /// </remarks>
    public static int PremiumFor(int streak) => FreeFor(streak);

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
