namespace Giftbox.Domain.Entities;

/// <summary>What happened.</summary>
public enum NotificationType
{
    /// <summary>Somebody asked to be your friend.</summary>
    FriendRequest,

    /// <summary>Somebody said yes to yours.</summary>
    FriendAccepted,

    /// <summary>Somebody who is not a friend wants to write to you.</summary>
    MessageRequest,

    /// <summary>Somebody liked one of your Posts.</summary>
    PostLiked,

    /// <summary>Somebody found and opened one of your Giftboxes.</summary>
    GiftboxOpened,

    /// <summary>Somebody signed up with your code, and you were paid.</summary>
    ReferralJoined
}

/// <summary>
/// One thing that happened to you, worth telling you about.
/// </summary>
/// <remarks>
/// Stored one row per event rather than pre-aggregated. "Ayşe, Mehmet and 22
/// others liked your photo" is a way of *reading* twenty-four events, not a
/// twenty-fourth kind of event — and collapsing on write would throw away who
/// the twenty-four were, which is exactly what the reader wants to see.
/// <para>
/// The row carries ids and a type, never a sentence. The wording belongs to
/// the client, which knows the reader's language; a notification written in
/// Turkish on the server is a notification that cannot be read in English.
/// </para>
/// </remarks>
public class Notification
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    /// <summary>Who is being told.</summary>
    public Guid RecipientId { get; set; }
    public User? Recipient { get; set; }

    /// <summary>Who did it.</summary>
    public Guid ActorId { get; set; }
    public User? Actor { get; set; }

    public NotificationType Type { get; set; }

    /// <summary>
    /// What it happened to — a Post, a Giftbox, a conversation.
    /// </summary>
    /// <remarks>
    /// Null for the kinds that are about the two people and nothing else, and
    /// deliberately untyped: a foreign key per target would mean a column per
    /// feature and a migration every time one is added.
    /// </remarks>
    public Guid? TargetId { get; set; }

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    /// <summary>When the list was opened after this arrived.</summary>
    public DateTimeOffset? ReadAt { get; set; }

    public bool IsUnread => ReadAt is null;

    /// <summary>
    /// The kinds that stand for a pending decision rather than a past event.
    /// </summary>
    /// <remarks>
    /// A friend request is shown at the top of the list as something to answer
    /// and is withdrawn from the list the moment it is answered — unlike a
    /// like, which stays because it happened.
    /// </remarks>
    public static bool IsPending(NotificationType type) =>
        type is NotificationType.FriendRequest or NotificationType.MessageRequest;
}
