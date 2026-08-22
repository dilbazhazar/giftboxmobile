using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Giftbox.Application.MediaAssets;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;

namespace Giftbox.Application.Premium;

/// <summary>What premium actually buys, on the server that decides it.</summary>
/// <remarks>
/// Everything here is gated on <see cref="User.IsPremium"/> read from the
/// database at the moment of the request. Nothing is gated in the app: a client
/// that decides its own entitlement is a client that can be told to decide
/// differently, and these are the features somebody paid for.
/// </remarks>
public sealed class PremiumService(
    IProfileViewRepository views,
    IMessageRepository messages,
    IQuotaRepository quotas,
    IUserRepository users)
{
    /// <summary>How many visitors a paid account is shown at once.</summary>
    private const int PageSize = 50;

    /// <summary>Notes that somebody opened a profile.</summary>
    /// <remarks>
    /// Called from the profile read rather than from an endpoint of its own.
    /// An explicit "I looked at you" call would be one more thing the app has
    /// to remember to send and one more thing anybody could send without
    /// looking; fetching the profile is the visit.
    /// </remarks>
    public Task RecordVisitAsync(Guid profileId, Guid viewerId, CancellationToken ct)
    {
        if (profileId == viewerId) return Task.CompletedTask;
        return views.RecordAsync(profileId, viewerId, DateTimeOffset.UtcNow, ct);
    }

    /// <summary>Who has been looking at the caller.</summary>
    public async Task<ProfileVisitorsResponse> VisitorsAsync(
        Guid userId,
        CancellationToken ct)
    {
        var me = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        var unique = await views.UniqueVisitorsAsync(userId, ct);
        var total = await views.TotalVisitsAsync(userId, ct);

        var take = me.IsPremium ? PageSize : ProfileView.FreePreview;
        var visitors = await views.VisitorsAsync(userId, take, ct);

        var items = visitors
            .Select(v => me.IsPremium
                ? new ProfileVisitorResponse(
                    v.Viewer!.Id.ToString(),
                    v.Viewer.Username,
                    v.Viewer.DisplayName,
                    MediaMapper.ToResponse(v.Viewer),
                    v.Viewer.IsPremium,
                    v.Visits,
                    v.LastViewedAt,
                    Hidden: false)
                // The times and the counts, and nothing that names anybody.
                // What is not sent cannot be un-blurred.
                : new ProfileVisitorResponse(
                    null,
                    null,
                    null,
                    null,
                    IsPremium: false,
                    v.Visits,
                    v.LastViewedAt,
                    Hidden: true))
            .ToList();

        return new ProfileVisitorsResponse(
            unique,
            total,
            items,
            HiddenCount: me.IsPremium ? 0 : Math.Max(0, unique - items.Count),
            Locked: !me.IsPremium);
    }

    /// <summary>What the caller has left today.</summary>
    public async Task<AllowanceResponse> AllowanceAsync(
        Guid userId,
        CancellationToken ct)
    {
        var me = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        var now = DateTimeOffset.UtcNow;
        var day = Quotas.Today(now);

        return new AllowanceResponse(
            me.IsPremium,
            FriendRequestsUsed: await quotas.UsedAsync(
                userId, QuotaKind.FriendRequests, day, ct),
            FriendRequestsLimit: Quotas.FreeFriendRequestsPerDay,
            // Counted the same way the check counts it, so the number the
            // app shows and the number that refuses a message cannot disagree.
            ConversationsUsed: (await messages.PeersWrittenToAsync(
                userId, Quotas.DayStart(now), Quotas.NextReset(now), ct)).Count,
            ConversationsLimit: Quotas.FreeConversationsPerDay,
            ResetsAt: Quotas.NextReset(now));
    }
}
