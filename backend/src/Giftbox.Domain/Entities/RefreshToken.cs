namespace Giftbox.Domain.Entities;

/// <summary>
/// A rotating refresh token.
/// </summary>
/// <remarks>
/// Only the hash is stored: a database dump must not hand out live sessions.
/// Each use mints a replacement and revokes the old one, so presenting a token
/// that was already exchanged is evidence of theft — the whole chain is then
/// revoked rather than the single token.
/// </remarks>
public class RefreshToken
{
    public Guid Id { get; set; } = Guid.CreateVersion7();

    public Guid UserId { get; set; }
    public User? User { get; set; }

    /// <summary>SHA-256 of the token that was handed to the client.</summary>
    public required string TokenHash { get; set; }

    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
    public DateTimeOffset ExpiresAt { get; set; }
    public DateTimeOffset? RevokedAt { get; set; }

    /// <summary>Set when this token was rotated, forming the chain.</summary>
    public string? ReplacedByTokenHash { get; set; }

    /// <summary>Kept for auditing a suspicious refresh.</summary>
    public string? CreatedByIp { get; set; }

    public bool IsExpired => DateTimeOffset.UtcNow >= ExpiresAt;
    public bool IsRevoked => RevokedAt is not null;
    public bool IsActive => !IsRevoked && !IsExpired;
}
