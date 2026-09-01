using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;

namespace Giftbox.Application.Premium;

/// <summary>Coming back every day, and what that is worth.</summary>
/// <remarks>
/// Everything here is decided from rows the server wrote. The app is told what
/// the run stands at and what is claimable; it is never asked, because a client
/// that can name its own streak can name the seventh day every morning.
/// </remarks>
public sealed class DailyRewardService(
    IDailyRewardRepository rewards,
    IUserRepository users,
    IGiftCoinRepository coins,
    RewardedAdService ads,
    IUnitOfWork unitOfWork)
{
    /// <summary>Where the run stands, and what today is worth.</summary>
    public async Task<DailyRewardsResponse> StatusAsync(
        Guid userId,
        CancellationToken ct)
    {
        var me = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        var now = DateTimeOffset.UtcNow;
        var today = Quotas.Today(now);
        var last = await rewards.LatestAsync(userId, ct);

        var claimedToday = last?.Day == today;
        var streak = claimedToday
            ? last!.Streak
            : DailyRewards.NextStreak(last?.Day, last?.Streak ?? 0, today);

        // The run is drawn as seven tiles. A day is "taken" only if it belongs
        // to the run standing now — yesterday's finished run must not leave
        // ticks on today's board.
        var runStart = today.AddDays(-(streak - 1));
        var history = await rewards.SinceAsync(userId, runStart, ct);

        var days = new List<DailyRewardDayResponse>();
        for (var day = 1; day <= DailyRewards.CycleLength; day++)
        {
            var row = history.FirstOrDefault(r => r.Streak == day
                && r.Day >= runStart
                && r.Day <= today);

            days.Add(new DailyRewardDayResponse(
                day,
                DailyRewards.FreeFor(day),
                DailyRewards.PremiumFor(day),
                Claimed: row is not null,
                // Only today's tile can be taken, and only once.
                Claimable: day == streak && !claimedToday));
        }

        // The ad allowance rides along with the run rather than having a
        // status call of its own: they are drawn on the same screen, they
        // reset on the same clock, and two calls would let the screen show a
        // balance from one moment beside a right from another.
        var adsRemaining = await ads.RemainingAsync(userId, now, ct);

        return new DailyRewardsResponse(
            me.GiftCoins,
            streak,
            claimedToday,
            me.IsPremium,
            days,
            Quotas.NextReset(now),
            adsRemaining,
            RewardedAds.Amount);
    }

    /// <summary>Takes today's, if today's is there to take.</summary>
    public async Task<DailyRewardClaimResponse> ClaimAsync(
        Guid userId,
        CancellationToken ct)
    {
        var me = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        var today = Quotas.Today(DateTimeOffset.UtcNow);
        var last = await rewards.LatestAsync(userId, ct);

        if (last?.Day == today)
        {
            throw AppException.Conflict(ErrorCodes.RewardAlreadyClaimed);
        }

        var streak = DailyRewards.NextStreak(last?.Day, last?.Streak ?? 0, today);
        var free = DailyRewards.FreeFor(streak);

        // The premium slot pays only to somebody who is actually subscribed,
        // read here rather than taken from the request. The app draws it
        // greyed out for everybody else, and the app is not the thing that
        // decides.
        var premium = me.IsPremium ? DailyRewards.PremiumFor(streak) : 0;

        var reward = new DailyReward
        {
            UserId = userId,
            Day = today,
            Streak = streak,
            FreeAmount = free,
            PremiumAmount = premium
        };

        var total = free + premium;
        var balance = me.GiftCoins;

        await unitOfWork.ExecuteInTransactionAsync(async () =>
        {
            var written = await rewards.ClaimAsync(reward, ct);

            // Somebody else got there first — two devices, or two taps. The
            // unique index turned the second into nothing, which is the right
            // answer.
            if (!written)
            {
                throw AppException.Conflict(ErrorCodes.RewardAlreadyClaimed);
            }

            // Through the ledger rather than `me.GiftCoins += total`. That
            // read-add-write was safe while the balance was a number only this
            // method ever touched; the day Discover started subtracting from
            // it, a claim and a swipe arriving together would each write back
            // a total computed before the other, and one of them would vanish.
            var entry = await coins.TryClaimAsync(
                userId, GiftCoinReason.DailyReward, reward.Id, total, ct);

            if (entry is not null)
            {
                balance = await coins.ApplyAsync(userId, total, ct) ?? balance;
                await coins.StampBalanceAsync(entry.Value, balance, ct);
            }

            await unitOfWork.SaveChangesAsync(ct);
        }, ct);

        return new DailyRewardClaimResponse(
            streak,
            free,
            premium,
            balance);
    }
}
