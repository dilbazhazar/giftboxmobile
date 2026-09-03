using Giftbox.Application.Abstractions;
using Giftbox.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace Giftbox.Infrastructure.Persistence;

public sealed class SubscriptionRepository(GiftboxDbContext db)
    : ISubscriptionRepository
{
    public Task<Subscription?> FindByOriginalTransactionIdAsync(
        string originalTransactionId,
        CancellationToken ct) =>
        db.Subscriptions.FirstOrDefaultAsync(
            s => s.OriginalTransactionId == originalTransactionId, ct);

    public Task<Subscription?> LatestForUserAsync(Guid userId, CancellationToken ct) =>
        db.Subscriptions
            .AsNoTracking()
            .Where(s => s.UserId == userId)
            .OrderByDescending(s => s.ExpiresAt)
            .FirstOrDefaultAsync(ct);

    public Task AddAsync(Subscription subscription, CancellationToken ct) =>
        db.Subscriptions.AddAsync(subscription, ct).AsTask();

    /// <inheritdoc />
    public Task<int> ReleaseForUserAsync(Guid userId, CancellationToken ct) =>
        db.Subscriptions.Where(s => s.UserId == userId).ExecuteDeleteAsync(ct);

    public async Task<IReadOnlyList<User>> ExpiredPremiumAsync(
        DateTimeOffset expiredBefore,
        CancellationToken ct) =>
        await db.Users
            .Where(u => u.IsPremium)
            // Only accounts the store granted: a subscription row exists, and
            // every one of them is over. Premium set by hand for testing has
            // no rows, and the worker has no business revoking what it never
            // granted.
            .Where(u => db.Subscriptions.Any(s => s.UserId == u.Id))
            .Where(u => !db.Subscriptions.Any(s =>
                s.UserId == u.Id &&
                s.RevokedAt == null &&
                s.ExpiresAt > expiredBefore))
            .ToListAsync(ct);
}
