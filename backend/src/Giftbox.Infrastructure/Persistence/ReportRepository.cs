using Giftbox.Application.Abstractions;
using Giftbox.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace Giftbox.Infrastructure.Persistence;

public sealed class ReportRepository(GiftboxDbContext db) : IReportRepository
{
    public Task<Report?> FindAsync(
        Guid reporterId,
        ReportTargetType targetType,
        Guid targetId,
        CancellationToken ct) =>
        db.Reports.FirstOrDefaultAsync(
            r => r.ReporterId == reporterId &&
                 r.TargetType == targetType &&
                 r.TargetId == targetId,
            ct);

    public Task<int> CountAsync(
        ReportTargetType targetType,
        Guid targetId,
        CancellationToken ct) =>
        // One row per reporter is guaranteed by the unique index, so counting
        // rows is counting people.
        db.Reports.CountAsync(
            r => r.TargetType == targetType && r.TargetId == targetId,
            ct);

    public async Task<IReadOnlyList<Guid>> TargetIdsAsync(
        Guid reporterId,
        ReportTargetType targetType,
        CancellationToken ct) =>
        await db.Reports
            .AsNoTracking()
            .Where(r => r.ReporterId == reporterId && r.TargetType == targetType)
            .Select(r => r.TargetId)
            .ToListAsync(ct);

    public async Task AddAsync(Report report, CancellationToken ct) =>
        await db.Reports.AddAsync(report, ct);
}
