namespace Giftbox.Domain.Entities;

/// <summary>
/// One auto-renewing subscription, as Apple last described it to us.
/// </summary>
/// <remarks>
/// A mirror, not a source. Apple owns this relationship — the money, the
/// renewal, the cancellation all happen on their side — and every row here is
/// only the most recent thing they told us, either through a transaction the
/// app handed over or a server notification. Nothing in the app ever writes
/// this table on its own authority.
/// <para>
/// Keyed on <see cref="OriginalTransactionId"/>, which is Apple's name for the
/// subscription itself: it survives every renewal, upgrade and lapse. One row
/// per subscription, updated in place, because the interesting question is
/// always "what is true now" — the history lives at Apple and pretending to
/// keep a second copy of it here would only invite the two to disagree.
/// </para>
/// <para>
/// <see cref="User.IsPremium"/> stays the flag the rest of the app reads.
/// This table is what maintains it: granted when a verified transaction says
/// the period is paid for, taken away by the worker when the period has run
/// out and no renewal arrived.
/// </para>
/// </remarks>
public class Subscription
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid UserId { get; set; }
    public User? User { get; set; }

    /// <summary>Apple's identity for this subscription, for ever.</summary>
    public required string OriginalTransactionId { get; set; }

    /// <summary>Which plan, e.g. <c>premium_monthly</c>.</summary>
    public required string ProductId { get; set; }

    /// <summary>When the paid-for period runs out.</summary>
    public DateTimeOffset ExpiresAt { get; set; }

    /// <summary>
    /// Whether Apple expects to renew it. Off means the person has cancelled
    /// and is riding out what they paid for — which is theirs to ride out.
    /// </summary>
    public bool AutoRenews { get; set; } = true;

    /// <summary>
    /// Set when Apple refunded it. A revoked subscription is over immediately,
    /// whatever <see cref="ExpiresAt"/> says.
    /// </summary>
    public DateTimeOffset? RevokedAt { get; set; }

    /// <summary>
    /// <c>Sandbox</c> or <c>Production</c>. Sandbox is TestFlight and it
    /// grants premium like the real thing — a tester who cannot test the paid
    /// half is not testing the app that ships.
    /// </summary>
    public required string Environment { get; set; }

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset UpdatedAt { get; set; } = DateTimeOffset.UtcNow;

    /// <summary>Paid up right now.</summary>
    public bool IsLive =>
        RevokedAt is null && ExpiresAt > DateTimeOffset.UtcNow;
}

/// <summary>What things are called in App Store Connect.</summary>
/// <remarks>
/// The single place these strings live on the server. They have to match the
/// products created in the store character for character, and a mismatch does
/// not fail loudly — it fails as a purchase that verifies and then grants
/// nothing.
/// </remarks>
public static class StoreProducts
{
    public const string BundleId = "com.dropgiftbox";

    // App-prefixed because Apple makes subscription product ids unique
    // across the whole developer account for ever, and the bare names were
    // already spent by an earlier app on the same account.
    public const string PremiumWeekly = "giftbox_premium_weekly";
    public const string PremiumMonthly = "giftbox_premium_monthly";
    public const string PremiumYearly = "giftbox_premium_yearly";

    public static readonly IReadOnlySet<string> Subscriptions = new HashSet<string>
    {
        PremiumWeekly,
        PremiumMonthly,
        PremiumYearly
    };

    /// <summary>The consumables, and what lands in the balance for each.</summary>
    public static readonly IReadOnlyDictionary<string, int> CoinPacks =
        new Dictionary<string, int>
        {
            // Multiples of the Discover swipe price, so a spent-down pack
            // ends at zero rather than at a stranded remainder.
            ["giftbox_coins_150"] = 150,
            // The double s is not a typo and must never be "fixed": the
            // clean id was created in App Store Connect, deleted by mistake,
            // and Apple never re-issues a spent id. Tidying it here would
            // silently disconnect the live product.
            ["giftbox_coinss_300"] = 300,
            ["giftbox_coins_600"] = 600,
            ["giftbox_coins_1500"] = 1500
        };
}
