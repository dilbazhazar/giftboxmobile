using Giftbox.Application.Abstractions;
using Giftbox.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace Giftbox.Infrastructure.Persistence;

/// <summary>
/// Rewarded ads, in SQL.
/// </summary>
/// <remarks>
/// Both writes here are single statements whose conditions live in the WHERE
/// clause. Checked in C# they would be decisions made from a number another
/// connection is free to change before the write lands, and the thing being
/// decided is whether to pay somebody.
/// </remarks>
public sealed class RewardedAdRepository(GiftboxDbContext db) : IRewardedAdRepository
{
    public async Task AddAsync(RewardedAdView view, CancellationToken ct)
    {
        await db.RewardedAdViews.AddAsync(view, ct);
    }

    public Task<RewardedAdView?> FindAsync(Guid viewId, CancellationToken ct) =>
        db.RewardedAdViews
            .AsNoTracking()
            .FirstOrDefaultAsync(v => v.Id == viewId, ct);

    /// <inheritdoc />
    public Task MarkVerifiedAsync(
        Guid viewId,
        string? transactionId,
        DateTimeOffset now,
        CancellationToken ct) =>
        // Only the first callback writes. Google retries a callback it thinks
        // failed, and a retry must not move a timestamp that is used to
        // decide how long a reward took to arrive.
        db.Database.ExecuteSqlInterpolatedAsync(
            $"""
            UPDATE rewarded_ad_views
            SET "VerifiedAt" = {now.ToUniversalTime()},
                "TransactionId" = {transactionId}
            WHERE "Id" = {viewId} AND "VerifiedAt" IS NULL
            """,
            ct);

    /// <inheritdoc />
    public async Task<RewardedAdView?> TryEarnAsync(
        Guid viewId,
        Guid userId,
        DateTimeOffset now,
        TimeSpan window,
        CancellationToken ct)
    {
        // Everything that makes this claim legitimate is in the WHERE clause,
        // and the row is only stamped if all of it holds: it is this person's
        // view, it has not already been paid, and it was handed out recently
        // enough to be the one just watched. A second request finds EarnedAt
        // already set and matches nothing, which is what makes replaying a
        // completion — a retry, a second tap, the same request sent twice —
        // free of charge rather than paid twice.
        var rows = await db.RewardedAdViews
            .FromSql(
                $"""
                UPDATE rewarded_ad_views
                SET "EarnedAt" = {now.ToUniversalTime()}
                WHERE "Id" = {viewId}
                  AND "UserId" = {userId}
                  AND "EarnedAt" IS NULL
                  AND "StartedAt" > {now.ToUniversalTime() - window}
                RETURNING *
                """)
            .AsNoTracking()
            .ToListAsync(ct);

        return rows.FirstOrDefault();
    }
}
