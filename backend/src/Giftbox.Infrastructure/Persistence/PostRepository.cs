using Giftbox.Application.Abstractions;
using Giftbox.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace Giftbox.Infrastructure.Persistence;

/// <summary>
/// Post reads and writes.
/// </summary>
/// <remarks>
/// Likes are counted in SQL and never loaded. A profile grid is a page of
/// Posts, and a page of Posts is potentially thousands of like rows that exist
/// only to produce one integer each.
/// </remarks>
public sealed class PostRepository(GiftboxDbContext db) : IPostRepository
{
    public async Task<PostRow?> FindAsync(Guid id, Guid viewerId, CancellationToken ct)
    {
        var row = await db.Posts
            .AsNoTracking()
            .Include(p => p.Author).ThenInclude(a => a!.Avatar)
            .Include(p => p.Media.OrderBy(m => m.Position)).ThenInclude(m => m.Media)
            .Where(p => p.Id == id)
            .Select(p => new
            {
                Post = p,
                LikeCount = p.Likes.Count(),
                LikedByMe = p.Likes.Any(l => l.UserId == viewerId)
            })
            .FirstOrDefaultAsync(ct);

        return row is null
            ? null
            : new PostRow(row.Post, row.LikeCount, row.LikedByMe);
    }

    public async Task<IReadOnlyList<PostRow>> ByAuthorAsync(
        Guid authorId,
        Guid viewerId,
        Guid? before,
        int limit,
        IReadOnlyCollection<Guid> excludedIds,
        CancellationToken ct)
    {
        var query = db.Posts
            .AsNoTracking()
            .Include(p => p.Author).ThenInclude(a => a!.Avatar)
            .Include(p => p.Media.OrderBy(m => m.Position)).ThenInclude(m => m.Media)
            .Where(p => p.AuthorId == authorId && p.Status == PostStatus.Active);

        if (excludedIds.Count > 0)
        {
            query = query.Where(p => !excludedIds.Contains(p.Id));
        }

        if (before is { } cursor)
        {
            // Version 7 ids sort by time, so the last id of the previous page
            // is the whole cursor and nothing else is needed to resume.
            query = query.Where(p => p.Id.CompareTo(cursor) < 0);
        }

        var rows = await query
            .OrderByDescending(p => p.Id)
            .Take(limit)
            .Select(p => new
            {
                Post = p,
                LikeCount = p.Likes.Count(),
                LikedByMe = p.Likes.Any(l => l.UserId == viewerId)
            })
            .ToListAsync(ct);

        return rows
            .Select(r => new PostRow(r.Post, r.LikeCount, r.LikedByMe))
            .ToList();
    }

    public async Task AddAsync(Post post, CancellationToken ct) =>
        await db.Posts.AddAsync(post, ct);

    public Task SetStatusAsync(Guid id, PostStatus status, CancellationToken ct) =>
        // A single statement rather than load-mutate-save: the reads above are
        // untracked, and a takedown must not depend on having the entity in
        // hand.
        db.Posts
            .Where(p => p.Id == id)
            .ExecuteUpdateAsync(s => s.SetProperty(p => p.Status, status), ct);

    public Task<int> RemoveByAuthorAsync(Guid authorId, CancellationToken ct) =>
        db.Posts
            .Where(p => p.AuthorId == authorId && p.Status == PostStatus.Active)
            .ExecuteUpdateAsync(
                s => s.SetProperty(p => p.Status, PostStatus.Removed),
                ct);

    public Task<int> CountByAuthorAsync(Guid authorId, CancellationToken ct) =>
        db.Posts.CountAsync(
            p => p.AuthorId == authorId && p.Status == PostStatus.Active,
            ct);

    public async Task<IReadOnlyDictionary<Guid, int>> CountByAuthorsAsync(
        IReadOnlyCollection<Guid> authorIds,
        CancellationToken ct)
    {
        if (authorIds.Count == 0) return new Dictionary<Guid, int>();

        var rows = await db.Posts
            .AsNoTracking()
            .Where(p => authorIds.Contains(p.AuthorId) && p.Status == PostStatus.Active)
            .GroupBy(p => p.AuthorId)
            .Select(g => new { AuthorId = g.Key, Count = g.Count() })
            .ToListAsync(ct);

        return rows.ToDictionary(r => r.AuthorId, r => r.Count);
    }

    public Task<int> CountSinceAsync(
        Guid authorId,
        DateTimeOffset since,
        CancellationToken ct) =>
        // Deleted Posts still count. Otherwise the daily limit is lifted by
        // publishing and deleting in a loop, which is exactly the shape of the
        // abuse it exists to stop.
        db.Posts.CountAsync(
            p => p.AuthorId == authorId && p.CreatedAt >= since,
            ct);

    public async Task<int> SetLikeAsync(
        Guid postId,
        Guid userId,
        bool liked,
        CancellationToken ct)
    {
        var existing = await db.PostLikes
            .FirstOrDefaultAsync(l => l.PostId == postId && l.UserId == userId, ct);

        if (liked && existing is null)
        {
            await db.PostLikes.AddAsync(
                new PostLike { PostId = postId, UserId = userId },
                ct);
        }
        else if (!liked && existing is not null)
        {
            db.PostLikes.Remove(existing);
        }

        await db.SaveChangesAsync(ct);

        return await db.PostLikes.CountAsync(l => l.PostId == postId, ct);
    }
}
