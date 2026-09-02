namespace Giftbox.Domain.Entities;

/// <summary>
/// Which of the two lists a person is in.
/// </summary>
/// <remarks>
/// It exists to answer one question — whose Giftboxes should this person be
/// shown — and nothing else reads it. Set once, at registration, and not
/// editable afterwards: a filter people can flip is a filter that means
/// nothing, because being discovered by the other half of the map is worth
/// enough that somebody would flip it. Getting it wrong is a support matter,
/// and lying about it is a report reason.
/// <para>
/// Nullable on the account rather than defaulted, because accounts existed
/// before this did and a default would be a guess written into the database
/// as though it were an answer. Null means nobody has asked yet.
/// </para>
/// </remarks>
public enum Gender
{
    Female,
    Male
}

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
    /// <summary>
    /// Optional, unverified, and kept only because somebody may want to be
    /// reachable.
    /// </summary>
    /// <remarks>
    /// It used to be required at registration. Apple's 5.1.1(v) forbids
    /// demanding personal information that is not directly relevant to the
    /// core functionality, and this was not: nothing sends to it, nothing
    /// signs in with it, and no code path reads it except the profile screen
    /// that shows it back. It was justified as one-number-one-account, but
    /// with no verification step that argument does not survive contact with
    /// anybody willing to type different digits.
    /// <para>
    /// Requiring it also undercut Sign in with Apple, whose entire purpose is
    /// letting somebody withhold exactly this kind of detail.
    /// </para>
    /// <para>
    /// The unique index stays: Postgres allows any number of NULLs, so it
    /// still stops two accounts claiming the same real number without
    /// stopping two accounts from claiming none.
    /// </para>
    /// </remarks>
    public string? PhoneNumber { get; set; }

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

    /// <summary>
    /// Which half of the map this person is listed under. Null until asked.
    /// </summary>
    public Gender? Gender { get; set; }

    /// <summary>
    /// The date given at registration. Not editable, and not asked twice.
    /// </summary>
    /// <remarks>
    /// It exists to keep the app to the audience it is rated for. Discover
    /// deals strangers to each other across a country and the map puts people
    /// within walking distance of a photograph; both stores read that as an
    /// adult product, and an age rating nobody is asked about is a rating that
    /// cannot be enforced.
    /// <para>
    /// A date rather than an age, because an age is only true for a year. The
    /// check runs at registration and the number it produces stays correct
    /// for ever afterwards without anybody rewriting a row.
    /// </para>
    /// <para>
    /// Nullable because accounts existed before the question did. Their
    /// birthdays are unknown and will stay unknown — backfilling a guess is
    /// worse than admitting the gap.
    /// </para>
    /// </remarks>
    public DateOnly? BirthDate { get; set; }

    /// <summary>GiftCoins held.</summary>
    /// <remarks>
    /// The running balance, and every change to it is also a row in
    /// <see cref="GiftCoinEntry"/>. It stopped being a column that is only
    /// ever added to the day Discover started charging for something that can
    /// fail halfway through; a number that can go down is a number somebody
    /// will eventually ask to have explained.
    /// <para>
    /// Kept alongside the ledger rather than summed from it on every read.
    /// The ledger is the record, this is the answer, and they are written in
    /// the same transaction so they cannot disagree.
    /// </para>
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

    /// <summary>Why, when a ban was the answer. Shown to nobody but admins
    /// and quoted in the email the person receives.</summary>
    public string? BanReason { get; set; }

    public DateTimeOffset? BannedAt { get; set; }

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset UpdatedAt { get; set; } = DateTimeOffset.UtcNow;

    /// <summary>Soft delete, so an audit trail survives the account.</summary>
    public DateTimeOffset? DeletedAt { get; set; }

    public List<RefreshToken> RefreshTokens { get; set; } = [];

    public bool IsDeleted => DeletedAt is not null;
    public bool CanSignIn => !IsDeleted && Status is UserStatus.Active or UserStatus.Restricted;
}
