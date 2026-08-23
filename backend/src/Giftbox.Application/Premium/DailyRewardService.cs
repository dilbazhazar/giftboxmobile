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
                DailyRewards.PremiumDaily,
                Claimed: row is not null,
                // Only today's tile can be taken, and only once.
                Claimable: day == streak && !claimedToday));
        }

        return new DailyRewardsResponse(
            me.GiftCoins,
            streak,
            claimedToday,
            me.IsPremium,
            days,
            Quotas.NextReset(now));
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
        var premium = me.IsPremium ? DailyRewards.PremiumDaily : 0;

        var written = await rewards.ClaimAsync(
            new DailyReward
            {
                UserId = userId,
                Day = today,
                Streak = streak,
                FreeAmount = free,
                PremiumAmount = premium
            },
            ct);

        // Somebody else got there first — two devices, or two taps. The unique
        // index turned the second into nothing, which is the right answer.
        if (!written)
        {
            throw AppException.Conflict(ErrorCodes.RewardAlreadyClaimed);
        }

        me.GiftCoins += free + premium;
        await unitOfWork.SaveChangesAsync(ct);

        return new DailyRewardClaimResponse(
            streak,
            free,
            premium,
            me.GiftCoins);
    }
}
