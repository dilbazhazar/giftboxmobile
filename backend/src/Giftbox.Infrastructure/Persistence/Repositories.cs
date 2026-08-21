using Giftbox.Application.Abstractions;
using Giftbox.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace Giftbox.Infrastructure.Persistence;

public sealed class UserRepository(GiftboxDbContext db) : IUserRepository
{
    // The avatar comes along on every single-user read: it is part of what a
    // user *is* to the client, and fetching it separately would mean an extra
    // round trip on the hottest path in the app.
    public Task<User?> FindByAppleSubjectAsync(string subject, CancellationToken ct) =>
        db.Users
            .Include(u => u.Avatar)
            .FirstOrDefaultAsync(u => u.AppleSubject == subject, ct);

    public Task<User?> FindByGoogleSubjectAsync(string subject, CancellationToken ct) =>
        db.Users
            .Include(u => u.Avatar)
            .FirstOrDefaultAsync(u => u.GoogleSubject == subject, ct);

    public Task<User?> FindByIdAsync(Guid id, CancellationToken ct) =>
        db.Users
            .Include(u => u.Avatar)
            .FirstOrDefaultAsync(u => u.Id == id && u.DeletedAt == null, ct);

    public Task<bool> UsernameExistsAsync(
        string username,
        Guid? excludingUserId,
        CancellationToken ct) =>
        db.Users.AnyAsync(
            u => u.Username == username &&
                 (excludingUserId == null || u.Id != excludingUserId),
            ct);

    public Task<bool> PhoneExistsAsync(string phoneNumber, CancellationToken ct) =>
        db.Users.AnyAsync(u => u.PhoneNumber == phoneNumber, ct);

    public Task<bool> FriendCodeExistsAsync(string friendCode, CancellationToken ct) =>
        db.Users.AnyAsync(u => u.FriendCode == friendCode, ct);

    public Task<User?> FindByFriendCodeAsync(string friendCode, CancellationToken ct) =>
        db.Users
            .Include(u => u.Avatar)
            .FirstOrDefaultAsync(
                u => u.FriendCode == friendCode && u.DeletedAt == null,
                ct);

    public async Task AddAsync(User user, CancellationToken ct) =>
        await db.Users.AddAsync(user, ct);
}

public sealed class RefreshTokenRepository(GiftboxDbContext db) : IRefreshTokenRepository
{
    public Task<RefreshToken?> FindByHashAsync(string hash, CancellationToken ct) =>
        db.RefreshTokens
            .Include(t => t.User)
            .FirstOrDefaultAsync(t => t.TokenHash == hash, ct);

    public async Task AddAsync(RefreshToken token, CancellationToken ct) =>
        await db.RefreshTokens.AddAsync(token, ct);

    /// <summary>
    /// Revokes every live token for a user. Used on sign-out, on deletion, and
    /// when a already-rotated token is presented — which means it leaked.
    /// </summary>
    public async Task RevokeChainAsync(Guid userId, CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;
        await db.RefreshTokens
            .Where(t => t.UserId == userId && t.RevokedAt == null)
            .ExecuteUpdateAsync(s => s.SetProperty(t => t.RevokedAt, now), ct);
    }
}
