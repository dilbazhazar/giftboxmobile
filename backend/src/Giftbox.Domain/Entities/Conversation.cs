namespace Giftbox.Domain.Entities;

/// <summary>Where a message from a stranger is allowed to land.</summary>
public enum MessagePolicy
{
    /// <summary>Anyone reaches the inbox directly.</summary>
    Everyone,

    /// <summary>Friends reach the inbox; everyone else lands in requests.</summary>
    FriendsOnly
}

public enum ConversationState
{
    /// <summary>A real thread, visible to both.</summary>
    Direct,

    /// <summary>Waiting on the recipient. Not yet in their inbox.</summary>
    Request,

    /// <summary>The recipient refused it.</summary>
    Declined
}

/// <summary>
/// A thread between two people.
/// </summary>
/// <remarks>
/// One row per pair, ordered the same way <see cref="Friendship"/> is, for the
/// same reason: two people opening a thread with each other at the same moment
/// must collide in the database rather than produce two threads that then
/// diverge.
/// <para>
/// Read state is a timestamp per side rather than a flag per message. Unread
/// counts and the sender's read receipt both fall out of one comparison, and
/// marking a hundred messages read is one write instead of a hundred.
/// </para>
/// </remarks>
public class Conversation
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid UserAId { get; set; }
    public Guid UserBId { get; set; }

    /// <summary>Who wrote first. Decides who may accept or decline.</summary>
    public Guid InitiatedById { get; set; }

    /// <summary>
    /// When the recipient let this person in, if they ever did.
    /// </summary>
    /// <remarks>
    /// The difference between a thread that is open because two people are
    /// friends and one that is open because somebody said yes. The first
    /// closes when the friendship ends; the second does not, or "accept"
    /// would be a button that grants nothing.
    /// </remarks>
    public DateTimeOffset? AcceptedAt { get; set; }

    public ConversationState State { get; set; } = ConversationState.Direct;

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    /// <summary>Drives the ordering of the inbox.</summary>
    public DateTimeOffset LastMessageAt { get; set; } = DateTimeOffset.UtcNow;

    public DateTimeOffset? UserALastReadAt { get; set; }
    public DateTimeOffset? UserBLastReadAt { get; set; }

    /// <summary>
    /// How far each side's device has actually received.
    /// </summary>
    /// <remarks>
    /// The middle rung of the ladder the sender watches: sent means the server
    /// has it, delivered means their phone has it, read means they looked. It
    /// is tracked per side and as a timestamp, for the same reason reading is
    /// — one comparison answers it for every message in the thread.
    /// </remarks>
    public DateTimeOffset? UserADeliveredAt { get; set; }
    public DateTimeOffset? UserBDeliveredAt { get; set; }

    /// <summary>
    /// When each side last cleared the thread.
    /// </summary>
    /// <remarks>
    /// Deleting a conversation hides it from the person who deleted it and
    /// nobody else. Removing it for both would let one person erase the other
    /// person's copy of a conversation they were part of, which is not a
    /// power a chat should hand out.
    /// </remarks>
    public DateTimeOffset? UserAClearedAt { get; set; }
    public DateTimeOffset? UserBClearedAt { get; set; }

    public User? UserA { get; set; }
    public User? UserB { get; set; }

    public List<Message> Messages { get; set; } = [];

    public List<MessageReaction> Reactions { get; set; } = [];

    public static (Guid A, Guid B) Pair(Guid first, Guid second) =>
        first.CompareTo(second) <= 0 ? (first, second) : (second, first);

    public bool IsParticipant(Guid userId) =>
        userId == UserAId || userId == UserBId;

    public Guid OtherId(Guid userId) => userId == UserAId ? UserBId : UserAId;

    public User? Other(Guid userId) => userId == UserAId ? UserB : UserA;

    public DateTimeOffset? LastReadAt(Guid userId) =>
        userId == UserAId ? UserALastReadAt : UserBLastReadAt;

    public DateTimeOffset? DeliveredAt(Guid userId) =>
        userId == UserAId ? UserADeliveredAt : UserBDeliveredAt;

    /// <summary>
    /// Records that a device has received everything up to <paramref name="at"/>.
    /// </summary>
    /// <returns>True when the mark actually moved.</returns>
    /// <remarks>
    /// The return value is what stops a receipt storm: every inbox load would
    /// otherwise tell the other side something it already knew.
    /// </remarks>
    public bool MarkDelivered(Guid userId, DateTimeOffset at)
    {
        var current = DeliveredAt(userId);
        if (current is not null && current >= at) return false;

        if (userId == UserAId) UserADeliveredAt = at; else UserBDeliveredAt = at;
        return true;
    }

    public DateTimeOffset? ClearedAt(Guid userId) =>
        userId == UserAId ? UserAClearedAt : UserBClearedAt;

    public void Clear(Guid userId, DateTimeOffset at)
    {
        if (userId == UserAId) UserAClearedAt = at; else UserBClearedAt = at;
        // Clearing is also reading: nothing left behind may come back as a
        // badge on a thread the user just emptied.
        MarkRead(userId, at);
    }

    public void MarkRead(Guid userId, DateTimeOffset at)
    {
        // Never moves backwards: an out-of-order call from a reconnecting
        // client must not resurrect messages the user has already seen.
        if (userId == UserAId)
        {
            if (UserALastReadAt is null || UserALastReadAt < at) UserALastReadAt = at;
        }
        else
        {
            if (UserBLastReadAt is null || UserBLastReadAt < at) UserBLastReadAt = at;
        }

        // Anything read has obviously arrived. Without this a thread read from
        // a device that never reported delivery would show read messages that
        // were somehow never delivered.
        MarkDelivered(userId, at);
    }

    /// <summary>
    /// True when a new message should reach <paramref name="userId"/> live.
    /// </summary>
    /// <remarks>
    /// Wider than <see cref="IsVisibleTo"/>, which answers "is this in their
    /// inbox". A request is not in the inbox but the recipient still has to
    /// learn about it — it is sitting in their requests tab waiting for an
    /// answer. Only a thread they refused reaches nobody.
    /// </remarks>
    public bool ShouldNotify(Guid userId) =>
        State != ConversationState.Declined || InitiatedById == userId;

    /// <summary>True when the thread is in <paramref name="userId"/>'s inbox.</summary>
    public bool IsVisibleTo(Guid userId) => State switch
    {
        ConversationState.Direct => true,
        // The sender keeps their own copy of a request either way; only the
        // recipient's view is conditional.
        ConversationState.Request => InitiatedById == userId,
        ConversationState.Declined => InitiatedById == userId,
        _ => false
    };
}

public enum MessageKind { Text, Image, System }

public class Message
{
    /// <summary>
    /// Version 7, so the id sorts by creation time and works as the paging
    /// cursor without a second column to tie-break on.
    /// </summary>
    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid ConversationId { get; set; }
    public Guid SenderId { get; set; }

    public MessageKind Kind { get; set; } = MessageKind.Text;

    public string? Text { get; set; }

    public Guid? MediaId { get; set; }
    public Media? Media { get; set; }

    public Guid? ReplyToMessageId { get; set; }
    public Message? ReplyTo { get; set; }

    /// <summary>
    /// The sender's own id for this message.
    /// </summary>
    /// <remarks>
    /// Unique per sender within a thread, so a retry after a dropped
    /// connection returns the message that already exists instead of writing
    /// a second one. Without it, "did that send?" is unanswerable.
    /// </remarks>
    public required string ClientMessageId { get; set; }

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    public DateTimeOffset? DeletedAt { get; set; }

    public Conversation? Conversation { get; set; }
    public User? Sender { get; set; }

    public List<MessageReaction> Reactions { get; set; } = [];

    public const int MaxTextLength = 2000;
}
