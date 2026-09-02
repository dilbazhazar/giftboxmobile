using Giftbox.Application.Abstractions;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace Giftbox.Infrastructure.Persistence;

/// <summary>The panel's queries, in SQL.</summary>
public sealed class AdminRepository(GiftboxDbContext db) : IAdminRepository
{
    public Task<AdminUser?> FindByUsernameAsync(
        string username,
        CancellationToken ct) =>
        db.AdminUsers.FirstOrDefaultAsync(
            a => a.Username == username.ToLowerInvariant(), ct);

    public async Task<AdminStatsResponse> StatsAsync(CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;
        var today = now.AddHours(-24);

        return new AdminStatsResponse(
            await db.Users.CountAsync(u => u.DeletedAt == null, ct),
            await db.RefreshTokens.Where(t => t.CreatedAt > today)
                .Select(t => t.UserId).Distinct().CountAsync(ct),
            await db.Users.CountAsync(
                u => u.Status == UserStatus.Banned && u.DeletedAt == null, ct),
            await db.Giftboxes.CountAsync(
                g => g.Status == GiftboxStatus.Active && g.ExpiresAt > now, ct),
            await db.Reports.CountAsync(r => r.Status == ReportStatus.Open, ct),
            await db.Users.CountAsync(
                u => u.IsPremium && u.DeletedAt == null, ct));
    }

    public async Task<(IReadOnlyList<User> Rows, int Total)> UsersAsync(
        string? query,
        int page,
        int pageSize,
        CancellationToken ct)
    {
        var rows = db.Users.AsNoTracking().Include(u => u.Avatar).AsQueryable();

        if (!string.IsNullOrWhiteSpace(query))
        {
            var needle = $"%{query.Trim()}%";
            rows = rows.Where(u =>
                EF.Functions.ILike(u.Username, needle) ||
                EF.Functions.ILike(u.DisplayName, needle) ||
                EF.Functions.ILike(u.Email, needle));
        }

        var total = await rows.CountAsync(ct);
        var list = await rows
            .OrderByDescending(u => u.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync(ct);

        return (list, total);
    }

    public async Task<(List<AdminGiftboxRow> Rows, int Total)> GiftboxesAsync(
        string? query,
        int page,
        int pageSize,
        CancellationToken ct)
    {
        var rows = db.Giftboxes
            .AsNoTracking()
            .Include(g => g.Creator)
            .Include(g => g.Media)
            .ThenInclude(m => m.Media)
            .Include(g => g.Views)
            .AsQueryable();

        if (!string.IsNullOrWhiteSpace(query))
        {
            var needle = $"%{query.Trim()}%";
            rows = rows.Where(g =>
                EF.Functions.ILike(g.City ?? "", needle) ||
                EF.Functions.ILike(g.Caption ?? "", needle) ||
                (g.Creator != null &&
                 EF.Functions.ILike(g.Creator.Username, needle)));
        }

        var total = await rows.CountAsync(ct);
        var list = await rows
            .OrderByDescending(g => g.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(g => new AdminGiftboxRow(
                g.Id.ToString(),
                g.Caption ?? "",
                g.City,
                g.Status.ToString(),
                g.Creator != null ? g.Creator.Username : "",
                g.CreatorId.ToString(),
                g.Views.Count,
                g.CreatedAt,
                g.ExpiresAt,
                g.Media
                    .OrderBy(m => m.Position)
                    .Select(m => m.Media != null && m.Media.StorageKey != null
                        ? "/media/" + m.Media.StorageKey
                        : null)
                    .FirstOrDefault()))
            .ToListAsync(ct);

        return (list, total);
    }

    public Task ExpireGiftboxAsync(Guid giftboxId, CancellationToken ct) =>
        db.Database.ExecuteSqlInterpolatedAsync(
            $"""
            UPDATE giftboxes SET "Status" = 'Removed', "ExpiresAt" = now()
            WHERE "Id" = {giftboxId}
            """,
            ct);

    public async Task<(List<AdminReportRow> Rows, int Total)> ReportsAsync(
        bool openOnly,
        int page,
        int pageSize,
        CancellationToken ct)
    {
        var rows = db.Reports.AsNoTracking().Include(r => r.Reporter).AsQueryable();
        if (openOnly) rows = rows.Where(r => r.Status == ReportStatus.Open);

        var total = await rows.CountAsync(ct);

        var list = await rows
            .OrderByDescending(r => r.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(r => new
            {
                Report = r,
                Owner = db.Users
                    .Where(u => u.Id == r.TargetOwnerId)
                    .Select(u => new { u.Id, u.Username })
                    .FirstOrDefault(),
            })
            .ToListAsync(ct);

        return (list.Select(x => new AdminReportRow(
                x.Report.Id.ToString(),
                x.Report.TargetType.ToString(),
                x.Report.TargetId.ToString(),
                x.Report.Reason.ToString(),
                x.Report.Note,
                x.Report.Status.ToString(),
                x.Report.Reporter != null ? x.Report.Reporter.Username : "",
                x.Owner != null ? x.Owner.Username : null,
                x.Owner != null ? x.Owner.Id.ToString() : null,
                x.Report.CreatedAt))
            .ToList(), total);
    }

    public Task ResolveReportAsync(
        Guid reportId,
        bool actionTaken,
        CancellationToken ct) =>
        db.Database.ExecuteSqlInterpolatedAsync(
            $"""
            UPDATE reports
            SET "Status" = {(actionTaken
                ? ReportStatus.ActionTaken.ToString()
                : ReportStatus.Dismissed.ToString())},
                "ResolvedAt" = now()
            WHERE "Id" = {reportId}
            """,
            ct);

    public async Task RecordAsync(
        Guid adminId,
        string action,
        Guid? targetId,
        string? detail,
        CancellationToken ct)
    {
        await db.AdminActions.AddAsync(
            new AdminAction
            {
                AdminId = adminId,
                Action = action,
                TargetId = targetId,
                Detail = detail,
            },
            ct);
    }
}
