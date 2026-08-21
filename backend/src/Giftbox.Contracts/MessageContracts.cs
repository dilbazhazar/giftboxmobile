namespace Giftbox.Contracts;

public record MessagePreferencesResponse(string Policy);

public record PresencePreferenceResponse(bool SharesPresence);

public record UpdatePresencePreferenceRequest(bool SharesPresence);

public record UpdateMessagePreferencesRequest(string Policy);

public record ChatPeerResponse(
    string Id,
    string Username,
    string? DisplayName,
    MediaResponse? Avatar,
    bool IsOnline,
    DateTimeOffset? LastSeenAt,
    bool IsPremium);

/// <summary>One person's reaction, told from the reader's side.</summary>
public record MessageReactionResponse(string Emoji, string UserId, bool IsMine);

public record SetReactionRequest(string Emoji);

/// <summary>
/// One message.
/// </summary>
/// <remarks>
/// <paramref name="Status"/> is told from the reader's side and only ever
/// means something for messages they sent: <c>SENT</c> until the other person
/// has read past it, then <c>READ</c>. Nothing here is computed by the client,
/// because two clients with different clocks would disagree.
/// </remarks>
public record MessageResponse(
    string Id,
    string ConversationId,
    string SenderId,
    bool IsMine,
    string Kind,
    string? Text,
    MediaResponse? Media,
    string? ClientMessageId,
    MessageResponse? ReplyTo,
    string Status,
    List<MessageReactionResponse> Reactions,
    DateTimeOffset CreatedAt);

/// <summary>
/// A page of history, oldest last.
/// </summary>
/// <remarks>
/// <paramref name="NextCursor"/> points further into the past: a chat scrolls
/// backwards, so paging forwards in time would page in the wrong direction.
/// </remarks>
public record MessagePageResponse(List<MessageResponse> Items, string? NextCursor);

public record ConversationResponse(
    string Id,
    ChatPeerResponse Peer,
    string Kind,
    string? LastMessagePreview,
    string LastMessageKind,
    bool LastMessageIsMine,
    string LastMessageStatus,
    DateTimeOffset LastMessageAt,
    int UnreadCount,
    bool CanSend,
    string? SendBlockedReason);

public record ConversationListResponse(
    List<ConversationResponse> Items,
    string? NextCursor);

/// <summary>
/// Sending to a person rather than to a thread.
/// </summary>
/// <remarks>
/// The first message to someone must not require the client to create a
/// conversation first: two taps of "send" before the first response would
/// otherwise race into two threads.
/// </remarks>
public record SendMessageRequest(
    string? UserId,
    string ClientMessageId,
    string? Text,
    string? MediaId,
    string? ReplyToMessageId);

/// <summary>What the sender learns about where their message landed.</summary>
public record SendMessageResponse(
    MessageResponse Message,
    string ConversationId,
    string ConversationKind);

public record ReadReceiptRequest(DateTimeOffset? Until);

/// <summary>
/// What the realtime hub pushes.
/// </summary>
/// <remarks>
/// An envelope rather than a bare message for two reasons. The client needs to
/// know who it is from to show a notification, and a bare
/// <see cref="MessageResponse"/> carries a sender id and nothing else. And a
/// reaction arrives as the message it was left on, which looks identical to a
/// new message — <paramref name="Kind"/> is what keeps a thumbs-up from
/// announcing itself as an incoming message.
/// </remarks>
public record ChatEventEnvelope(
    string Kind,
    MessageResponse Message,
    ChatPeerResponse Sender,
    string ConversationKind)
{
    public const string KindMessage = "MESSAGE";
    public const string KindUpdate = "UPDATE";
}
