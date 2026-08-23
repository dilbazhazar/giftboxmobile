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
/// The account is keyed on the provider subject, not the email: a provider
/// account can change its email address, and matching on email would let a
/// recycled address take over somebody else's profile. Apple makes that
/// doubly true — it hands out relay addresses that the user can turn off.
/// <para>
/// Both subjects are nullable because an account arrives through one provider
/// or the other. At least one is always set; which one is whichever door the
/// person came through.
/// </para>
/// </remarks>
public class User
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    /// <summary>Google's stable <c>sub</c> claim. Unique when present.</summary>
    public string? GoogleSubject { get; set; }

    /// <summary>
    /// Apple's stable <c>sub</c> claim. Unique when present.
    /// </summary>
    /// <remarks>
    /// Scoped to our developer team, so it is stable for this app and useless
    /// anywhere else — which is the property that makes it safe to key on.
    /// </remarks>
    public string? AppleSubject { get; set; }

    public required string Email { get; set; }

    /// <summary>Lowercase handle. Unique, case-insensitively.</summary>
    public required string Username { get; set; }

    public required string DisplayName { get; set; }

    /// <summary>E.164. Unique: one number backs one account.</summary>
    public required string PhoneNumber { get; set; }

    /// <summary>Public, typeable, and deliberately not the database id.</summary>
    public required string FriendCode { get; set; }

    /// <summary>
    /// A line under the name. Twenty characters.
    /// </summary>
    /// <remarks>
    /// Short on purpose. The bio sits beside a photo and above a grid, and a
    /// paragraph there pushes the person's actual work off the screen. Twenty
    /// characters is a handle, a city, an emoji or two — enough to say who
    /// you are and not enough to write instead of posting.
    /// <para>
    /// The column stays wider than the rule: bios written before it existed
    /// are left alone rather than truncated behind their author's back. The
    /// limit applies to what is written from now on.
    /// </para>
    /// </remarks>
    public const int MaxBioLength = 20;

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

    /// <summary>GiftCoins held.</summary>
    /// <remarks>
    /// A balance rather than a ledger, for now. The day these can be spent on
    /// something that can fail halfway, this becomes a sum over transactions —
    /// but a column that is only ever added to does not need a ledger to be
    /// correct, and a ledger nobody reads is a table nobody maintains.
    /// <para>
    /// Written only by the server. There is no endpoint that sets it.
    /// </para>
    /// </remarks>
    public int GiftCoins { get; set; }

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
