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
    int NewConversationsUsed,
    int NewConversationsLimit,
    int OpenConversations,
    int OpenConversationsLimit,
    DateTimeOffset ResetsAt);
