namespace Giftbox.Domain.Entities;

public enum DevicePlatform { Ios, Android }

/// <summary>
/// Somewhere a push can be delivered.
/// </summary>
/// <remarks>
/// One row per device, keyed on the token Firebase issued. Tokens move between
/// accounts — sign out on a phone, sign in as someone else, and the same token
/// now belongs to the second person — so registering one takes it from
/// whoever held it before rather than adding a second row. Getting that wrong
/// sends one person's notifications to another person's phone.
/// </remarks>
public class DeviceToken
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid UserId { get; set; }
    public User? User { get; set; }

    /// <summary>The FCM registration token. Unique.</summary>
    public required string Token { get; set; }

    public DevicePlatform Platform { get; set; }

    /// <summary>
    /// The language this device reads, as a two-letter code.
    /// </summary>
    /// <remarks>
    /// Kept because a push banner is drawn by the operating system from text
    /// the server supplies, so the server has to know what language to write
    /// in. The device is the only thing that knows, and registration is the
    /// moment it can say so.
    /// </remarks>
    public string Language { get; set; } = "en";

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;

    /// <summary>Refreshed whenever the app registers it again.</summary>
    public DateTimeOffset LastSeenAt { get; set; } = DateTimeOffset.UtcNow;

    public const int MaxTokenLength = 512;
}
