using Giftbox.Application.Abstractions;
using Giftbox.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace Giftbox.Infrastructure.Persistence;

/// <summary>
/// The ledger, in SQL.
/// </summary>
/// <remarks>
/// Raw statements rather than tracked entities, because both of the things
/// that can go wrong here are things the database settles and the application
/// cannot. A duplicate charge is settled by a unique index; an overdraft is
/// settled by putting the test inside the same UPDATE that does the
/// subtraction. Read-then-write in application code loses both races, and
/// loses them in a way that only shows up under the load nobody tests at.
/// </remarks>
public sealed class GiftCoinRepository(GiftboxDbContext db) : IGiftCoinRepository
{
    public async Task<Guid?> TryClaimAsync(
        Guid userId,
        GiftCoinReason reason,
        Guid subjectId,
        int delta,
        CancellationToken ct)
    {
        var id = Guid.CreateVersion7();

        // BalanceAfter is written a moment later, once the money has actually
        // moved. Putting a guess here and correcting it would mean a crash in
        // between leaves a row claiming a balance that never existed.
        var inserted = await db.Database.ExecuteSqlRawAsync(
            """
            INSERT INTO giftcoin_entries
                ("Id", "UserId", "Reason", "Delta", "BalanceAfter",
                 "SubjectId", "CreatedAt")
            VALUES ({0}, {1}, {2}, {3}, 0, {4}, {5})
            ON CONFLICT ("UserId", "Reason", "SubjectId") DO NOTHING
            """,
            [id, userId, reason.ToString(), delta, subjectId, DateTimeOffset.UtcNow],
            ct);

        return inserted == 1 ? id : null;
    }

    public async Task<int?> ApplyAsync(Guid userId, int delta, CancellationToken ct)
    {
        // The guard lives in the WHERE clause on purpose. Checked in C# it
        // would be a decision made from a number another connection is free to
        // change before the write lands; here the test and the subtraction are
        // the same statement, and the row is locked between them.
        var changed = await db.Database.ExecuteSqlRawAsync(
            """
            UPDATE users
            SET "GiftCoins" = "GiftCoins" + {0}
            WHERE "Id" = {1} AND "GiftCoins" + {0} >= 0
            """,
            [delta, userId],
            ct);

        // Nothing changed means there was not enough. Reporting it as null
        // rather than throwing keeps the decision with the caller, which is
        // the only place that knows whether an empty balance is an error or
        // simply the end of the feed.
        if (changed == 0) return null;

        // Read back inside the same transaction, where the row this statement
        // just locked cannot move until the commit.
        return await BalanceAsync(userId, ct);
    }

    public Task StampBalanceAsync(Guid entryId, int balance, CancellationToken ct) =>
        db.Database.ExecuteSqlRawAsync(
            """UPDATE giftcoin_entries SET "BalanceAfter" = {0} WHERE "Id" = {1}""",
            [balance, entryId],
            ct);

    public async Task<int> BalanceAsync(Guid userId, CancellationToken ct) =>
        await db.Users
            .AsNoTracking()
            .Where(u => u.Id == userId)
            .Select(u => u.GiftCoins)
            .FirstOrDefaultAsync(ct);
}
