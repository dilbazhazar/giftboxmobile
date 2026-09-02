using Giftbox.Application.Abstractions;
using Giftbox.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace Giftbox.Infrastructure.Persistence;

public sealed class NotificationRepository(GiftboxDbContext db) : INotificationRepository
{
    public async Task<IReadOnlyList<Notification>> ForRecipientAsync(
        Guid recipientId,
        Guid? before,
        int limit,
        CancellationToken ct)
    {
        var query = db.Notifications
            .AsNoTracking()
            .Include(n => n.Actor).ThenInclude(a => a!.Avatar)
            .Where(n => n.RecipientId == recipientId)
            // Nothing from someone either of them has blocked. A block that
            // left the other person in your notifications would not be a
            // block.
            .Where(n => !db.UserBlocks.Any(b =>
                (b.BlockerId == recipientId && b.BlockedId == n.ActorId) ||
                (b.BlockerId == n.ActorId && b.BlockedId == recipientId)));

        if (before is { } cursor)
        {
            // Version 7 ids sort by time, so the last id of the previous page
            // is the whole cursor.
            query = query.Where(n => n.Id.CompareTo(cursor) < 0);
        }

        return await query
            .OrderByDescending(n => n.Id)
            .Take(limit)
            .ToListAsync(ct);
    }

    public Task<bool> ExistsAsync(
        Guid recipientId,
        Guid actorId,
        NotificationType type,
        Guid? targetId,
        CancellationToken ct) =>
        db.Notifications.AnyAsync(
            n => n.RecipientId == recipientId &&
                 n.ActorId == actorId &&
                 n.Type == type &&
                 n.TargetId == targetId,
            ct);

    public async Task AddAsync(Notification notification, CancellationToken ct) =>
        await db.Notifications.AddAsync(notification, ct);

    public Task<int> RemoveAsync(
        Guid recipientId,
        Guid actorId,
        NotificationType type,
        CancellationToken ct) =>
        db.Notifications
            .Where(n => n.RecipientId == recipientId &&
                        n.ActorId == actorId &&
                        n.Type == type)
            .ExecuteDeleteAsync(ct);

    public Task<int> MarkAllReadAsync(Guid recipientId, CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;
        return db.Notifications
            .Where(n => n.RecipientId == recipientId && n.ReadAt == null)
            .ExecuteUpdateAsync(s => s.SetProperty(n => n.ReadAt, now), ct);
    }

    public Task<int> UnreadCountAsync(Guid recipientId, CancellationToken ct) =>
        db.Notifications.CountAsync(
            n => n.RecipientId == recipientId && n.ReadAt == null,
            ct);
}

public sealed class DeviceTokenRepository(GiftboxDbContext db) : IDeviceTokenRepository
{
    public async Task RegisterAsync(
        Guid userId,
        string token,
        DevicePlatform platform,
        string language,
        CancellationToken ct)
    {
        var existing = await db.DeviceTokens
            .FirstOrDefaultAsync(t => t.Token == token, ct);

        if (existing is not null)
        {
            // Moved rather than duplicated: the same phone can belong to a
            // different person after a sign-out, and two rows would send the
            // first person's notifications to the second person's phone.
            existing.UserId = userId;
            existing.Platform = platform;
            existing.Language = language;
            existing.LastSeenAt = DateTimeOffset.UtcNow;
        }
        else
        {
            await db.DeviceTokens.AddAsync(
                new DeviceToken
                {
                    UserId = userId,
                    Token = token,
                    Platform = platform,
                    Language = language
                },
                ct);
        }

        await db.SaveChangesAsync(ct);
    }

    public async Task<IReadOnlyList<DeviceToken>> ForUserAsync(
        Guid userId,
        CancellationToken ct) =>
        await db.DeviceTokens
            .AsNoTracking()
            .Where(t => t.UserId == userId)
            .ToListAsync(ct);

    public async Task<IReadOnlyList<DeviceToken>> PageAsync(
        Guid afterId,
        int size,
        CancellationToken ct) =>
        await db.DeviceTokens
            .AsNoTracking()
            .Where(t => t.Id.CompareTo(afterId) > 0)
            .OrderBy(t => t.Id)
            .Take(size)
            .ToListAsync(ct);

    public Task RemoveAsync(string token, CancellationToken ct) =>
        db.DeviceTokens.Where(t => t.Token == token).ExecuteDeleteAsync(ct);
}
