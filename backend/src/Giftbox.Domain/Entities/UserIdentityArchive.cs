namespace Giftbox.Domain.Entities;

/// <summary>
/// Who an account used to be, photographed the moment it changed.
/// </summary>
/// <remarks>
/// Deletion scrubs the user row in place — username, email and display name
/// are overwritten and were, until this table, simply gone. That is right for
/// the public surface and wrong for moderation: the person who harassed
/// someone and deleted their account five minutes later should not become
/// unidentifiable by doing so. A row lands here immediately before the two
/// events that rewrite identity — deletion and a username change — inside the
/// same transaction, so the archive cannot miss what the update succeeded in
/// erasing.
/// <para>
/// This is retained personal data of people who may have asked to leave, so
/// it stays narrow on purpose: only the identity fields, only the moderation
/// panel can read it, and nothing here feeds any user-facing feature.
/// </para>
/// </remarks>
public class UserIdentityArchive
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    /// <summary>The account this identity belonged to. No FK on purpose —
    /// the archive must outlive whatever happens to the user row.</summary>
    public Guid UserId { get; set; }

    public string Username { get; set; } = string.Empty;
    public string DisplayName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
    public string? GoogleSubject { get; set; }
    public string? AppleSubject { get; set; }

    /// <summary>`delete` or `username-change`.</summary>
    public string Reason { get; set; } = string.Empty;

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
}
