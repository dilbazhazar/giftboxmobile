using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Giftbox.Application.MediaAssets;
using Giftbox.Application.Notifications;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;
using Microsoft.Extensions.Logging;

namespace Giftbox.Application.Referrals;

/// <summary>Bringing a friend, and both being paid for it.</summary>
/// <remarks>
/// The code being shared is the friend code that already exists on every
/// profile. A second, referral-only code would be a second unique namespace,
/// a second screen explaining it, and a second thing to type correctly — for
/// no gain a person would notice. One code is the person; what changes is
/// where it is entered.
/// <para>
/// Everything here is decided from the settings row and written to the
/// ledger. The amounts are read at the moment of payment and stamped onto the
/// referral, so changing the campaign changes the future without rewriting
/// the past.
/// </para>
/// </remarks>
public sealed class ReferralService(
    IReferralRepository referrals,
    IUserRepository users,
    IGiftCoinRepository coins,
    NotificationService notifications,
    IUnitOfWork unitOfWork,
    ILogger<ReferralService> logger)
{
    /// <summary>The campaign as it stands. Public: registration shows it.</summary>
    public async Task<ReferralConfigResponse> ConfigAsync(CancellationToken ct)
    {
        var settings = await referrals.SettingsAsync(ct);
        return new ReferralConfigResponse(
            settings.ReferrerReward,
            settings.InviteeReward,
            settings.MaxUses);
    }

    /// <summary>The caller's own page: code, progress, and who came.</summary>
    public async Task<ReferralMineResponse> MineAsync(
        Guid userId,
        CancellationToken ct)
    {
        var me = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        var settings = await referrals.SettingsAsync(ct);
        var mine = await referrals.ByReferrerAsync(userId, ct);

        return new ReferralMineResponse(
            me.FriendCode,
            mine.Count,
            settings.MaxUses,
            settings.ReferrerReward,
            settings.InviteeReward,
            mine.Select(r => new ReferralInviteeResponse(
                    r.InviteeId.ToString(),
                    r.Invitee?.DisplayName ?? r.Invitee?.Username ?? "",
                    r.Invitee is null ? null : MediaMapper.ToResponse(r.Invitee),
                    r.CreatedAt))
                .ToList());
    }

    /// <summary>
    /// Checks a code the way registration will, without spending anything.
    /// </summary>
    /// <remarks>
    /// Called before the account is created, so a typo fails the form field
    /// rather than half-creating a user. The race between this check and the
    /// payment is closed at the payment, not here — this is the courtesy, the
    /// guarded insert is the rule.
    /// </remarks>
    public async Task<User> ValidateCodeAsync(string code, CancellationToken ct)
    {
        var referrer = await users.FindByFriendCodeAsync(
            code.Trim().ToUpperInvariant(), ct);

        if (referrer is null || referrer.DeletedAt is not null)
        {
            throw AppException.BadRequest(ErrorCodes.ReferralInvalid);
        }

        var settings = await referrals.SettingsAsync(ct);
        var used = await referrals.CountByReferrerAsync(referrer.Id, ct);

        if (used >= settings.MaxUses)
        {
            throw AppException.BadRequest(ErrorCodes.ReferralExhausted);
        }

        return referrer;
    }

    /// <summary>
    /// Pays both sides of a referral, after the newcomer exists.
    /// </summary>
    /// <remarks>
    /// Failure here must never take the registration down with it: the person
    /// signed up, the account is real, and "we could not pay the bonus" is
    /// our incident, not their error. Everything is caught, logged, and let
    /// go — with one exception already handled upstream: an *invalid* code is
    /// refused before the account is created, where refusing still helps.
    /// </remarks>
    public async Task ApplyAsync(
        Guid inviteeId,
        string code,
        CancellationToken ct)
    {
        try
        {
            var referrer = await users.FindByFriendCodeAsync(
                code.Trim().ToUpperInvariant(), ct);
            if (referrer is null) return;

            var settings = await referrals.SettingsAsync(ct);

            var referral = new Referral
            {
                ReferrerId = referrer.Id,
                InviteeId = inviteeId,
                CodeUsed = code.Trim().ToUpperInvariant(),
                ReferrerReward = settings.ReferrerReward,
                InviteeReward = settings.InviteeReward
            };

            await unitOfWork.ExecuteInTransactionAsync(async () =>
            {
                // The insert carries the cap in its own WHERE clause, so two
                // sign-ups racing for the last slot cannot both take it. The
                // check in ValidateCodeAsync was the courtesy; this is the
                // rule.
                var written = await referrals.TryAddAsync(
                    referral, settings.MaxUses, ct);
                if (!written) return;

                // Both payments through the ledger, keyed on the referral, so
                // a replay of any part of this pays nobody twice.
                foreach (var (person, amount) in new[]
                {
                    (referrer.Id, settings.ReferrerReward),
                    (inviteeId, settings.InviteeReward)
                })
                {
                    var entry = await coins.TryClaimAsync(
                        person, GiftCoinReason.Referral, referral.Id, amount, ct);

                    if (entry is not null)
                    {
                        var balance = await coins.ApplyAsync(person, amount, ct);
                        if (balance is not null)
                        {
                            await coins.StampBalanceAsync(
                                entry.Value, balance.Value, ct);
                        }
                    }
                }

                await unitOfWork.SaveChangesAsync(ct);
            }, ct);

            // Told last, outside the money: a push that fails must not unpay
            // anybody. The amount rides along because the banner is written on
            // the server and the number is the whole news.
            await notifications.RaiseAsync(
                referrer.Id,
                inviteeId,
                NotificationType.ReferralJoined,
                targetId: referral.Id,
                ct,
                detail: settings.ReferrerReward.ToString());
        }
        catch (Exception e)
        {
            logger.LogError(
                e,
                "Referral for {Invitee} with code {Code} could not be paid",
                inviteeId,
                code);
        }
    }
}
