using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Giftbox.Application.Notifications;
using Giftbox.Application.MediaAssets;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;

namespace Giftbox.Application.Friends;

/// <summary>
/// Friend requests, friendships and blocks.
/// </summary>
/// <remarks>
/// Every method here answers from the caller's side. The database stores one
/// row per pair with no notion of "mine" or "theirs"; turning that into
/// "they asked you" or "you asked them" is this class's job, and doing it in
/// one place is why the client never has to compare two ids to decide which
/// button to draw.
/// </remarks>
public sealed class FriendshipService(
    IFriendshipRepository friendships,
    IUserBlockRepository blocks,
    IUserRepository users,
    IGiftboxRepository giftboxes,
    IPostRepository posts,
    NotificationService notifications,
    IConversationRepository conversations,
    IChatNotifier notifier,
    IQuotaRepository quotas,
    IProfileViewRepository profileViews,
    IUnitOfWork unitOfWork)
{
    public async Task<FriendshipStateResponse> SendRequestAsync(
        Guid userId,
        Guid targetId,
        CancellationToken ct)
    {
        if (userId == targetId)
        {
            throw AppException.BadRequest(ErrorCodes.FriendRequestSelf);
        }

        var target = await users.FindByIdAsync(targetId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        await EnsureNotBlockedAsync(userId, target.Id, ct);

        var existing = await friendships.FindAsync(userId, targetId, ct);

        // Checked here rather than at the top, because most of the ways into
        // this method are not a new request at all: asking somebody who
        // already asked you is an acceptance, and asking twice is a no-op.
        // Charging those against the day's allowance would spend it on
        // requests that were never sent.
        if (existing is null || existing.Status == FriendshipStatus.Declined)
        {
            await EnsureRequestAllowanceAsync(userId, ct);
        }
        if (existing is not null)
        {
            switch (existing.Status)
            {
                case FriendshipStatus.Accepted:
                    throw AppException.Conflict(ErrorCodes.AlreadyFriends);

                case FriendshipStatus.Pending
                    when existing.InitiatedById == userId:
                    // Asking twice is not an error worth failing on — the
                    // request they wanted to exist already does.
                    return State(existing, userId);

                case FriendshipStatus.Pending:
                    // They asked first. Asking back is how you say yes.
                    return await AcceptAsync(userId, targetId, ct);

                case FriendshipStatus.Declined:
                    return await RenewDeclinedAsync(existing, userId, ct);
            }
        }

        var (a, b) = Friendship.Pair(userId, targetId);
        var friendship = new Friendship
        {
            UserAId = a,
            UserBId = b,
            InitiatedById = userId,
            Status = FriendshipStatus.Pending
        };

        await friendships.AddAsync(friendship, ct);
        await unitOfWork.SaveChangesAsync(ct);

        // Spent only once the request exists. Charging before the write would
        // take the allowance off somebody whose request then failed.
        await SpendRequestAsync(userId, ct);

        // The badge on their map lights up now, not on their next refresh.
        await notifier.FriendshipChangedAsync(targetId, ct);
        await notifications.RaiseAsync(
            targetId,
            userId,
            NotificationType.FriendRequest,
            targetId: null,
            ct);

        return State(friendship, userId);
    }

    /// <summary>
    /// Stops a free account past its ten requests for the day.
    /// </summary>
    /// <remarks>
    /// Read from the database rather than trusted to the client, for the same
    /// reason every other limit is: a number the app is asked to keep is a
    /// number that survives exactly until somebody reinstalls.
    /// </remarks>
    private async Task EnsureRequestAllowanceAsync(Guid userId, CancellationToken ct)
    {
        var me = await users.FindByIdAsync(userId, ct);
        if (me?.IsPremium == true) return;

        var day = Quotas.Today(DateTimeOffset.UtcNow);
        var used = await quotas.UsedAsync(userId, QuotaKind.FriendRequests, day, ct);
        if (used >= Quotas.FreeFriendRequestsPerDay)
        {
            throw AppException.TooManyRequests(ErrorCodes.FriendRequestDailyLimit);
        }
    }

    /// <summary>Takes one off the day's allowance, for a free account.</summary>
    private async Task SpendRequestAsync(Guid userId, CancellationToken ct)
    {
        var me = await users.FindByIdAsync(userId, ct);
        if (me?.IsPremium == true) return;

        await quotas.SpendAsync(
            userId,
            QuotaKind.FriendRequests,
            Quotas.Today(DateTimeOffset.UtcNow),
            ct);
    }

    /// <summary>Re-sends a request that was turned down, once it has aged.</summary>
    private async Task<FriendshipStateResponse> RenewDeclinedAsync(
        Friendship existing,
        Guid userId,
        CancellationToken ct)
    {
        var declinedAt = existing.RespondedAt ?? existing.CreatedAt;
        var repeatable = declinedAt + Friendship.DeclineCooldown;

        // Only the person who was turned down waits. If the *decliner* now
        // wants to connect, nothing is being overridden, so they may ask
        // straight away.
        if (existing.InitiatedById == userId && DateTimeOffset.UtcNow < repeatable)
        {
            throw AppException.Conflict(ErrorCodes.FriendRequestDeclined);
        }

        existing.InitiatedById = userId;
        existing.Status = FriendshipStatus.Pending;
        existing.CreatedAt = DateTimeOffset.UtcNow;
        existing.RespondedAt = null;
        await unitOfWork.SaveChangesAsync(ct);

        await notifier.FriendshipChangedAsync(existing.OtherId(userId), ct);
        await notifications.RaiseAsync(
            existing.OtherId(userId),
            userId,
            NotificationType.FriendRequest,
            targetId: null,
            ct);

        return State(existing, userId);
    }

    public async Task<FriendshipStateResponse> CancelRequestAsync(
        Guid userId,
        Guid targetId,
        CancellationToken ct)
    {
        var existing = await friendships.FindAsync(userId, targetId, ct);
        if (existing is null || existing.Status != FriendshipStatus.Pending)
        {
            throw AppException.NotFound(ErrorCodes.FriendRequestNotFound);
        }

        if (existing.InitiatedById != userId)
        {
            // Cancelling someone else's request is declining it, and that is
            // a different thing with a different record.
            throw AppException.Forbidden(ErrorCodes.FriendRequestNotFound);
        }

        // Withdrawn, not refused: it leaves no trace and no cooldown, because
        // changing your mind about asking says nothing about the other person.
        friendships.Remove(existing);
        await unitOfWork.SaveChangesAsync(ct);

        // And no trace in their notifications either. A request that has been
        // taken back is not a decision anyone still has to make.
        await notifications.WithdrawAsync(
            targetId,
            userId,
            NotificationType.FriendRequest,
            ct);

        return new FriendshipStateResponse(StateNone);
    }

    public async Task<FriendshipStateResponse> AcceptAsync(
        Guid userId,
        Guid requesterId,
        CancellationToken ct)
    {
        var existing = await friendships.FindAsync(userId, requesterId, ct)
            ?? throw AppException.NotFound(ErrorCodes.FriendRequestNotFound);

        if (existing.Status == FriendshipStatus.Accepted)
        {
            return State(existing, userId);
        }

        if (existing.Status != FriendshipStatus.Pending ||
            existing.InitiatedById == userId)
        {
            throw AppException.NotFound(ErrorCodes.FriendRequestNotFound);
        }

        await EnsureNotBlockedAsync(userId, requesterId, ct);

        existing.Status = FriendshipStatus.Accepted;
        existing.RespondedAt = DateTimeOffset.UtcNow;
        await unitOfWork.SaveChangesAsync(ct);

        // The requester's screens — a profile with a "waiting" button, the
        // giftbox they found you through — learn without being reopened.
        await notifier.FriendshipChangedAsync(requesterId, ct);

        // Their question has been answered, so it stops being a question, and
        // the answer is worth telling them.
        await notifications.WithdrawAsync(
            userId,
            requesterId,
            NotificationType.FriendRequest,
            ct);
        await notifications.RaiseAsync(
            requesterId,
            userId,
            NotificationType.FriendAccepted,
            targetId: null,
            ct);

        return State(existing, userId);
    }

    public async Task<FriendshipStateResponse> DeclineAsync(
        Guid userId,
        Guid requesterId,
        CancellationToken ct)
    {
        var existing = await friendships.FindAsync(userId, requesterId, ct);
        if (existing is null || existing.Status != FriendshipStatus.Pending ||
            existing.InitiatedById == userId)
        {
            throw AppException.NotFound(ErrorCodes.FriendRequestNotFound);
        }

        existing.Status = FriendshipStatus.Declined;
        existing.RespondedAt = DateTimeOffset.UtcNow;
        await unitOfWork.SaveChangesAsync(ct);

        await notifier.FriendshipChangedAsync(requesterId, ct);

        // Refused is still answered: it leaves their list either way.
        await notifications.WithdrawAsync(
            userId,
            requesterId,
            NotificationType.FriendRequest,
            ct);

        return new FriendshipStateResponse(StateNone);
    }

    /// <summary>Ends an accepted friendship, from either side.</summary>
    public async Task<FriendshipStateResponse> RemoveAsync(
        Guid userId,
        Guid otherId,
        CancellationToken ct)
    {
        var existing = await friendships.FindAsync(userId, otherId, ct);
        if (existing is null || existing.Status != FriendshipStatus.Accepted)
        {
            throw AppException.NotFound(ErrorCodes.NotFriends);
        }

        // Removed outright rather than marked declined: unfriending is not a
        // refusal to be asked, and either of them may ask again tomorrow.
        friendships.Remove(existing);

        // Ending the friendship also takes back any standing the thread had.
        // Acceptance is a revocable grant, and unfriending is the clearest
        // possible revocation — without this, a conversation once accepted
        // stayed open to someone the user had just removed.
        await RevokeConversationAsync(userId, otherId, ct);

        await unitOfWork.SaveChangesAsync(ct);

        await NotifyPairAsync(userId, otherId, ct);

        return new FriendshipStateResponse(StateNone);
    }

    public async Task<FriendListResponse> ListAsync(
        Guid userId,
        int limit,
        Guid? after,
        CancellationToken ct)
    {
        var rows = await friendships.AcceptedAsync(userId, limit + 1, after, ct);
        var page = rows.Take(limit).ToList();

        var items = page
            .Select(f => f.Other(userId))
            .Where(u => u is not null)
            .Select(u => new FriendResponse(
                u!.Id.ToString(),
                u.Username,
                u.DisplayName,
                MediaMapper.ToResponse(u),
                StateAccepted,
                // Presence arrives with the realtime hub. Until it does this
                // stays false rather than being guessed from a last-seen
                // column that nothing updates.
                IsOnline: false,
                IsPremium: u.IsPremium))
            .ToList();

        return new FriendListResponse(
            items,
            rows.Count > limit ? page[^1].Id.ToString() : null);
    }

    public async Task<FriendRequestListResponse> IncomingRequestsAsync(
        Guid userId,
        CancellationToken ct)
    {
        var rows = await friendships.IncomingRequestsAsync(userId, ct);

        return new FriendRequestListResponse(
            rows.Select(r => new FriendRequestResponse(
                r.Other.Id.ToString(),
                r.Other.Username,
                r.Other.DisplayName,
                MediaMapper.ToResponse(r.Other),
                r.MutualCount,
                r.Friendship.CreatedAt,
                IsPremium: r.Other.IsPremium)).ToList());
    }

    /// <summary>Someone else's profile, as the caller is allowed to see it.</summary>
    public async Task<PublicUserResponse> ProfileAsync(
        Guid userId,
        Guid targetId,
        CancellationToken ct)
    {
        var target = await users.FindByIdAsync(targetId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        // A blocked person is not shown a profile at all. Returning a stripped
        // one would still confirm the account exists and is still active.
        await EnsureNotBlockedAsync(userId, targetId, ct);

        // Recorded here rather than from an endpoint the app has to remember
        // to call — fetching somebody's profile is the visit. It happens after
        // the block check on purpose: somebody who is not allowed to see the
        // profile has not visited it.
        if (userId != targetId)
        {
            await profileViews.RecordAsync(
                targetId,
                userId,
                DateTimeOffset.UtcNow,
                ct);
        }

        var friendship = userId == targetId
            ? null
            : await friendships.FindAsync(userId, targetId, ct);

        return new PublicUserResponse(
            target.Id.ToString(),
            target.Username,
            target.DisplayName,
            MediaMapper.ToResponse(target),
            target.Bio,
            target.IsPremium,
            friendship is null ? StateNone : StateOf(friendship, userId),
            await friendships.CountAcceptedAsync(targetId, ct),
            await giftboxes.CountActiveByCreatorAsync(targetId, ct),
            await posts.CountByAuthorAsync(targetId, ct));
    }

    /// <summary>Finds the person behind a friend code.</summary>
    public async Task<PublicUserResponse> ByFriendCodeAsync(
        Guid userId,
        string friendCode,
        CancellationToken ct)
    {
        var normalized = (friendCode ?? string.Empty).Trim().ToUpperInvariant();
        var target = await users.FindByFriendCodeAsync(normalized, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        return await ProfileAsync(userId, target.Id, ct);
    }

    public async Task<FriendshipStateResponse> BlockAsync(
        Guid userId,
        Guid targetId,
        CancellationToken ct)
    {
        if (userId == targetId)
        {
            throw AppException.BadRequest(ErrorCodes.FriendRequestSelf);
        }

        _ = await users.FindByIdAsync(targetId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        var existing = await blocks.FindAsync(userId, targetId, ct);
        if (existing is null)
        {
            await blocks.AddAsync(
                new UserBlock { BlockerId = userId, BlockedId = targetId },
                ct);
        }

        // Blocking ends the relationship. Leaving the friendship in place
        // would mean unblocking silently restores a connection the user
        // already walked away from.
        var friendship = await friendships.FindAsync(userId, targetId, ct);
        if (friendship is not null) friendships.Remove(friendship);

        // And takes back the thread's acceptance, so lifting the block later
        // does not resurrect a conversation the block was meant to end.
        await RevokeConversationAsync(userId, targetId, ct);

        await unitOfWork.SaveChangesAsync(ct);

        await NotifyPairAsync(userId, targetId, ct);

        return new FriendshipStateResponse(StateBlocked);
    }

    public async Task<FriendshipStateResponse> UnblockAsync(
        Guid userId,
        Guid targetId,
        CancellationToken ct)
    {
        var existing = await blocks.FindAsync(userId, targetId, ct);
        if (existing is not null)
        {
            blocks.Remove(existing);
            await unitOfWork.SaveChangesAsync(ct);
            await NotifyPairAsync(userId, targetId, ct);
        }

        // Back to strangers, never back to friends.
        return new FriendshipStateResponse(StateNone);
    }

    /// <summary>
    /// Takes back a thread's standing acceptance, if it had one.
    /// </summary>
    /// <remarks>
    /// Does not save — the caller's transaction does, so the revocation and
    /// the relationship change land together or not at all.
    /// </remarks>
    private async Task RevokeConversationAsync(
        Guid userId,
        Guid otherId,
        CancellationToken ct)
    {
        var conversation = await conversations.FindBetweenAsync(userId, otherId, ct);
        if (conversation?.AcceptedAt is null) return;

        conversation.AcceptedAt = null;
        _revokedConversationId = conversation.Id;
    }

    /// <summary>Set when a revocation happened, so both sides can be told.</summary>
    private Guid? _revokedConversationId;

    /// <summary>
    /// Tells both people that the ground between them moved.
    /// </summary>
    /// <remarks>
    /// Both, not just the other one: an unfriend done on a second device has
    /// to reach the first, and a revoked thread has to close on whichever
    /// screen currently has it open.
    /// </remarks>
    private async Task NotifyPairAsync(Guid first, Guid second, CancellationToken ct)
    {
        await notifier.FriendshipChangedAsync(first, ct);
        await notifier.FriendshipChangedAsync(second, ct);

        if (_revokedConversationId is { } conversationId)
        {
            _revokedConversationId = null;
            await notifier.ConversationChangedAsync(
                first, conversationId.ToString(), ct);
            await notifier.ConversationChangedAsync(
                second, conversationId.ToString(), ct);
        }
    }

    /// <summary>The caller's block list, for the privacy screen.</summary>
    public async Task<BlockedListResponse> BlockedAsync(
        Guid userId,
        CancellationToken ct)
    {
        var rows = await blocks.BlockedByAsync(userId, ct);

        return new BlockedListResponse(
            rows.Where(b => b.Blocked is not null)
                .Select(b => new BlockedUserResponse(
                    b.Blocked!.Id.ToString(),
                    b.Blocked.Username,
                    b.Blocked.DisplayName,
                    MediaMapper.ToResponse(b.Blocked)))
                .ToList());
    }

    private async Task EnsureNotBlockedAsync(
        Guid userId,
        Guid otherId,
        CancellationToken ct)
    {
        if (await blocks.ExistsBetweenAsync(userId, otherId, ct))
        {
            // The same answer whichever way the block runs: telling someone
            // they have been blocked, as opposed to merely refused, is itself
            // information they are not owed.
            throw AppException.Forbidden(ErrorCodes.UserBlocked);
        }
    }

    private static FriendshipStateResponse State(Friendship f, Guid userId) =>
        new(StateOf(f, userId));

    private static string StateOf(Friendship f, Guid userId) => f.Status switch
    {
        FriendshipStatus.Accepted => StateAccepted,
        FriendshipStatus.Pending when f.InitiatedById == userId => StateOutgoing,
        FriendshipStatus.Pending => StateIncoming,
        _ => StateNone
    };

    private const string StateNone = "NONE";
    private const string StateOutgoing = "OUTGOING_PENDING";
    private const string StateIncoming = "INCOMING_PENDING";
    private const string StateAccepted = "ACCEPTED";
    private const string StateBlocked = "BLOCKED";
}
