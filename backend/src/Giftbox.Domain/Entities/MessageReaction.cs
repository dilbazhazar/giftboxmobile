namespace Giftbox.Domain.Entities;

/// <summary>
/// One person's reaction to one message.
/// </summary>
/// <remarks>
/// One row per person per message: reacting again replaces the emoji rather
/// than stacking, which is what every messenger does and what people expect.
/// The emoji is stored as text because the set is the user's keyboard, not a
/// list we get to choose — a fixed enum would be out of date the moment a new
/// emoji ships.
/// </remarks>
public class MessageReaction
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid MessageId { get; set; }
    public Guid UserId { get; set; }

    /// <summary>A single emoji. Length is generous: many are several code points.</summary>
    public required string Emoji { get; set; }

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    public Message? Message { get; set; }

    public const int MaxEmojiLength = 32;
}
