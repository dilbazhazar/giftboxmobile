using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Giftbox.Application.Notifications;
using Giftbox.Application.MediaAssets;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;

namespace Giftbox.Application.Messages;

/// <summary>
/// Conversations, message requests and delivery.
/// </summary>
/// <remarks>
/// The rule about who may reach whom belongs to the recipient and is applied
/// here, on every send. The client renders the setting but never decides it:
/// a caller that lies about the policy, the friendship or the block changes
/// nothing about where their message lands.
/// </remarks>
public sealed class MessageService(
    IConversationRepository conversations,
    IMessageRepository messages,
    IUserRepository users,
    IFriendshipRepository friendships,
    IUserBlockRepository blocks,
    IMediaRepository media,
    IChatNotifier notifier,
    NotificationService notifications,
    IPushSender push,
    IQuotaRepository quotas,
    IUnitOfWork unitOfWork)
{
    public async Task<SendMessageResponse> SendAsync(
        Guid senderId,
        Guid? conversationId,
        SendMessageRequest request,
        CancellationToken ct)
    {
        var text = request.Text?.Trim();
        var mediaId = ParseOptional(request.MediaId);

        if (string.IsNullOrEmpty(text) && mediaId is null)
        {
            throw AppException.BadRequest(ErrorCodes.MessageEmpty);
        }

        if (text is { Length: > Message.MaxTextLength })
        {
            throw AppException.BadRequest(ErrorCodes.MessageTooLong);
        }

        if (string.IsNullOrWhiteSpace(request.ClientMessageId) ||
            request.ClientMessageId.Length > 64)
        {
            throw AppException.BadRequest(ErrorCodes.ClientMessageIdInvalid);
        }

        var conversation = conversationId is { } id
            ? await conversations.FindAsync(id, ct)
                ?? throw AppException.NotFound(ErrorCodes.ConversationNotFound)
            : null;

        if (conversation is not null && !conversation.IsParticipant(senderId))
        {
            throw AppException.NotFound(ErrorCodes.ConversationNotFound);
        }

        var recipientId = conversation?.OtherId(senderId)
            ?? ParseOptional(request.UserId)
            ?? throw AppException.BadRequest(ErrorCodes.UserNotFound);

        if (recipientId == senderId)
        {
            throw AppException.BadRequest(ErrorCodes.MessageSelf);
        }

        var recipient = await users.FindByIdAsync(recipientId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        conversation ??= await conversations.FindBetweenAsync(senderId, recipientId, ct);

        var (canSend, reason) = await SendPermissionAsync(
            senderId,
            recipient,
            conversation,
            ct);

        if (!canSend)
        {
            throw AppException.Forbidden(
                reason == BlockedReasonBlocked
                    ? ErrorCodes.UserBlocked
                    : ErrorCodes.MessageNotAllowed);
        }

        var mayReachInbox = await MayReachInboxAsync(senderId, recipient, ct);

        if (conversation is null)
        {
            // Everything below is about opening a thread that does not exist
            // yet. Once one exists it costs nothing to keep writing in it —
            // the slot is already taken and the day's allowance already spent.
            await EnsureCanOpenThreadAsync(senderId, recipientId, ct);

            var (a, b) = Conversation.Pair(senderId, recipientId);
            conversation = new Conversation
            {
                UserAId = a,
                UserBId = b,
                InitiatedById = senderId,
                State = mayReachInbox
                    ? ConversationState.Direct
                    : ConversationState.Request
            };
            await conversations.AddAsync(conversation, ct);
            await SpendThreadAsync(senderId, ct);
        }
        else if (conversation.State != ConversationState.Direct && mayReachInbox)
        {
            // They have since become friends, or the recipient opened their
            // inbox up. Whatever kept this thread out of it no longer holds,
            // so it becomes a normal conversation rather than staying stuck.
            conversation.State = ConversationState.Direct;
        }

        var existing = await messages.FindByClientIdAsync(
            conversation.Id,
            senderId,
            request.ClientMessageId,
            ct);

        if (existing is not null)
        {
            // A retry of something that already landed. Returning the stored
            // message is the whole point of the client id: the sender gets the
            // same answer twice instead of a duplicate in the thread.
            return Result(conversation, existing, senderId);
        }

        var message = new Message
        {
            ConversationId = conversation.Id,
            SenderId = senderId,
            Kind = mediaId is null ? MessageKind.Text : MessageKind.Image,
            Text = string.IsNullOrEmpty(text) ? null : text,
            MediaId = await ResolveMediaAsync(senderId, mediaId, ct),
            ReplyToMessageId = await ResolveReplyAsync(
                conversation.Id,
                ParseOptional(request.ReplyToMessageId),
                ct),
            ClientMessageId = request.ClientMessageId
        };

        await messages.AddAsync(message, ct);

        conversation.LastMessageAt = message.CreatedAt;
        // Sending is reading: your own message can never be unread to you.
        conversation.MarkRead(senderId, message.CreatedAt);

        await unitOfWork.SaveChangesAsync(ct);

        // The peers are only loaded on a conversation that was read back;
        // a thread created a moment ago has none, and the envelope needs the
        // sender's name and photo.
        if (conversation.UserA is null || conversation.UserB is null)
        {
            conversation = (await conversations.FindAsync(conversation.Id, ct))!;
        }

        // Pushed after the write, never instead of it. If the push fails the
        // message is still stored, and the recipient picks it up from history
        // the next time they open the app.
        var reached = false;
        if (conversation.ShouldNotify(recipientId))
        {
            reached = await notifier.MessageAsync(
                recipientId,
                new ChatEventEnvelope(
                    ChatEventEnvelope.KindMessage,
                    // Told from the recipient's side. Neither mark can be past
                    // a message written a moment ago, so it arrives unread and
                    // undelivered — which is exactly what it is.
                    Map(message, recipientId, ThreadMarks.None),
                    Peer(conversation.Other(recipientId)),
                    WireKind(conversation, recipientId)),
                ct);
        }

        if (reached)
        {
            // It landed on a live connection, so it is delivered. The sender's
            // second tick appears without either side doing anything.
            conversation.MarkDelivered(recipientId, message.CreatedAt);
            await unitOfWork.SaveChangesAsync(ct);

            await notifier.DeliveredAsync(
                senderId,
                conversation.Id.ToString(),
                message.CreatedAt,
                ct);
        }

        // A message request is a decision waiting on the recipient, so it
        // belongs in the notification list. An ordinary message does not: the
        // inbox already has its own unread count, and a second badge for the
        // same thing is one badge too many.
        //
        // But the inbox cannot ring a phone in a pocket. So an ordinary message
        // still pushes — it just leaves no row behind. The two used to be the
        // same call, which is why a friend writing to a closed app reached
        // nobody at all.
        if (conversation.ShouldNotify(recipientId))
        {
            if (conversation.State == ConversationState.Request &&
                conversation.InitiatedById == senderId)
            {
                // Raising it already pushes, and it pushes the right words:
                // "sent you a message request" rather than the message, which
                // is not something a stranger gets to put on a lock screen.
                await notifications.RaiseAsync(
                    recipientId,
                    senderId,
                    NotificationType.MessageRequest,
                    conversation.Id,
                    ct);
            }
            else
            {
                // Sent whether or not the socket reached them. A live
                // connection can outlive the app being visible by a few
                // seconds, and betting on it means the occasional message that
                // arrives nowhere. The app suppresses its own banner while it
                // is in the foreground, so the cost of being wrong the other
                // way is nothing.
                await push.SendMessageAsync(
                    recipientId,
                    senderId,
                    conversation.Id,
                    message.Kind == MessageKind.Text ? message.Text : null,
                    ct);
            }
        }

        return Result(conversation, message, senderId);
    }

    /// <summary>
    /// Whether a new thread may be opened at all, on either side.
    /// </summary>
    /// <remarks>
    /// <para>
    /// Three questions, and they fail differently on purpose. The sender may be
    /// out of slots, which they fix by ending a conversation. They may be out
    /// of new people for today, which they fix by waiting. Or the recipient may
    /// be full — which the sender cannot fix at all, and being told the truth
    /// about that is better than a message that appears to send and reaches
    /// nobody.
    /// </para>
    /// <para>
    /// The recipient's limit holds regardless of who is writing. A paid account
    /// buys its own allowances; it does not buy the right to fill somebody
    /// else's inbox past what they agreed to.
    /// </para>
    /// </remarks>
    private async Task EnsureCanOpenThreadAsync(
        Guid senderId,
        Guid recipientId,
        CancellationToken ct)
    {
        var sender = await users.FindByIdAsync(senderId, ct);
        var recipient = await users.FindByIdAsync(recipientId, ct);

        if (recipient?.IsPremium != true)
        {
            var theirs = await conversations.OpenCountAsync(recipientId, ct);
            if (theirs >= Quotas.FreeOpenConversations)
            {
                throw AppException.Forbidden(ErrorCodes.RecipientConversationsFull);
            }
        }

        if (sender?.IsPremium == true) return;

        var mine = await conversations.OpenCountAsync(senderId, ct);
        if (mine >= Quotas.FreeOpenConversations)
        {
            throw AppException.Forbidden(ErrorCodes.ConversationsFull);
        }

        var day = Quotas.Today(DateTimeOffset.UtcNow);
        var used = await quotas.UsedAsync(senderId, QuotaKind.NewConversations, day, ct);
        if (used >= Quotas.FreeNewConversationsPerDay)
        {
            throw AppException.TooManyRequests(ErrorCodes.ConversationDailyLimit);
        }
    }

    /// <summary>Takes one off the day's new-thread allowance.</summary>
    private async Task SpendThreadAsync(Guid senderId, CancellationToken ct)
    {
        var sender = await users.FindByIdAsync(senderId, ct);
        if (sender?.IsPremium == true) return;

        await quotas.SpendAsync(
            senderId,
            QuotaKind.NewConversations,
            Quotas.Today(DateTimeOffset.UtcNow),
            ct);
    }

    /// <summary>
    /// Whether the caller may write in this thread, and why not.
    /// </summary>
    /// <remarks>
    /// A stranger gets one message. It arrives as a request, and until the
    /// recipient answers it there is nothing more to say — writing further
    /// into a thread nobody has agreed to is what makes a messenger a
    /// megaphone. The same applies after a friendship ends: if they only
    /// accept friends and you are no longer one, the conversation is over
    /// until that changes.
    /// </remarks>
    private async Task<(bool CanSend, string? Reason)> SendPermissionAsync(
        Guid senderId,
        User recipient,
        Conversation? conversation,
        CancellationToken ct)
    {
        if (await blocks.ExistsBetweenAsync(senderId, recipient.Id, ct))
        {
            return (false, BlockedReasonBlocked);
        }

        // Being friends is the strongest acceptance there is: it overrides a
        // declined request and revives an unmatched thread, because agreeing
        // to be friends *is* agreeing to talk. Checked before the state
        // machinery so re-friending is always a way back.
        var friendship = await friendships.FindAsync(senderId, recipient.Id, ct);
        if (friendship is { Status: FriendshipStatus.Accepted })
        {
            return (true, null);
        }

        // A thread that already exists is still governed by today's rules. An
        // open conversation was the one hole in this: two people who had been
        // talking kept talking after the friendship ended and after the
        // recipient closed their inbox, because the thread was already there.
        if (conversation?.State is null or ConversationState.Direct)
        {
            // Someone who was let in stays in. Everyone else is judged by
            // today's rules, which is what closes a thread when a friendship
            // ends and the other person only accepts friends.
            if (conversation?.AcceptedAt is not null) return (true, null);

            return recipient.MessagePolicy == MessagePolicy.Everyone
                ? (true, null)
                // A stranger may still open a *new* thread — that is the one
                // message request. What they may not do is carry on in an old
                // one after being shut out.
                : conversation is null
                    ? (true, null)
                    : (false, BlockedReasonNotFriends);
        }

        switch (conversation!.State)
        {
            case ConversationState.Declined when
                conversation.InitiatedById == senderId:
                // Declined and unmatched land here: a refusal aimed at this
                // person holds regardless of how open their policy is.
                return (false, BlockedReasonDeclined);

            case ConversationState.Request when
                conversation.InitiatedById == senderId:
                // One request, not a stream — but only once one has actually
                // been sent. Opening a chat creates this row, and a thread
                // with nothing in it is somebody about to write their first
                // message, not somebody waiting on an answer.
                return await conversations.HasMessagesAsync(conversation.Id, ct)
                    ? (false, BlockedReasonAwaiting)
                    : (true, null);
        }

        // The thread is waiting on the caller, so answering it is allowed.
        return (true, null);
    }

    /// <summary>
    /// Whether a message from <paramref name="senderId"/> lands in the
    /// recipient's inbox rather than in their requests.
    /// </summary>
    private async Task<bool> MayReachInboxAsync(
        Guid senderId,
        User recipient,
        CancellationToken ct)
    {
        if (recipient.MessagePolicy == MessagePolicy.Everyone) return true;

        var friendship = await friendships.FindAsync(senderId, recipient.Id, ct);
        return friendship is { Status: FriendshipStatus.Accepted };
    }

    private async Task<Guid?> ResolveMediaAsync(
        Guid senderId,
        Guid? mediaId,
        CancellationToken ct)
    {
        if (mediaId is null) return null;

        var asset = await media.FindAsync(mediaId.Value, ct);
        if (asset is null || !asset.IsUsable || asset.OwnerId != senderId)
        {
            // Attaching someone else's upload would let a caller republish any
            // image whose id they can guess.
            throw AppException.NotFound(ErrorCodes.MediaNotFound);
        }

        return asset.Id;
    }

    private async Task<Guid?> ResolveReplyAsync(
        Guid conversationId,
        Guid? replyToId,
        CancellationToken ct)
    {
        if (replyToId is null) return null;

        var target = await messages.FindAsync(replyToId.Value, ct);
        // Replying across threads would quote a message the reader cannot see.
        return target is not null && target.ConversationId == conversationId
            ? target.Id
            : null;
    }

    /// <summary>
    /// The thread with someone, opening an empty one if there is none.
    /// </summary>
    /// <remarks>
    /// Lets the client navigate to a chat before anything has been said. The
    /// empty thread is invisible to both inboxes until the first message, so
    /// tapping "message" and changing your mind leaves no trace.
    /// </remarks>
    public async Task<ConversationResponse> WithUserAsync(
        Guid userId,
        Guid otherId,
        CancellationToken ct)
    {
        if (userId == otherId)
        {
            throw AppException.BadRequest(ErrorCodes.MessageSelf);
        }

        var other = await users.FindByIdAsync(otherId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        if (await blocks.ExistsBetweenAsync(userId, otherId, ct))
        {
            throw AppException.Forbidden(ErrorCodes.UserBlocked);
        }

        var conversation = await conversations.FindBetweenAsync(userId, otherId, ct);
        if (conversation is null)
        {
            var (a, b) = Conversation.Pair(userId, otherId);
            conversation = new Conversation
            {
                UserAId = a,
                UserBId = b,
                InitiatedById = userId,
                // Where it will land is decided here and re-checked on every
                // send, so a policy change between the two is picked up.
                State = await MayReachInboxAsync(userId, other, ct)
                    ? ConversationState.Direct
                    : ConversationState.Request
            };

            await conversations.AddAsync(conversation, ct);
            await unitOfWork.SaveChangesAsync(ct);

            // Freshly created: the navigations the mapper reads are not
            // populated until it is loaded back.
            conversation = await conversations.FindAsync(conversation.Id, ct)!;
        }

        return (await MapAsync(userId, [conversation!], ct))[0];
    }

    public async Task<ConversationListResponse> InboxAsync(
        Guid userId,
        int limit,
        DateTimeOffset? before,
        CancellationToken ct)
    {
        var rows = await conversations.InboxAsync(userId, limit + 1, before, ct);
        var page = rows.Take(limit).ToList();

        // Loading the inbox is proof the device has these. Only the threads
        // whose mark actually moves are written and announced, so the common
        // case — opening an app with nothing new — costs nothing.
        await StampDeliveryAsync(userId, page, ct);

        return new ConversationListResponse(
            await MapAsync(userId, page, ct),
            rows.Count > limit
                ? page[^1].LastMessageAt.ToString("O")
                : null);
    }

    public async Task<ConversationListResponse> RequestsAsync(
        Guid userId,
        CancellationToken ct)
    {
        var rows = await conversations.RequestsAsync(userId, ct);
        return new ConversationListResponse(await MapAsync(userId, rows, ct), null);
    }

    public async Task<MessagePageResponse> HistoryAsync(
        Guid userId,
        Guid conversationId,
        int limit,
        Guid? before,
        CancellationToken ct)
    {
        var conversation = await Participating(userId, conversationId, ct);

        var rows = await messages.HistoryAsync(
            conversationId,
            limit + 1,
            before,
            conversation.ClearedAt(userId),
            ct);
        var page = rows.Take(limit).ToList();

        // Opening a thread is proof too, and it covers the case where the app
        // was closed when the message arrived.
        var newest = page.Where(m => m.SenderId != userId)
            .Select(m => m.CreatedAt)
            .DefaultIfEmpty()
            .Max();

        if (newest != default && conversation.MarkDelivered(userId, newest))
        {
            await unitOfWork.SaveChangesAsync(ct);
            await notifier.DeliveredAsync(
                conversation.OtherId(userId),
                conversation.Id.ToString(),
                newest,
                ct);
        }

        var marks = ThreadMarks.For(conversation, userId);

        // Oldest last on the wire, which is the order a chat renders in.
        var items = page.Select(m => Map(m, userId, marks)).ToList();

        return new MessagePageResponse(
            items,
            rows.Count > limit ? page[^1].Id.ToString() : null);
    }

    /// <summary>Marks everything up to a moment as read.</summary>
    public async Task<ConversationResponse> MarkReadAsync(
        Guid userId,
        Guid conversationId,
        DateTimeOffset? until,
        CancellationToken ct)
    {
        var conversation = await Participating(userId, conversationId, ct);

        // A client's clock is not evidence. Anything ahead of now is clamped,
        // or a fast phone could mark future messages read.
        var now = DateTimeOffset.UtcNow;
        var readUntil = until is null || until > now ? now : until.Value;
        conversation.MarkRead(userId, readUntil);
        await unitOfWork.SaveChangesAsync(ct);

        // The other side's ticks turn blue on their screen, not on a poll.
        await notifier.ReadAsync(
            conversation.OtherId(userId),
            conversation.Id.ToString(),
            readUntil,
            ct);

        return (await MapAsync(userId, [conversation], ct))[0];
    }

    /// <summary>
    /// Sets or replaces the caller's reaction to a message.
    /// </summary>
    /// <remarks>
    /// One per person, so reacting again swaps the emoji instead of stacking.
    /// An empty emoji removes it, which lets the client use one call for both
    /// "react" and "take it back".
    /// </remarks>
    public async Task<MessageResponse> ReactAsync(
        Guid userId,
        Guid messageId,
        string? emoji,
        CancellationToken ct)
    {
        var message = await messages.FindAsync(messageId, ct)
            ?? throw AppException.NotFound(ErrorCodes.MessageNotFound);

        var conversation = await Participating(userId, message.ConversationId, ct);

        var trimmed = emoji?.Trim();
        if (trimmed is { Length: > MessageReaction.MaxEmojiLength })
        {
            throw AppException.BadRequest(ErrorCodes.ReactionInvalid);
        }

        var existing = await messages.FindReactionAsync(messageId, userId, ct);

        if (string.IsNullOrEmpty(trimmed))
        {
            if (existing is not null) messages.RemoveReaction(existing);
        }
        else if (existing is not null)
        {
            existing.Emoji = trimmed;
        }
        else
        {
            await messages.AddReactionAsync(
                new MessageReaction
                {
                    MessageId = messageId,
                    UserId = userId,
                    Emoji = trimmed
                },
                ct);
        }

        await unitOfWork.SaveChangesAsync(ct);

        var updated = await messages.FindAsync(messageId, ct)!;

        // The other side sees it appear without reloading the thread. Marked
        // as an update so it never announces itself as an incoming message —
        // a thumbs-up is not a notification.
        await notifier.MessageAsync(
            conversation.OtherId(userId),
            new ChatEventEnvelope(
                ChatEventEnvelope.KindUpdate,
                Map(
                    updated!,
                    conversation.OtherId(userId),
                    ThreadMarks.For(conversation, conversation.OtherId(userId))),
                Peer(conversation.Other(conversation.OtherId(userId))),
                WireKind(conversation, conversation.OtherId(userId))),
            ct);

        return Map(updated!, userId, ThreadMarks.For(conversation, userId));
    }

    /// <summary>
    /// Empties a thread for the caller and nobody else.
    /// </summary>
    /// <remarks>
    /// Tidying, not a decision about the other person. They keep their copy
    /// and they keep whatever standing they had — deleting your own messages
    /// should not quietly withdraw permission you gave, any more than it
    /// should reach into somebody else's phone. Withdrawing permission is
    /// <see cref="UnmatchAsync"/>, and it is a separate thing you choose.
    /// </remarks>
    public async Task ClearAsync(
        Guid userId,
        Guid conversationId,
        CancellationToken ct)
    {
        var conversation = await Participating(userId, conversationId, ct);
        conversation.Clear(userId, DateTimeOffset.UtcNow);
        await unitOfWork.SaveChangesAsync(ct);
    }

    /// <summary>
    /// Empties the thread and takes back the permission that opened it.
    /// </summary>
    /// <remarks>
    /// The heavier of the two. Once this is done the other person is judged
    /// as a stranger again: if the caller only accepts messages from friends
    /// and they are not one, they cannot write any more.
    /// </remarks>
    public async Task UnmatchAsync(
        Guid userId,
        Guid conversationId,
        CancellationToken ct)
    {
        var conversation = await Participating(userId, conversationId, ct);
        var otherId = conversation.OtherId(userId);

        conversation.Clear(userId, DateTimeOffset.UtcNow);
        conversation.AcceptedAt = null;

        // A refusal aimed at this person, not a fall-back to the general
        // policy. The first version only revoked the acceptance and let the
        // policy decide from there — under the default "everyone" policy that
        // decided nothing, and the unmatched person kept writing. Declined is
        // the state that already means "this particular person may not", so
        // the thread is put there, aimed at them.
        conversation.State = ConversationState.Declined;
        conversation.InitiatedById = otherId;

        // And any friendship goes with it. An unmatch that left the
        // friendship standing would be undone by the friends-may-always-write
        // rule the moment it was made.
        var friendship = await friendships.FindAsync(userId, otherId, ct);
        if (friendship is not null) friendships.Remove(friendship);

        await unitOfWork.SaveChangesAsync(ct);

        await notifier.ConversationChangedAsync(
            otherId, conversation.Id.ToString(), ct);
        await notifier.FriendshipChangedAsync(userId, ct);
        await notifier.FriendshipChangedAsync(otherId, ct);
    }

    /// <summary>
    /// Threads the caller has refused, for the privacy screen.
    /// </summary>
    public async Task<ConversationListResponse> RefusedAsync(
        Guid userId,
        CancellationToken ct)
    {
        var rows = await conversations.RefusedAsync(userId, ct);
        return new ConversationListResponse(await MapAsync(userId, rows, ct), null);
    }

    /// <summary>
    /// Takes back a refusal — un-declines a request, restores a removed
    /// match.
    /// </summary>
    /// <remarks>
    /// The mirror of unmatch, held by the same person: only the refuser can
    /// lift the refusal, and lifting it counts as an acceptance so the other
    /// side may write again regardless of policy.
    /// </remarks>
    public async Task<ConversationResponse> RematchAsync(
        Guid userId,
        Guid conversationId,
        CancellationToken ct)
    {
        var conversation = await Participating(userId, conversationId, ct);

        if (conversation.State != ConversationState.Declined ||
            conversation.InitiatedById == userId)
        {
            // Not theirs to lift. The same answer as "no such thread", so the
            // endpoint confirms nothing about other people's refusals.
            throw AppException.NotFound(ErrorCodes.ConversationNotFound);
        }

        conversation.State = ConversationState.Direct;
        conversation.AcceptedAt = DateTimeOffset.UtcNow;
        await unitOfWork.SaveChangesAsync(ct);

        // Their composer comes back without them touching anything.
        await notifier.ConversationChangedAsync(
            conversation.OtherId(userId),
            conversation.Id.ToString(),
            ct);

        return (await MapAsync(userId, [conversation], ct))[0];
    }

    public async Task<ConversationResponse> AcceptAsync(
        Guid userId,
        Guid conversationId,
        CancellationToken ct)
    {
        var conversation = await Participating(userId, conversationId, ct);

        if (conversation.InitiatedById == userId)
        {
            // Accepting your own request is not a thing; it was never waiting
            // on you.
            throw AppException.NotFound(ErrorCodes.ConversationNotFound);
        }

        conversation.State = ConversationState.Direct;
        // Recorded, not implied by the state: a thread can also become Direct
        // because the two became friends, and that is a different promise.
        conversation.AcceptedAt = DateTimeOffset.UtcNow;
        await unitOfWork.SaveChangesAsync(ct);

        return (await MapAsync(userId, [conversation], ct))[0];
    }

    /// <summary>
    /// Refuses a request.
    /// </summary>
    /// <remarks>
    /// The thread leaves the recipient's lists and stops reaching them. The
    /// sender is not told and keeps their own copy: telling someone they were
    /// refused invites a second attempt through another channel, which is the
    /// opposite of what refusing was for. If the two later become friends the
    /// thread revives on its own, from <see cref="SendAsync"/>.
    /// </remarks>
    public async Task DeclineAsync(
        Guid userId,
        Guid conversationId,
        CancellationToken ct)
    {
        var conversation = await Participating(userId, conversationId, ct);

        if (conversation.InitiatedById == userId)
        {
            throw AppException.NotFound(ErrorCodes.ConversationNotFound);
        }

        conversation.State = ConversationState.Declined;
        await unitOfWork.SaveChangesAsync(ct);
    }

    public async Task<MessagePreferencesResponse> PreferencesAsync(
        Guid userId,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);
        return new MessagePreferencesResponse(Wire(user.MessagePolicy));
    }

    public async Task<MessagePreferencesResponse> SetPreferencesAsync(
        Guid userId,
        string policy,
        CancellationToken ct)
    {
        var parsed = policy?.Replace("_", string.Empty);
        if (!Enum.TryParse<MessagePolicy>(parsed, ignoreCase: true, out var value))
        {
            throw AppException.BadRequest(ErrorCodes.MessagePolicyInvalid);
        }

        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        user.MessagePolicy = value;
        user.UpdatedAt = DateTimeOffset.UtcNow;
        await unitOfWork.SaveChangesAsync(ct);

        return new MessagePreferencesResponse(Wire(value));
    }

    private async Task<Conversation> Participating(
        Guid userId,
        Guid conversationId,
        CancellationToken ct)
    {
        var conversation = await conversations.FindAsync(conversationId, ct);

        // The same answer for "does not exist" and "not yours": a 403 here
        // would confirm that a thread with that id exists.
        if (conversation is null || !conversation.IsParticipant(userId))
        {
            throw AppException.NotFound(ErrorCodes.ConversationNotFound);
        }

        return conversation;
    }

    private async Task<List<ConversationResponse>> MapAsync(
        Guid userId,
        IReadOnlyList<Conversation> rows,
        CancellationToken ct)
    {
        if (rows.Count == 0) return [];

        var ids = rows.Select(c => c.Id).ToList();
        var unread = await conversations.UnreadCountsAsync(userId, ids, ct);
        var latest = await conversations.LatestMessagesAsync(ids, ct);

        // All three consulted once for the whole page rather than per row.
        var separated = await blocks.SeparatedFromAsync(userId, ct);
        var peerIds = rows
            .Select(c => c.OtherId(userId))
            .Distinct()
            .ToList();
        var relationships = await friendships.BetweenAsync(userId, peerIds, ct);

        return rows.Select(c =>
        {
            var last = latest.GetValueOrDefault(c.Id);
            var marks = ThreadMarks.For(c, userId);
            var isMine = last is not null && last.SenderId == userId;
            var peer = c.Other(userId);
            var apart = peer is not null && separated.Contains(peer.Id);

            // Someone you are separated from keeps their name — you have to
            // know whose thread this is — but not their face. A blocked
            // person's photo sitting in your inbox is the block half done.
            var (canSend, blockedReason) = apart
                ? (false, BlockedReasonBlocked)
                : SendPermissionFor(
                    c,
                    userId,
                    peer,
                    relationships.GetValueOrDefault(c.OtherId(userId)),
                    hasMessages: last is not null);

            return new ConversationResponse(
                c.Id.ToString(),
                new ChatPeerResponse(
                    peer?.Id.ToString() ?? string.Empty,
                    peer?.Username ?? string.Empty,
                    peer?.DisplayName,
                    apart ? null : MediaMapper.ToResponse(peer),
                    // Presence lands with the realtime hub; until then this is
                    // false rather than a guess nothing keeps up to date.
                    IsOnline: false,
                    LastSeenAt: null,
                    // Sent even while the two are apart, unlike the avatar:
                    // premium is not something a blocked person learns about
                    // the other, it is something the ring is drawn from and
                    // there is no avatar to draw it around.
                    IsPremium: peer?.IsPremium ?? false),
                WireKind(c, userId),
                Preview(last),
                (last?.Kind ?? MessageKind.Text).ToString().ToUpperInvariant(),
                isMine,
                last is null
                    ? StatusSent
                    : isMine
                        ? Status(last, marks.TheirRead, marks.TheirDelivered)
                        : Status(last, marks.MyRead),
                c.LastMessageAt,
                unread.GetValueOrDefault(c.Id),
                canSend,
                blockedReason);
        }).ToList();
    }

    /// <summary>
    /// The part of the permission that needs no database.
    /// </summary>
    /// <remarks>
    /// Blocking is checked separately and in bulk; everything else is already
    /// on the conversation in front of us.
    /// </remarks>
    private static (bool, string?) SendPermissionFor(
        Conversation conversation,
        Guid userId,
        User? peer,
        Friendship? friendship,
        bool hasMessages)
    {
        // Friends first, mirroring the authoritative check: friendship
        // overrides everything short of a block.
        if (friendship is { Status: FriendshipStatus.Accepted })
        {
            return (true, null);
        }

        if (conversation.State == ConversationState.Direct)
        {
            var welcome = conversation.AcceptedAt is not null ||
                peer is null ||
                peer.MessagePolicy == MessagePolicy.Everyone;

            return welcome ? (true, null) : (false, BlockedReasonNotFriends);
        }

        return conversation.State switch
        {
            ConversationState.Declined when
                conversation.InitiatedById == userId =>
                (false, BlockedReasonDeclined),
            ConversationState.Request when
                conversation.InitiatedById == userId && hasMessages =>
                (false, BlockedReasonAwaiting),
            _ => (true, null)
        };
    }

    private static string? Preview(Message? message) => message switch
    {
        null => null,
        { DeletedAt: not null } => null,
        { Kind: MessageKind.Image } => message.Text,
        _ => message.Text
    };

    private static SendMessageResponse Result(
        Conversation conversation,
        Message message,
        Guid senderId) =>
        new(
            Map(message, senderId, ThreadMarks.For(conversation, senderId)),
            conversation.Id.ToString(),
            WireKind(conversation, senderId));

/// <summary>
/// Where both sides stand in one thread.
/// </summary>
/// <remarks>
/// Four timestamps travelling together, because working out a message's status
/// needs the right one of them and picking by hand at four call sites is how
/// they get mixed up.
/// </remarks>
public readonly record struct ThreadMarks(
    DateTimeOffset? TheirRead,
    DateTimeOffset? MyRead,
    DateTimeOffset? TheirDelivered,
    DateTimeOffset? MyDelivered)
{
    /// <summary>Nothing known — a message written a moment ago.</summary>
    public static readonly ThreadMarks None = new(null, null, null, null);

    public static ThreadMarks For(Conversation conversation, Guid userId)
    {
        var other = conversation.OtherId(userId);
        return new ThreadMarks(
            conversation.LastReadAt(other),
            conversation.LastReadAt(userId),
            conversation.DeliveredAt(other),
            conversation.DeliveredAt(userId));
    }
}

    /// <summary>
    /// One message, told from <paramref name="userId"/>'s side.
    /// </summary>
    /// <remarks>
    /// Status answers a different question in each direction, and both are
    /// worth answering: for a message you sent it is "have they got it and
    /// have they read it", and for one you received it is "have you read it".
    /// Reporting a single side would mean every incoming message carried a
    /// value that meant nothing.
    /// </remarks>
    private static MessageResponse Map(
        Message message,
        Guid userId,
        ThreadMarks marks) =>
        new(
            message.Id.ToString(),
            message.ConversationId.ToString(),
            message.SenderId.ToString(),
            message.SenderId == userId,
            message.Kind.ToString().ToUpperInvariant(),
            message.Text,
            MediaMapper.ToResponse(message.Media),
            message.ClientMessageId,
            message.ReplyTo is null
                ? null
                : Map(message.ReplyTo, userId, marks),
            message.SenderId == userId
                ? Status(message, marks.TheirRead, marks.TheirDelivered)
                : Status(message, marks.MyRead),
            message.Reactions
                .Select(r => new MessageReactionResponse(
                    r.Emoji,
                    r.UserId.ToString(),
                    r.UserId == userId))
                .ToList(),
            message.CreatedAt);

    /// <summary>
    /// Advances delivery across a page of threads and tells the senders.
    /// </summary>
    private async Task StampDeliveryAsync(
        Guid userId,
        IReadOnlyList<Conversation> page,
        CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;

        // Only where something actually arrived that had not been marked.
        var moved = page
            .Where(c => c.LastMessageAt >
                        (c.DeliveredAt(userId) ?? DateTimeOffset.MinValue))
            .ToList();

        if (moved.Count == 0) return;

        await conversations.MarkDeliveredAsync(
            userId,
            moved.Select(c => c.Id).ToList(),
            now,
            ct);

        foreach (var conversation in moved)
        {
            // Keep the in-memory copy honest: it is about to be mapped, and a
            // stale mark would report the page as undelivered to itself.
            conversation.MarkDelivered(userId, now);

            await notifier.DeliveredAsync(
                conversation.OtherId(userId),
                conversation.Id.ToString(),
                now,
                ct);
        }
    }

    private static ChatPeerResponse Peer(User? user) => new(
        user?.Id.ToString() ?? string.Empty,
        user?.Username ?? string.Empty,
        user?.DisplayName,
        MediaMapper.ToResponse(user),
        IsOnline: false,
        LastSeenAt: null,
        IsPremium: user?.IsPremium ?? false);

    /// <summary>
    /// How far a message got, from the sender's side.
    /// </summary>
    /// <remarks>
    /// Three rungs, and each answers a different question: the server has it,
    /// their phone has it, they looked at it. Only the last one is a claim
    /// about a person, which is why it is the one that has to be earned.
    /// </remarks>
    private static string Status(
        Message message,
        DateTimeOffset? readerLastRead,
        DateTimeOffset? readerDelivered = null)
    {
        if (readerLastRead is not null && readerLastRead >= message.CreatedAt)
        {
            return StatusRead;
        }

        return readerDelivered is not null && readerDelivered >= message.CreatedAt
            ? StatusDelivered
            : StatusSent;
    }

    /// <summary>The thread's state, told from one side.</summary>
    private static string WireKind(Conversation conversation, Guid userId) =>
        conversation.State switch
        {
            ConversationState.Direct => KindDirect,
            // The sender is never shown "request" or "declined": from their
            // side it is simply a conversation they started.
            _ when conversation.InitiatedById == userId => KindDirect,
            ConversationState.Request => KindRequest,
            _ => KindDeclined
        };

    private static string Wire(MessagePolicy policy) =>
        policy == MessagePolicy.FriendsOnly ? "FRIENDS_ONLY" : "EVERYONE";

    private static Guid? ParseOptional(string? value) =>
        Guid.TryParse(value, out var id) ? id : null;

    private const string StatusSent = "SENT";
    private const string StatusDelivered = "DELIVERED";
    private const string StatusRead = "READ";
    private const string BlockedReasonBlocked = "BLOCKED";
    private const string BlockedReasonNotFriends = "NOT_FRIENDS";
    private const string BlockedReasonDeclined = "DECLINED";
    private const string BlockedReasonAwaiting = "AWAITING_ACCEPT";

    private const string KindDirect = "DIRECT";
    private const string KindRequest = "REQUEST";
    private const string KindDeclined = "REQUEST_DECLINED";
}
