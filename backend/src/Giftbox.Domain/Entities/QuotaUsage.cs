namespace Giftbox.Domain.Entities;

/// <summary>What a free account may do in a day, and how much of it is left.</summary>
/// <remarks>
/// <para>
/// The obvious way to build a daily allowance is a nightly job that walks every
/// account and resets its counters. That does work proportional to the whole
/// user table at the worst possible moment, writes a row for millions of people
/// who will not open the app that day, and — the part that actually hurts —
/// leaves everybody stuck if it is late or fails. A person whose midnight did
/// not arrive has no way to tell that from a limit working as intended.
/// </para>
/// <para>
/// So nothing is distributed. A counter is stamped with the day it belongs to,
/// and a counter from an earlier day is simply not this day's counter: it reads
/// as zero without anybody having reset it. Midnight arrives for everyone at
/// once, exactly on time, with no job to be late.
/// </para>
/// </remarks>
public class QuotaUsage
{
    public Guid UserId { get; set; }

    /// <summary>The day this belongs to, in <see cref="Quotas.Zone"/>.</summary>
    public DateOnly Day { get; set; }

    public QuotaKind Kind { get; set; }

    public int Count { get; set; }

    public User? User { get; set; }
}

public enum QuotaKind
{
    /// <summary>Friend requests sent.</summary>
    FriendRequests,

    /// <summary>
    /// No longer written.
    /// </summary>
    /// <remarks>
    /// Conversations were once counted here and are now counted from the
    /// messages, which is the only way to tell a second message to the same
    /// person from a sixth person. The value stays because it is persisted as
    /// a string: removing it would turn any row this outlives into a parse
    /// failure.
    /// </remarks>
    NewConversations,

    /// <summary>
    /// Rewarded ads watched through.
    /// </summary>
    /// <remarks>
    /// Counted here rather than by scanning the views table, because this is
    /// the only counter in the codebase that can be incremented and refused in
    /// the same statement — which is what stops five ads finishing at once
    /// from paying for six.
    /// </remarks>
    RewardedAds
}

/// <summary>The limits themselves, and the clock they run on.</summary>
public static class Quotas
{
    /// <summary>
    /// Turkey, where the day turns.
    /// </summary>
    /// <remarks>
    /// Fixed at +03:00 rather than looked up: Turkey abolished daylight saving
    /// in 2016 and has been on a single offset since. A named zone would be
    /// more correct in principle and would depend, in practice, on whether the
    /// container image happens to ship tzdata — which is not a thing to
    /// discover from a bug report about limits resetting an hour late.
    /// </remarks>
    public static readonly TimeSpan Zone = TimeSpan.FromHours(3);

    /// <summary>Which day it is where the limits live.</summary>
    public static DateOnly Today(DateTimeOffset now) =>
        DateOnly.FromDateTime(now.ToOffset(Zone).DateTime);

    /// <summary>When the day started, as an instant.</summary>
    public static DateTimeOffset DayStart(DateTimeOffset now)
    {
        var local = now.ToOffset(Zone);
        return new DateTimeOffset(local.Date, Zone);
    }

    /// <summary>When the allowance comes back, as an instant.</summary>
    /// <remarks>
    /// Sent to the client so it can say "tomorrow at midnight" in the reader's
    /// own words and their own time zone, rather than being told a wall-clock
    /// time that is only true in Turkey.
    /// </remarks>
    public static DateTimeOffset NextReset(DateTimeOffset now)
    {
        var local = now.ToOffset(Zone);
        var midnight = local.Date.AddDays(1);
        return new DateTimeOffset(midnight, Zone);
    }

    /// <summary>Friend requests a free account may send in a day.</summary>
    public const int FreeFriendRequestsPerDay = 10;

    /// <summary>
    /// People a free account may write to in a day.
    /// </summary>
    /// <remarks>
    /// <para>
    /// Distinct people, not messages: once somebody is one of today's five you
    /// may write to them as much as you like. Being written *to* costs
    /// nothing — the allowance is about how many conversations you start
    /// carrying, not how popular you are.
    /// </para>
    /// <para>
    /// It is also not "new" conversations. Writing to Ahmet tomorrow counts
    /// again even though the thread already exists, because the thing being
    /// limited is how much of the day you spend talking to people rather than
    /// how many address-book entries you accumulate.
    /// </para>
    /// <para>
    /// Counted from the messages themselves rather than from a counter. A
    /// counter cannot answer "have I already written to this person today",
    /// which is the question that makes the second message to Ahmet free.
    /// </para>
    /// </remarks>
    public const int FreeConversationsPerDay = 5;
}
