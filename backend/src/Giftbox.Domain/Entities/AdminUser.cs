namespace Giftbox.Domain.Entities;

/// <summary>
/// Somebody allowed into the management panel.
/// </summary>
/// <remarks>
/// A separate table, not a flag on <see cref="User"/>. Admins are not users
/// with more power — they are a different kind of principal with a different
/// door (username and password instead of Google or Apple), a different token
/// audience, and no presence in the app at all. Folding them into the user
/// table would mean every user-shaped query in the codebase has to remember
/// to exclude them, forever, and the first one that forgets leaks an admin
/// into Discover.
/// <para>
/// The hash is PBKDF2 and the plaintext exists nowhere: not in the
/// repository, not in a migration, not in a seeding script anyone commits.
/// The row is inserted by hand on the server, which is also how it is
/// rotated.
/// </para>
/// </remarks>
public class AdminUser
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    public string Username { get; set; } = string.Empty;

    /// <summary>`pbkdf2-sha256$iterations$saltBase64$hashBase64`.</summary>
    public string PasswordHash { get; set; } = string.Empty;

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset? LastLoginAt { get; set; }
}

/// <summary>
/// One thing an admin did, written down.
/// </summary>
/// <remarks>
/// An admin panel without an audit trail is a shared password with a UI.
/// Every action that touches somebody's account — a ban, an unban, a
/// takedown, a report closed — lands here with who did it and when, so that
/// "who banned this person and why" is a query rather than a memory.
/// </remarks>
public class AdminAction
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid AdminId { get; set; }
    public AdminUser? Admin { get; set; }

    /// <summary>`ban`, `unban`, `giftbox-delete`, `report-resolve`…</summary>
    public string Action { get; set; } = string.Empty;

    /// <summary>What it was done to — a user, a giftbox, a report.</summary>
    public Guid? TargetId { get; set; }

    /// <summary>The reason typed at the time, kept verbatim.</summary>
    public string? Detail { get; set; }

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
}
