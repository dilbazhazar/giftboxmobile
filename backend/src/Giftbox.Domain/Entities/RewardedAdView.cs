namespace Giftbox.Domain.Entities;

/// <summary>
/// One rewarded ad, from the moment it was asked for to the moment it paid.
/// </summary>
/// <remarks>
/// A row rather than a counter, because the reward has to be attached to
/// something. The ad is watched on the phone and the phone is the only witness
/// — so the least the server can do is insist that the thing being claimed is
/// a thing it handed out: started here, once, by this account, long enough ago
/// to have actually played.
/// <para>
/// <see cref="EarnedAt"/> is the whole guard. It is stamped by a statement
/// that only matches a row where it is still null, so a completion sent twice
/// — a retry, a second tap, a replayed request — moves nothing the second
/// time. That same id is the ledger's subject, which makes the payment
/// idempotent for the same reason and by the same index.
/// </para>
/// <para>
/// What this is not is proof. Google can be asked to confirm a view
/// server-side (SSV), and until that is wired up a determined person with the
/// app's own API can claim a view they did not watch. The daily cap is what
/// bounds that, and it is deliberately smaller than what the daily run pays
/// for opening the app: there is more to gain by showing up than by cheating.
/// </para>
/// </remarks>
public class RewardedAdView
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid UserId { get; set; }
    public User? User { get; set; }

    /// <summary>The day it counts against, in <see cref="Quotas.Zone"/>.</summary>
    public DateOnly Day { get; set; }

    public DateTimeOffset StartedAt { get; set; } = DateTimeOffset.UtcNow;

    /// <summary>When it was watched through. Null while it is still pending.</summary>
    public DateTimeOffset? EarnedAt { get; set; }

    /// <summary>What it paid, stamped so a price change cannot rewrite history.</summary>
    public int Amount { get; set; }

    /// <summary>
    /// When Google confirmed the view, server to server.
    /// </summary>
    /// <remarks>
    /// The phone is not a witness. A rewarded ad's reward is reported by the
    /// SDK on the device, which means the app's own API can be asked to pay
    /// for an advert nobody watched. Google will instead call us directly,
    /// signed, and this is the stamp that call leaves.
    /// <para>
    /// Null does not mean fraud. The callback can be late, and it is absent
    /// entirely until the URL has been pasted into the AdMob console — which
    /// is why refusing an unverified claim is a setting rather than the only
    /// behaviour.
    /// </para>
    /// </remarks>
    public DateTimeOffset? VerifiedAt { get; set; }

    /// <summary>Google's own id for the view, from the callback.</summary>
    /// <remarks>
    /// Kept so a payment can be matched against AdMob's reporting when
    /// somebody asks where a coin came from. Not used to decide anything.
    /// </remarks>
    public string? TransactionId { get; set; }
}

/// <summary>How many ads a day, and what one is worth.</summary>
/// <remarks>
/// Here rather than in the service, because the app draws both numbers — "5
/// left today", "earn 15 GiftCoins" — and a price written down in two places
/// is a price that will disagree with itself.
/// </remarks>
public static class RewardedAds
{
    /// <summary>
    /// Five a day.
    /// </summary>
    /// <remarks>
    /// Enough to be worth opening the screen for and few enough that the app
    /// does not become a place people go to watch adverts. Seventy-five coins
    /// is five Discover swipes; the seventh day of the run alone pays more
    /// than a fortnight of this.
    /// </remarks>
    public const int DailyLimit = 5;

    /// <summary>The same fifteen a Discover swipe costs, so one ad is one look.</summary>
    public const int Amount = GiftCoinPrices.DiscoverOpen;

    /// <summary>
    /// The least time that could have contained an ad.
    /// </summary>
    /// <remarks>
    /// A rewarded ad cannot be skipped before five seconds, so a completion
    /// arriving sooner than that did not come from watching one. It is a floor,
    /// not a measurement — the point is only that a script cannot start and
    /// finish five views in a second.
    /// </remarks>
    public static readonly TimeSpan MinimumWatch = TimeSpan.FromSeconds(5);

    /// <summary>
    /// How long a started view stays claimable.
    /// </summary>
    /// <remarks>
    /// Long enough for a slow fill and a phone call in the middle; short
    /// enough that a batch of ids cannot be collected today and cashed in
    /// tomorrow, when the day's count has gone back to zero.
    /// </remarks>
    public static readonly TimeSpan Window = TimeSpan.FromMinutes(15);
}
