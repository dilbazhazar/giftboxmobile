using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;

namespace Giftbox.Application.Premium;

/// <summary>Watching an advert, and being paid for it.</summary>
/// <remarks>
/// Two steps, because a reward has to be attached to something the server
/// handed out. <see cref="StartAsync"/> gives out a view id and costs nothing;
/// <see cref="ClaimAsync"/> is what pays, once, for a view that was started by
/// this account, recently, and not already claimed.
/// <para>
/// The day's allowance is spent at the end rather than the beginning, which is
/// the whole point: an ad that was loaded and abandoned, or that failed to
/// fill, must not take a right away from somebody who never saw one. Nothing
/// is deducted until Google says the thing was watched through.
/// </para>
/// </remarks>
public sealed class RewardedAdService(
    IRewardedAdRepository ads,
    IQuotaRepository quotas,
    IGiftCoinRepository coins,
    IUnitOfWork unitOfWork)
{
    /// <summary>How many are left today.</summary>
    public async Task<int> RemainingAsync(
        Guid userId,
        DateTimeOffset now,
        CancellationToken ct)
    {
        var used = await quotas.UsedAsync(
            userId, QuotaKind.RewardedAds, Quotas.Today(now), ct);

        return Math.Max(0, RewardedAds.DailyLimit - used);
    }

    /// <summary>Hands out one view, if the day has one left.</summary>
    public async Task<RewardedAdStartResponse> StartAsync(
        Guid userId,
        CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;
        var remaining = await RemainingAsync(userId, now, ct);

        // Refused here as well as at the claim. This one is a courtesy — it
        // saves loading an advert nobody can be paid for — and the one at the
        // claim is the rule.
        if (remaining <= 0)
        {
            throw AppException.Conflict(ErrorCodes.AdLimitReached);
        }

        var view = new RewardedAdView
        {
            UserId = userId,
            Day = Quotas.Today(now),
            StartedAt = now,
            Amount = RewardedAds.Amount
        };

        await ads.AddAsync(view, ct);
        await unitOfWork.SaveChangesAsync(ct);

        return new RewardedAdStartResponse(
            view.Id.ToString(),
            view.Amount,
            remaining);
    }

    /// <summary>Pays for a view that was watched through.</summary>
    public async Task<RewardedAdClaimResponse> ClaimAsync(
        Guid userId,
        Guid viewId,
        CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;
        var today = Quotas.Today(now);

        var balance = 0;
        var remaining = 0;

        await unitOfWork.ExecuteInTransactionAsync(async () =>
        {
            var view = await ads.TryEarnAsync(
                viewId, userId, now, RewardedAds.Window, ct);

            // Not this person's, already paid, or older than the window. All
            // three are the same answer to the app, which has nothing useful
            // to do differently about any of them.
            if (view is null)
            {
                throw AppException.NotFound(ErrorCodes.AdNotFound);
            }

            // A rewarded ad cannot be skipped before five seconds, so a reward
            // arriving sooner did not come from watching one. The stamp above
            // is rolled back with this transaction, so the view stays
            // claimable — a person whose phone did something strange can try
            // again rather than losing the view.
            if (now - view.StartedAt < RewardedAds.MinimumWatch)
            {
                throw AppException.BadRequest(ErrorCodes.AdTooFast);
            }

            // The day's count and the refusal in one statement, so five views
            // finishing at once cannot each read four and each pay.
            var used = await quotas.TrySpendAsync(
                userId, QuotaKind.RewardedAds, today, RewardedAds.DailyLimit, ct);

            if (used is null)
            {
                throw AppException.Conflict(ErrorCodes.AdLimitReached);
            }

            remaining = Math.Max(0, RewardedAds.DailyLimit - used.Value);

            // Through the ledger, keyed on the view. Two claims for the same
            // view cannot both reach here, and if one somehow did the unique
            // index would pay once anyway.
            var entry = await coins.TryClaimAsync(
                userId, GiftCoinReason.RewardedAd, view.Id, view.Amount, ct);

            balance = await coins.BalanceAsync(userId, ct);

            if (entry is not null)
            {
                balance = await coins.ApplyAsync(userId, view.Amount, ct) ?? balance;
                await coins.StampBalanceAsync(entry.Value, balance, ct);
            }

            await unitOfWork.SaveChangesAsync(ct);
        }, ct);

        return new RewardedAdClaimResponse(
            RewardedAds.Amount,
            balance,
            remaining,
            Quotas.NextReset(now));
    }
}
