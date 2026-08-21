using Giftbox.Application.Abstractions;
using Giftbox.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace Giftbox.Infrastructure.Persistence;

public sealed class FriendshipRepository(GiftboxDbContext db) : IFriendshipRepository
{
    public async Task<IReadOnlyList<Guid>> FriendIdsAsync(
        Guid userId,
        CancellationToken ct) =>
        await db.Friendships
            .Where(f => f.Status == FriendshipStatus.Accepted
                && (f.UserAId == userId || f.UserBId == userId))
            .Select(f => f.UserAId == userId ? f.UserBId : f.UserAId)
            .ToListAsync(ct);

    public Task<Friendship?> FindAsync(Guid userId, Guid otherId, CancellationToken ct)
    {
        var (a, b) = Friendship.Pair(userId, otherId);
        return db.Friendships.FirstOrDefaultAsync(
            f => f.UserAId == a && f.UserBId == b,
            ct);
    }

    public async Task<IReadOnlyList<Friendship>> AcceptedAsync(
        Guid userId,
        int limit,
        Guid? afterId,
        CancellationToken ct)
    {
        var query = db.Friendships
            .AsNoTracking()
            .Include(f => f.UserA).ThenInclude(u => u!.Avatar)
            .Include(f => f.UserB).ThenInclude(u => u!.Avatar)
            .Where(f => f.Status == FriendshipStatus.Accepted)
            .Where(f => f.UserAId == userId || f.UserBId == userId);

        // Keyset pagination on the row id. Version 7 GUIDs sort by creation
        // time, so this is both a stable cursor and a sensible order: the
        // newest friendships first would churn the page under the reader,
        // while an offset would skip rows as the list grows.
        if (afterId is { } cursor)
        {
            query = query.Where(f => f.Id.CompareTo(cursor) > 0);
        }

        return await query
            .OrderBy(f => f.Id)
            .Take(limit)
            .ToListAsync(ct);
    }

    public async Task<IReadOnlyList<FriendWithMutuals>> IncomingRequestsAsync(
        Guid userId,
        CancellationToken ct)
    {
        var pending = await db.Friendships
            .AsNoTracking()
            .Include(f => f.UserA).ThenInclude(u => u!.Avatar)
            .Include(f => f.UserB).ThenInclude(u => u!.Avatar)
            .Where(f => f.Status == FriendshipStatus.Pending)
            .Where(f => f.UserAId == userId || f.UserBId == userId)
            .Where(f => f.InitiatedById != userId)
            .OrderByDescending(f => f.CreatedAt)
            .Take(100)
            .ToListAsync(ct);

        if (pending.Count == 0) return [];

        var requesterIds = pending.Select(f => f.InitiatedById).ToList();
        var mutuals = await MutualCountsAsync(userId, requesterIds, ct);

        return pending
            .Select(f => new FriendWithMutuals(
                f,
                f.Other(userId)!,
                mutuals.GetValueOrDefault(f.InitiatedById)))
            .ToList();
    }

    /// <summary>
    /// How many friends the caller shares with each of several people.
    /// </summary>
    /// <remarks>
    /// One query for the whole page. The caller's friends are fetched once and
    /// intersected against everyone else's in the database, rather than
    /// issuing a count per row — a list of thirty requests would otherwise be
    /// thirty-one round trips for a number shown in small grey text.
    /// </remarks>
    private async Task<Dictionary<Guid, int>> MutualCountsAsync(
        Guid userId,
        IReadOnlyList<Guid> others,
        CancellationToken ct)
    {
        var mine = await FriendIdsQuery(userId).ToListAsync(ct);
        if (mine.Count == 0) return [];

        var rows = await db.Friendships
            .AsNoTracking()
            .Where(f => f.Status == FriendshipStatus.Accepted)
            .Where(f => others.Contains(f.UserAId) || others.Contains(f.UserBId))
            .Select(f => new { f.UserAId, f.UserBId })
            .ToListAsync(ct);

        var mineSet = mine.ToHashSet();
        var counts = new Dictionary<Guid, int>();

        foreach (var row in rows)
        {
            // A row is a shared friend when one end is a person we are asking
            // about and the other end is someone we already know.
            Register(row.UserAId, row.UserBId);
            Register(row.UserBId, row.UserAId);
        }

        return counts;

        void Register(Guid subject, Guid friend)
        {
            if (!others.Contains(subject)) return;
            if (friend == userId || !mineSet.Contains(friend)) return;
            counts[subject] = counts.GetValueOrDefault(subject) + 1;
        }
    }

    private IQueryable<Guid> FriendIdsQuery(Guid userId) =>
        db.Friendships
            .AsNoTracking()
            .Where(f => f.Status == FriendshipStatus.Accepted)
            .Where(f => f.UserAId == userId || f.UserBId == userId)
            .Select(f => f.UserAId == userId ? f.UserBId : f.UserAId);

    public async Task<Dictionary<Guid, Friendship>> BetweenAsync(
        Guid userId,
        IReadOnlyList<Guid> otherIds,
        CancellationToken ct)
    {
        if (otherIds.Count == 0) return [];

        var rows = await db.Friendships
            .AsNoTracking()
            .Where(f => (f.UserAId == userId && otherIds.Contains(f.UserBId)) ||
                        (f.UserBId == userId && otherIds.Contains(f.UserAId)))
            .ToListAsync(ct);

        return rows.ToDictionary(f => f.OtherId(userId));
    }

    public Task<int> CountAcceptedAsync(Guid userId, CancellationToken ct) =>
        db.Friendships.CountAsync(
            f => f.Status == FriendshipStatus.Accepted &&
                 (f.UserAId == userId || f.UserBId == userId),
            ct);

    public async Task AddAsync(Friendship friendship, CancellationToken ct) =>
        await db.Friendships.AddAsync(friendship, ct);

    public void Remove(Friendship friendship) => db.Friendships.Remove(friendship);
}

public sealed class UserBlockRepository(GiftboxDbContext db) : IUserBlockRepository
{
    public Task<UserBlock?> FindAsync(
        Guid blockerId,
        Guid blockedId,
        CancellationToken ct) =>
        db.UserBlocks.FirstOrDefaultAsync(
            b => b.BlockerId == blockerId && b.BlockedId == blockedId,
            ct);

    public Task<bool> ExistsBetweenAsync(Guid first, Guid second, CancellationToken ct) =>
        db.UserBlocks.AnyAsync(
            b => (b.BlockerId == first && b.BlockedId == second) ||
                 (b.BlockerId == second && b.BlockedId == first),
            ct);

    public async Task<HashSet<Guid>> SeparatedFromAsync(
        Guid userId,
        CancellationToken ct)
    {
        var rows = await db.UserBlocks
            .AsNoTracking()
            .Where(b => b.BlockerId == userId || b.BlockedId == userId)
            .Select(b => b.BlockerId == userId ? b.BlockedId : b.BlockerId)
            .ToListAsync(ct);

        return rows.ToHashSet();
    }

    public async Task<IReadOnlyList<UserBlock>> BlockedByAsync(
        Guid userId,
        CancellationToken ct) =>
        await db.UserBlocks
            .AsNoTracking()
            .Include(b => b.Blocked).ThenInclude(u => u!.Avatar)
            .Where(b => b.BlockerId == userId)
            .OrderByDescending(b => b.CreatedAt)
            .Take(200)
            .ToListAsync(ct);

    public async Task AddAsync(UserBlock block, CancellationToken ct) =>
        await db.UserBlocks.AddAsync(block, ct);

    public void Remove(UserBlock block) => db.UserBlocks.Remove(block);
}
