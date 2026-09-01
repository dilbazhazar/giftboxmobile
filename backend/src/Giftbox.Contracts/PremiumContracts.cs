namespace Giftbox.Contracts;

/// <summary>One person who looked at a profile.</summary>
/// <remarks>
/// The identity fields are nullable and absent together. A free account is
/// shown that somebody looked and when, and is not shown who — and the way it
/// is not shown is that the server never says. Sending the name and asking the
/// app to blur it would put the answer in the response body of a feature people
/// are being asked to pay for; anyone who can read a network log would have it
/// for free, and the blur would be theatre.
/// </remarks>
public record ProfileVisitorResponse(
    string? Id,
    string? Username,
    string? DisplayName,
    MediaResponse? Avatar,
    bool IsPremium,
    int Visits,
    DateTimeOffset LastViewedAt,
    bool Hidden);

/// <summary>Who has been looking, as much of it as the reader may see.</summary>
/// <param name="UniqueVisitors">Distinct people, ever.</param>
/// <param name="TotalVisits">Every visit, including repeats by one person.</param>
/// <param name="Items">
/// Everyone for a paid account. For a free one, the most recent few with their
/// identities withheld.
/// </param>
/// <param name="HiddenCount">
/// How many more there are beyond <paramref name="Items"/>. Zero for a paid
/// account, because there is nothing left behind the wall.
/// </param>
/// <param name="Locked">
/// True when identities are being withheld. Sent explicitly rather than
/// inferred from a null name, so the app never has to guess whether somebody is
/// hidden or simply has no display name.
/// </param>
public record ProfileVisitorsResponse(
    int UniqueVisitors,
    int TotalVisits,
    List<ProfileVisitorResponse> Items,
    int HiddenCount,
    bool Locked);

/// <summary>What a free account has left today, and when it comes back.</summary>
/// <remarks>
/// Sent so the app can say "3 of 10 left" before somebody spends the tenth,
/// rather than only being able to explain the limit at the moment it stops
/// them. <paramref name="ResetsAt"/> is an instant, not a wall-clock time: the
/// day turns in Turkey, and a reader in Berlin should be told when that is for
/// them.
/// </remarks>
public record AllowanceResponse(
    bool IsPremium,
    int FriendRequestsUsed,
    int FriendRequestsLimit,
    int ConversationsUsed,
    int ConversationsLimit,
    DateTimeOffset ResetsAt);

/// <summary>One tile on the seven-day board.</summary>
public record DailyRewardDayResponse(
    int Day,
    int FreeAmount,
    int PremiumAmount,
    bool Claimed,
    bool Claimable);

/// <summary>Where the run stands.</summary>
/// <param name="Streak">
/// Which day of the run today is, 1 to 7. Computed from the claims, never sent
/// by the app: a client that can name its own streak names the seventh day
/// every morning.
/// </param>
/// <param name="ResetsAt">
/// When the next day begins. Sent as an instant, because the day turns in
/// Turkey and the reader may not be there.
/// </param>
public record DailyRewardsResponse(
    int Balance,
    int Streak,
    bool ClaimedToday,
    bool IsPremium,
    List<DailyRewardDayResponse> Days,
    DateTimeOffset ResetsAt,
    int AdsRemaining = 0,
    int AdAmount = 0);

/// <summary>What a claim paid.</summary>
/// <summary>A rewarded ad, handed out and waiting to be watched.</summary>
public record RewardedAdStartResponse(
    string ViewId,
    int Amount,
    int Remaining);

/// <summary>What watching one paid, and what is left of the day.</summary>
public record RewardedAdClaimResponse(
    int Amount,
    int Balance,
    int Remaining,
    DateTimeOffset ResetsAt,
    bool Verified = false);

public record DailyRewardClaimResponse(
    int Streak,
    int FreeAmount,
    int PremiumAmount,
    int Balance);
