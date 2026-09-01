using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;
using Microsoft.Extensions.Logging;

namespace Giftbox.Application.Premium;

/// <summary>
/// Whether the phone's word is enough on its own.
/// </summary>
/// <remarks>
/// A record rather than an options class so the Application project keeps
/// knowing nothing about where settings come from; the API binds it from
/// <c>Ads:RequireVerification</c> at startup.
/// </remarks>
public sealed record RewardedAdSettings(bool RequireVerification);

/// <summary>Watching an advert, and being paid for it.</summary>
/// <remarks>
/// Two steps, because a reward has to be attached to something the server
/// handed out. <see cref="StartAsync"/> gives out a view id and costs nothing;
/// the payment happens once, against that id, and can be triggered from
/// either of two places.
/// <para>
/// <see cref="VerifyAsync"/> is Google calling us, signed, to say the advert
/// was watched. That is the witness. <see cref="ClaimAsync"/> is the phone
/// saying the same thing — which is only believed while
/// <c>Ads:RequireVerification</c> is off, because an app's own API can be
/// asked to pay for an advert nobody watched.
/// </para>
/// <para>
/// The day's allowance is spent at the payment rather than at the start, so
/// an ad that failed to fill, or that a phone call interrupted, takes nothing
/// away from somebody who never saw one.
/// </para>
/// </remarks>
public sealed class RewardedAdService(
    IRewardedAdRepository ads,
    IQuotaRepository quotas,
    IGiftCoinRepository coins,
    IUnitOfWork unitOfWork,
    RewardedAdSettings settings,
    ILogger<RewardedAdService> logger)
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

        // Refused here as well as at the payment. This one is a courtesy — it
        // saves loading an advert nobody can be paid for — and the one at the
        // payment is the rule.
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

    /// <summary>
    /// Google, calling to say an advert was watched.
    /// </summary>
    /// <remarks>
    /// The signature has already been checked by the time this is reached;
    /// what is left is to find the view it names and pay for it. Everything
    /// about the payment is idempotent, which matters here more than anywhere
    /// else in the codebase: Google retries a callback whose response it did
    /// not like, and a retry that paid twice would be a retry that paid twice.
    /// </remarks>
    public async Task VerifyAsync(
        Guid viewId,
        string? transactionId,
        CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;

        var view = await ads.FindAsync(viewId, ct);
        if (view is null)
        {
            // A signed callback naming a view we never handed out. Worth a
            // line in the log and nothing else — the signature was Google's,
            // so this is our row having gone missing, not an attack.
            logger.LogWarning("Verified callback for unknown ad view {ViewId}.", viewId);
            return;
        }

        await ads.MarkVerifiedAsync(viewId, transactionId, now, ct);

        try
        {
            await PayAsync(view, now, ct);
        }
        catch (AppException e) when (e.Code == ErrorCodes.AdLimitReached)
        {
            // The day filled up between this advert starting and finishing.
            // Logged and swallowed, because the answer to Google has to be a
            // success: a failure here would be retried, and retrying will
            // never make the day less full.
            logger.LogInformation(
                "Verified ad view {ViewId} arrived after the day was full.",
                viewId);
        }
    }

    /// <summary>The phone, saying an advert was watched.</summary>
    public async Task<RewardedAdClaimResponse> ClaimAsync(
        Guid userId,
        Guid viewId,
        CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;

        var view = await ads.FindAsync(viewId, ct);
        if (view is null || view.UserId != userId)
        {
            throw AppException.NotFound(ErrorCodes.AdNotFound);
        }

        // Already paid — by Google's callback a moment ago, or by an earlier
        // claim whose answer never made it back. Reporting the state rather
        // than an error is what makes a retry after a dropped connection
        // harmless instead of confusing.
        if (view.EarnedAt is not null)
        {
            return await StateAsync(userId, view, now, ct);
        }

        // Older than the window, or somebody trying yesterday's id today.
        if (now - view.StartedAt > RewardedAds.Window)
        {
            throw AppException.NotFound(ErrorCodes.AdNotFound);
        }

        // A rewarded ad cannot be skipped before five seconds, so a reward
        // arriving sooner did not come from watching one.
        if (now - view.StartedAt < RewardedAds.MinimumWatch)
        {
            throw AppException.BadRequest(ErrorCodes.AdTooFast);
        }

        // The callback has not arrived yet. Not an error and not a refusal to
        // pay: the app asks again in a moment, and Google's call is what
        // settles it. Everything about this branch assumes the callback is
        // late, because the alternative — believing the phone — is the thing
        // the whole verification exists to stop.
        if (settings.RequireVerification)
        {
            throw AppException.Conflict(ErrorCodes.AdNotVerified);
        }

        await PayAsync(view, now, ct);
        return await StateAsync(userId, await ads.FindAsync(viewId, ct) ?? view, now, ct);
    }

    /// <summary>
    /// Pays for a view, once, whoever asked.
    /// </summary>
    /// <remarks>
    /// Three guards, in order, and each one is the only thing standing between
    /// a race and a wrong balance. The stamp on the view makes a second
    /// payment for the same advert impossible. The day's counter is spent by a
    /// statement that refuses past five. And the ledger entry is unique on the
    /// view, so even a payment that somehow got past both would still move the
    /// balance once.
    /// </remarks>
    private async Task PayAsync(
        RewardedAdView view,
        DateTimeOffset now,
        CancellationToken ct)
    {
        await unitOfWork.ExecuteInTransactionAsync(async () =>
        {
            var earned = await ads.TryEarnAsync(
                view.Id, view.UserId, now, RewardedAds.Window, ct);

            // Somebody else got there first — the callback and the claim
            // arriving together is the ordinary case, not the edge one.
            if (earned is null) return;

            var used = await quotas.TrySpendAsync(
                view.UserId, QuotaKind.RewardedAds, view.Day,
                RewardedAds.DailyLimit, ct);

            if (used is null)
            {
                // The day filled up between the advert starting and finishing.
                // Rolling back leaves the view unpaid and unstamped, which is
                // honest: nothing was watched for nothing, and tomorrow it is
                // simply out of its window.
                throw AppException.Conflict(ErrorCodes.AdLimitReached);
            }

            var entry = await coins.TryClaimAsync(
                view.UserId, GiftCoinReason.RewardedAd, view.Id, view.Amount, ct);

            if (entry is not null)
            {
                var balance = await coins.ApplyAsync(view.UserId, view.Amount, ct);
                if (balance is not null)
                {
                    await coins.StampBalanceAsync(entry.Value, balance.Value, ct);
                }
            }

            await unitOfWork.SaveChangesAsync(ct);
        }, ct);
    }

    private async Task<RewardedAdClaimResponse> StateAsync(
        Guid userId,
        RewardedAdView view,
        DateTimeOffset now,
        CancellationToken ct) =>
        new(
            view.Amount,
            await coins.BalanceAsync(userId, ct),
            await RemainingAsync(userId, now, ct),
            Quotas.NextReset(now),
            view.VerifiedAt is not null);
}
