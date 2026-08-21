using Giftbox.Application.Abstractions;
using Giftbox.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace Giftbox.Infrastructure.Persistence;

public sealed class ProfileViewRepository(GiftboxDbContext db) : IProfileViewRepository
{
    /// <inheritdoc />
    public async Task<bool> RecordAsync(
        Guid profileId,
        Guid viewerId,
        DateTimeOffset now,
        CancellationToken ct)
    {
        var since = now - ProfileView.Debounce;

        var recent = await db.ProfileViews
            .AnyAsync(
                v => v.ProfileId == profileId
                    && v.ViewerId == viewerId
                    && v.ViewedAt >= since,
                ct);

        if (recent) return false;

        db.ProfileViews.Add(new ProfileView
        {
            ProfileId = profileId,
            ViewerId = viewerId,
            ViewedAt = now
        });
        await db.SaveChangesAsync(ct);
        return true;
    }

    public Task<int> TotalVisitsAsync(Guid profileId, CancellationToken ct) =>
        db.ProfileViews.CountAsync(v => v.ProfileId == profileId, ct);

    public Task<int> UniqueVisitorsAsync(Guid profileId, CancellationToken ct) =>
        db.ProfileViews
            .Where(v => v.ProfileId == profileId)
            .Select(v => v.ViewerId)
            .Distinct()
            .CountAsync(ct);

    /// <inheritdoc />
    public async Task<IReadOnlyList<ProfileVisitor>> VisitorsAsync(
        Guid profileId,
        int limit,
        CancellationToken ct)
    {
        // Grouped in the database rather than paged and folded in memory: a
        // visitor who looked forty times would otherwise fill the whole page
        // by themselves and the second visitor would never be reached.
        var rows = await db.ProfileViews
            .Where(v => v.ProfileId == profileId)
            .GroupBy(v => v.ViewerId)
            .Select(g => new
            {
                ViewerId = g.Key,
                Visits = g.Count(),
                LastViewedAt = g.Max(v => v.ViewedAt)
            })
            .OrderByDescending(g => g.LastViewedAt)
            .Take(limit)
            .ToListAsync(ct);

        var ids = rows.Select(r => r.ViewerId).ToList();
        var people = await db.Users
            .Include(u => u.Avatar)
            .Where(u => ids.Contains(u.Id))
            .ToDictionaryAsync(u => u.Id, ct);

        return rows
            .Select(r => new ProfileVisitor(
                people.GetValueOrDefault(r.ViewerId),
                r.Visits,
                r.LastViewedAt))
            .Where(v => v.Viewer is not null)
            .ToList();
    }
}

public sealed class QuotaRepository(GiftboxDbContext db) : IQuotaRepository
{
    public async Task<int> UsedAsync(
        Guid userId,
        QuotaKind kind,
        DateOnly day,
        CancellationToken ct)
    {
        var row = await db.QuotaUsages
            .AsNoTracking()
            .FirstOrDefaultAsync(
                q => q.UserId == userId && q.Day == day && q.Kind == kind,
                ct);

        return row?.Count ?? 0;
    }

    /// <inheritdoc />
    public async Task SpendAsync(
        Guid userId,
        QuotaKind kind,
        DateOnly day,
        CancellationToken ct)
    {
        // Written as an upsert in SQL rather than read-modify-write, so two
        // requests arriving together cannot both read three and both write
        // four. Postgres settles it; the application does not have to.
        await db.Database.ExecuteSqlInterpolatedAsync(
            $"""
            INSERT INTO quota_usage ("UserId", "Day", "Kind", "Count")
            VALUES ({userId}, {day}, {kind.ToString()}, 1)
            ON CONFLICT ("UserId", "Day", "Kind")
            DO UPDATE SET "Count" = quota_usage."Count" + 1
            """,
            ct);
    }
}
