namespace Giftbox.Domain.Entities;

public enum UserStatus
{
    Active,
    Restricted,
    Suspended,
    Banned
}

/// <summary>
/// A Giftbox account.
/// </summary>
/// <remarks>
/// The account is keyed on the provider subject, not the email: a Google
/// account can change its email address, and matching on email would let a
/// recycled address take over somebody else's profile.
/// </remarks>
public class User
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    /// <summary>Google's stable <c>sub</c> claim. Unique.</summary>
    public required string GoogleSubject { get; set; }

    public required string Email { get; set; }

    /// <summary>Lowercase handle. Unique, case-insensitively.</summary>
    public required string Username { get; set; }

    public required string DisplayName { get; set; }

    /// <summary>E.164. Unique: one number backs one account.</summary>
    public required string PhoneNumber { get; set; }

    /// <summary>Public, typeable, and deliberately not the database id.</summary>
    public required string FriendCode { get; set; }

    public string? Bio { get; set; }

    /// <summary>Points at a row in <c>media</c> once avatars are uploaded.</summary>
    public Guid? AvatarMediaId { get; set; }
    public Media? Avatar { get; set; }

    /// <summary>
    /// The provider photo captured at sign-up, kept until the user uploads
    /// their own. Not a secret, and cheaper than proxying Google's CDN.
    /// </summary>
    public string? AvatarUrl { get; set; }

    /// <summary>
    /// Server-derived entitlement. Never accepted from a client.
    /// </summary>
    public bool IsPremium { get; set; }

    /// <summary>
    /// Who may reach this inbox directly. The recipient's rule, enforced on
    /// the server: a sender's client has no say in it.
    /// </summary>
    public MessagePolicy MessagePolicy { get; set; } = MessagePolicy.Everyone;

    /// <summary>
    /// Whether this person's online status is shared.
    /// </summary>
    /// <remarks>
    /// Turning it off is symmetric: they stop being visible and stop seeing
    /// others. Presence is worth something only if everyone in it is
    /// contributing, and one-way visibility is a way to watch people without
    /// being watched.
    /// </remarks>
    public bool SharesPresence { get; set; } = true;

    public UserStatus Status { get; set; } = UserStatus.Active;

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset UpdatedAt { get; set; } = DateTimeOffset.UtcNow;

    /// <summary>Soft delete, so an audit trail survives the account.</summary>
    public DateTimeOffset? DeletedAt { get; set; }

    public List<RefreshToken> RefreshTokens { get; set; } = [];

    public bool IsDeleted => DeletedAt is not null;
    public bool CanSignIn => !IsDeleted && Status is UserStatus.Active or UserStatus.Restricted;
}
