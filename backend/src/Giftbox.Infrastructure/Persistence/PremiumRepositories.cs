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
        // One statement, so there is no window between deciding and writing.
        // This used to read "has anyone looked recently" and then insert, and
        // two requests arriving together both read no — which is not
        // theoretical: it happened in production twice, inside half a
        // millisecond, and the only symptom was a visit count reading high.
        // The unique index on the slot is what turns the second insert into a
        // no-op rather than a second visit.
        var sql =
            "INSERT INTO profile_views (\"Id\", \"ProfileId\", \"ViewerId\", " +
            "\"ViewedAt\", \"Window\") VALUES ({0}, {1}, {2}, {3}, {4}) " +
            "ON CONFLICT (\"ProfileId\", \"ViewerId\", \"Window\") DO NOTHING";

        var written = await db.Database.ExecuteSqlRawAsync(
            sql,
            [
                Guid.CreateVersion7(),
                profileId,
                viewerId,
                now.ToUniversalTime(),
                ProfileView.SlotOf(now)
            ],
            ct);

        return written > 0;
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
