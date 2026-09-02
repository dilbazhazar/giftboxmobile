using Giftbox.Application.Abstractions;
using Giftbox.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace Giftbox.Infrastructure.Persistence;

/// <summary>Referrals, in SQL.</summary>
public sealed class ReferralRepository(GiftboxDbContext db) : IReferralRepository
{
    /// <inheritdoc />
    public async Task<ReferralSettings> SettingsAsync(CancellationToken ct)
    {
        // Read every time rather than cached: the whole reason this table
        // exists is that somebody edits it with an UPDATE and expects the app
        // to notice without a deploy. One indexed single-row read per referral
        // event is not a cost worth a stale campaign.
        var settings = await db.ReferralSettings
            .AsNoTracking()
            .FirstOrDefaultAsync(s => s.Id == 1, ct);

        if (settings is not null) return settings;

        // The migration seeds the row, so this is belt and braces for a
        // database restored from before it existed. Racing another request
        // here lands on the primary key and one of them simply reads.
        await db.Database.ExecuteSqlRawAsync(
            """
            INSERT INTO referral_settings
                ("Id", "ReferrerReward", "InviteeReward", "MaxUses", "UpdatedAt")
            VALUES (1, 300, 300, 5, now())
            ON CONFLICT ("Id") DO NOTHING
            """,
            ct);

        return await db.ReferralSettings.AsNoTracking().FirstAsync(s => s.Id == 1, ct);
    }

    /// <inheritdoc />
    public Task UpdateSettingsAsync(
        int referrerReward,
        int inviteeReward,
        int maxUses,
        CancellationToken ct) =>
        db.ReferralSettings
            .Where(s => s.Id == 1)
            .ExecuteUpdateAsync(s => s
                .SetProperty(x => x.ReferrerReward, referrerReward)
                .SetProperty(x => x.InviteeReward, inviteeReward)
                .SetProperty(x => x.MaxUses, maxUses)
                .SetProperty(x => x.UpdatedAt, DateTimeOffset.UtcNow), ct);

    public Task<int> CountByReferrerAsync(Guid referrerId, CancellationToken ct) =>
        db.Referrals.CountAsync(r => r.ReferrerId == referrerId, ct);

    /// <inheritdoc />
    public async Task<IReadOnlyList<Referral>> ByReferrerAsync(
        Guid referrerId,
        CancellationToken ct) =>
        await db.Referrals
            .AsNoTracking()
            .Include(r => r.Invitee)
            .ThenInclude(u => u!.Avatar)
            .Where(r => r.ReferrerId == referrerId)
            .OrderBy(r => r.CreatedAt)
            .ToListAsync(ct);

    /// <inheritdoc />
    public async Task<bool> TryAddAsync(
        Referral referral,
        int maxUses,
        CancellationToken ct)
    {
        // The cap and the write are one statement. Two registrations racing
        // for the referrer's last slot serialise on the insert; the loser's
        // subquery sees the winner's row and writes nothing. Checked in C#,
        // both would read four and a five-use code would pay six times.
        var written = await db.Database.ExecuteSqlRawAsync(
            """
            INSERT INTO referrals
                ("Id", "ReferrerId", "InviteeId", "CodeUsed",
                 "ReferrerReward", "InviteeReward", "CreatedAt")
            SELECT {0}, {1}, {2}, {3}, {4}, {5}, {6}
            WHERE (SELECT count(*) FROM referrals
                   WHERE "ReferrerId" = {1}) < {7}
            ON CONFLICT ("InviteeId") DO NOTHING
            """,
            [
                referral.Id,
                referral.ReferrerId,
                referral.InviteeId,
                referral.CodeUsed,
                referral.ReferrerReward,
                referral.InviteeReward,
                referral.CreatedAt.ToUniversalTime(),
                maxUses
            ],
            ct);

        return written > 0;
    }
}
