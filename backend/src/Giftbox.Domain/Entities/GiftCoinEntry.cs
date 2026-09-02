namespace Giftbox.Domain.Entities;

/// <summary>What a GiftCoin movement was for.</summary>
public enum GiftCoinReason
{
    /// <summary>
    /// What was already in the account when the ledger was created.
    /// </summary>
    /// <remarks>
    /// One row per account that had coins before any of this existed. Without
    /// it the ledger starts in the middle of a story: somebody with three
    /// hundred coins and two entries explaining forty-five of them, and no
    /// answer for the rest. The point of keeping a ledger is that the balance
    /// can be accounted for, and a ledger that cannot account for its own
    /// first day is not one.
    /// </remarks>
    OpeningBalance,

    /// <summary>Claimed from the seven-day run.</summary>
    DailyReward,

    /// <summary>Opened a Giftbox in another city from Discover.</summary>
    DiscoverOpen,

    /// <summary>
    /// Brought a friend, or was brought by one.
    /// </summary>
    /// <remarks>
    /// The subject is the referral row, shared by both sides' entries: the
    /// unique index is (user, reason, subject), so the same event pays each
    /// person once and nobody twice.
    /// </remarks>
    Referral,

    /// <summary>
    /// Watched a rewarded advert through.
    /// </summary>
    /// <remarks>
    /// The subject is the view the server handed out before the ad played,
    /// which is what stops the same watch being cashed in twice.
    /// </remarks>
    RewardedAd,

    /// <summary>
    /// Bought, with money, through the store.
    /// </summary>
    /// <remarks>
    /// The subject is a Guid derived deterministically from Apple's
    /// transaction id, which is what makes crediting idempotent: however many
    /// times the same receipt is submitted — a retry, a restore, a second
    /// device — the unique index sees the same subject and pays once.
    /// </remarks>
    Purchase,

    /// <summary>
    /// Put there by hand, by us.
    /// </summary>
    /// <remarks>
    /// Testing, and making somebody whole after something went wrong. It has a
    /// name of its own rather than being folded into one of the others so that
    /// the ledger never claims a person earned something we gave them — the
    /// only thing this table is for is being able to answer where a balance
    /// came from, and the answer "we put it there" has to be sayable.
    /// <para>
    /// The subject is whatever the operator chose, and is what stops a script
    /// run twice from paying twice.
    /// </para>
    /// </remarks>
    Grant
}

/// <summary>What things cost.</summary>
/// <remarks>
/// Here rather than in the service that charges, because a price the client
/// also has to display is a number two places will otherwise write down
/// separately and one of them will forget to change.
/// </remarks>
public static class GiftCoinPrices
{
    /// <summary>One Giftbox, opened from Discover.</summary>
    public const int DiscoverOpen = 15;
}

/// <summary>
/// One movement of a balance.
/// </summary>
/// <remarks>
/// The balance on the account is the answer; this is the record of how it got
/// there. It arrived the day coins started being spent rather than only
/// earned, because a number that goes down is a number somebody eventually
/// asks about, and "you had 300 and now you have 45" is not something a single
/// column can answer.
/// <para>
/// <see cref="SubjectId"/> plus <see cref="Reason"/> is what makes charging
/// safe to repeat. A Giftbox is paid for once by a given person, forever: a
/// retry after a dropped connection, a second swipe onto the same card, or the
/// same box surfacing again months later all land on the unique index and
/// change nothing. Without it the honest failures — the crash between the
/// charge and the picture — are indistinguishable from a second look, and the
/// person is charged for both.
/// </para>
/// <para>
/// <see cref="BalanceAfter"/> is written down rather than recomputed, so a row
/// can be read on its own and a gap in the arithmetic is visible instead of
/// being silently smoothed over by a later SUM.
/// </para>
/// </remarks>
public class GiftCoinEntry
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid UserId { get; set; }
    public User? User { get; set; }

    public GiftCoinReason Reason { get; set; }

    /// <summary>Signed: positive earned, negative spent.</summary>
    public int Delta { get; set; }

    /// <summary>The balance once this had been applied.</summary>
    public int BalanceAfter { get; set; }

    /// <summary>
    /// What it was for — the Giftbox opened, the reward day claimed.
    /// </summary>
    /// <remarks>
    /// Not a foreign key. Giftboxes expire and are deleted; the account's
    /// financial history should not disappear with them, and a cascade would
    /// take it.
    /// </remarks>
    public Guid SubjectId { get; set; }

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
}
