namespace Giftbox.Contracts;

/// <summary>
/// Where two people stand, told from the caller's side.
/// </summary>
/// <remarks>
/// Wire values are <c>NONE</c>, <c>OUTGOING_PENDING</c>,
/// <c>INCOMING_PENDING</c>, <c>ACCEPTED</c> and <c>BLOCKED</c>. Pending is
/// split by direction because the two demand entirely different buttons.
/// </remarks>
public record FriendshipStateResponse(string State);

public record SendFriendRequestRequest(string UserId);

public record FriendResponse(
    string Id,
    string Username,
    string? DisplayName,
    MediaResponse? Avatar,
    string State,
    bool IsOnline,
    bool IsPremium);

public record FriendListResponse(List<FriendResponse> Items, string? NextCursor);

/// <summary>Someone the caller has blocked, as shown on the management list.</summary>
/// <remarks>
/// The avatar is included here and hidden everywhere else a blocked person
/// appears: an inbox has no business showing a blocked face, but the list
/// whose whole purpose is recognising who to unblock does.
/// </remarks>
public record BlockedUserResponse(
    string Id,
    string Username,
    string? DisplayName,
    MediaResponse? Avatar);

public record BlockedListResponse(List<BlockedUserResponse> Items);

/// <summary>
/// An incoming request, with the one number that helps decide on it.
/// </summary>
/// <remarks>
/// <paramref name="MutualCount"/> is carried here and nowhere else: deciding
/// whether to accept a stranger is the only moment it changes an outcome, and
/// counting shared friends for every row of an established friends list would
/// be work spent on a number nobody reads.
/// </remarks>
public record FriendRequestResponse(
    string Id,
    string Username,
    string? DisplayName,
    MediaResponse? Avatar,
    int MutualCount,
    DateTimeOffset RequestedAt,
    bool IsPremium);

public record FriendRequestListResponse(List<FriendRequestResponse> Items);

/// <summary>
/// Someone else's profile: what anyone may see, and nothing more.
/// </summary>
/// <remarks>
/// No email and no phone number. Those are contact details, they were given
/// to us for sign-in and safety, and no amount of "the client will not show
/// it" makes putting them on the wire acceptable.
/// </remarks>
public record PublicUserResponse(
    string Id,
    string Username,
    string? DisplayName,
    MediaResponse? Avatar,
    string? Bio,
    bool IsPremium,
    string State,
    int FriendCount,
    int GiftboxCount,
    int PostCount);
