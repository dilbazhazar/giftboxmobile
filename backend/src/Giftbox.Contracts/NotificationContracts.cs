namespace Giftbox.Contracts;

/// <summary>One of the people behind a notification.</summary>
public record NotificationActorResponse(
    string Id,
    string Username,
    string? DisplayName,
    MediaResponse? Avatar,
    bool IsPremium);

/// <summary>
/// One line in the list.
/// </summary>
/// <remarks>
/// Several events can arrive as one line — twenty-four likes on one photo are
/// one thing that happened to the reader. <paramref name="Actors"/> holds the
/// most recent few, newest first, and <paramref name="ActorCount"/> says how
/// many there were altogether, so the client can write "Ayşe, Mehmet and 22
/// others" in its own language.
/// <para>
/// No sentence crosses the wire. The type and the ids do; the wording is the
/// client's, because only the client knows what language the reader reads.
/// </para>
/// </remarks>
public record NotificationResponse(
    string Id,
    string Type,
    List<NotificationActorResponse> Actors,
    int ActorCount,
    string? TargetId,
    MediaResponse? TargetPreview,
    DateTimeOffset CreatedAt,
    bool IsUnread);

public record NotificationListResponse(
    List<NotificationResponse> Items,
    string? NextCursor,
    int UnreadCount);

/// <summary>A device that can be pushed to.</summary>
/// <remarks>
/// <paramref name="Platform"/> is IOS or ANDROID. Kept because the two need
/// different payload shapes on the way out, and because a token that stops
/// working should be traceable to the kind of device that stopped using it.
/// </remarks>
public record RegisterDeviceRequest(
    string Token,
    string Platform,
    string? Language = null);
