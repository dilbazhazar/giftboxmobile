using Giftbox.Application.Abstractions;
using Giftbox.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace Giftbox.Infrastructure.Persistence;

public sealed class ConversationRepository(GiftboxDbContext db) : IConversationRepository
{
    public Task<Conversation?> FindAsync(Guid id, CancellationToken ct) =>
        WithPeers().FirstOrDefaultAsync(c => c.Id == id, ct);

    public Task<Conversation?> FindBetweenAsync(
        Guid userId,
        Guid otherId,
        CancellationToken ct)
    {
        var (a, b) = Conversation.Pair(userId, otherId);
        return WithPeers().FirstOrDefaultAsync(c => c.UserAId == a && c.UserBId == b, ct);
    }

    public async Task<IReadOnlyList<Conversation>> InboxAsync(
        Guid userId,
        int limit,
        DateTimeOffset? before,
        CancellationToken ct)
    {
        var query = WithPeers()
            .AsNoTracking()
            .Where(c => c.UserAId == userId || c.UserBId == userId)
            // Direct threads, plus the ones this user started themselves: from
            // the sender's side a request they sent is simply a conversation.
            .Where(c => c.State == ConversationState.Direct ||
                        c.InitiatedById == userId)
            // A thread with nothing in it is not a conversation. Opening one
            // by tapping "message" must not put a blank row in the inbox
            // before a word has been written.
            .Where(c => db.Messages.Any(m =>
                m.ConversationId == c.Id &&
                (c.UserAId == userId
                    ? c.UserAClearedAt == null || m.CreatedAt > c.UserAClearedAt
                    : c.UserBClearedAt == null || m.CreatedAt > c.UserBClearedAt)));

        // Paged by last activity, which is also the sort order — an offset
        // would skip threads as new messages reshuffle the list mid-scroll.
        if (before is { } cursor)
        {
            query = query.Where(c => c.LastMessageAt < cursor);
        }

        return await query
            .OrderByDescending(c => c.LastMessageAt)
            .Take(limit)
            .ToListAsync(ct);
    }

    public async Task<IReadOnlyList<Conversation>> RequestsAsync(
        Guid userId,
        CancellationToken ct) =>
        await WithPeers()
            .AsNoTracking()
            .Where(c => c.State == ConversationState.Request)
            .Where(c => c.UserAId == userId || c.UserBId == userId)
            .Where(c => c.InitiatedById != userId)
            .OrderByDescending(c => c.LastMessageAt)
            .Take(100)
            .ToListAsync(ct);

    public async Task<Dictionary<Guid, int>> UnreadCountsAsync(
        Guid userId,
        IReadOnlyList<Guid> conversationIds,
        CancellationToken ct)
    {
        if (conversationIds.Count == 0) return [];

        // Grouped in the database. Counting per thread in application code
        // would be one query per row of the inbox.
        var rows = await db.Messages
            .AsNoTracking()
            .Where(m => conversationIds.Contains(m.ConversationId))
            .Where(m => m.SenderId != userId && m.DeletedAt == null)
            .Where(m => m.Conversation!.UserAId == userId
                ? m.Conversation.UserALastReadAt == null ||
                  m.CreatedAt > m.Conversation.UserALastReadAt
                : m.Conversation!.UserBLastReadAt == null ||
                  m.CreatedAt > m.Conversation.UserBLastReadAt)
            .GroupBy(m => m.ConversationId)
            .Select(g => new { ConversationId = g.Key, Count = g.Count() })
            .ToListAsync(ct);

        return rows.ToDictionary(r => r.ConversationId, r => r.Count);
    }

    public async Task<Dictionary<Guid, Message>> LatestMessagesAsync(
        IReadOnlyList<Guid> conversationIds,
        CancellationToken ct)
    {
        if (conversationIds.Count == 0) return [];

        // One lateral join rather than N queries: Postgres picks the newest
        // row per thread using the same index the history page walks.
        var rows = await db.Messages
            .AsNoTracking()
            .Where(m => conversationIds.Contains(m.ConversationId))
            .Where(m => m.DeletedAt == null)
            .GroupBy(m => m.ConversationId)
            .Select(g => g.OrderByDescending(m => m.Id).First())
            .ToListAsync(ct);

        return rows.ToDictionary(m => m.ConversationId);
    }

    public async Task MarkDeliveredAsync(
        Guid userId,
        IReadOnlyList<Guid> conversationIds,
        DateTimeOffset at,
        CancellationToken ct)
    {
        if (conversationIds.Count == 0) return;

        // Two statements because the column depends on which side of the pair
        // the caller is, and one expression cannot set two different columns.
        await db.Conversations
            .Where(c => conversationIds.Contains(c.Id) && c.UserAId == userId)
            .ExecuteUpdateAsync(
                s => s.SetProperty(c => c.UserADeliveredAt, at),
                ct);

        await db.Conversations
            .Where(c => conversationIds.Contains(c.Id) && c.UserBId == userId)
            .ExecuteUpdateAsync(
                s => s.SetProperty(c => c.UserBDeliveredAt, at),
                ct);
    }

    public async Task<IReadOnlyList<Conversation>> RefusedAsync(
        Guid userId,
        CancellationToken ct) =>
        await WithPeers()
            .AsNoTracking()
            .Where(c => c.State == ConversationState.Declined)
            .Where(c => c.UserAId == userId || c.UserBId == userId)
            // Refused *by* this person: the refusal points at the initiator,
            // so the caller is the refuser exactly when they did not initiate.
            .Where(c => c.InitiatedById != userId)
            .OrderByDescending(c => c.LastMessageAt)
            .Take(100)
            .ToListAsync(ct);

    public async Task<IReadOnlyList<Guid>> PeerIdsAsync(
        Guid userId,
        CancellationToken ct) =>
        await db.Conversations
            .Where(c => (c.UserAId == userId || c.UserBId == userId)
                && c.State != ConversationState.Declined)
            .Select(c => c.UserAId == userId ? c.UserBId : c.UserAId)
            .ToListAsync(ct);

    public Task<bool> HasMessagesAsync(Guid conversationId, CancellationToken ct) =>
        db.Messages.AnyAsync(
            m => m.ConversationId == conversationId && m.DeletedAt == null,
            ct);

    public async Task AddAsync(Conversation conversation, CancellationToken ct) =>
        await db.Conversations.AddAsync(conversation, ct);

    private IQueryable<Conversation> WithPeers() =>
        db.Conversations
            .Include(c => c.UserA).ThenInclude(u => u!.Avatar)
            .Include(c => c.UserB).ThenInclude(u => u!.Avatar);
}

public sealed class MessageRepository(GiftboxDbContext db) : IMessageRepository
{
    public async Task<IReadOnlyList<Guid>> PeersWrittenToAsync(
        Guid userId,
        DateTimeOffset from,
        DateTimeOffset to,
        CancellationToken ct)
    {
        // The bounds arrive carrying Turkey's offset, because that is the
        // whole point of them — the day turns at midnight there. Npgsql will
        // not write anything but UTC into a timestamptz, so they are converted
        // here rather than at the four call sites that would each have to
        // remember. Same instant either way; only the spelling changes.
        var fromUtc = from.ToUniversalTime();
        var toUtc = to.ToUniversalTime();

        return await db.Messages
            .Where(m => m.SenderId == userId
                && m.CreatedAt >= fromUtc
                && m.CreatedAt < toUtc)
            .Select(m => m.Conversation!.UserAId == userId
                ? m.Conversation.UserBId
                : m.Conversation.UserAId)
            .Distinct()
            .ToListAsync(ct);
    }

    public Task<Message?> FindAsync(Guid id, CancellationToken ct) =>
        db.Messages
            .Include(m => m.Media)
            .Include(m => m.Reactions)
            .FirstOrDefaultAsync(m => m.Id == id, ct);

    public Task<MessageReaction?> FindReactionAsync(
        Guid messageId,
        Guid userId,
        CancellationToken ct) =>
        db.MessageReactions.FirstOrDefaultAsync(
            r => r.MessageId == messageId && r.UserId == userId,
            ct);

    public async Task AddReactionAsync(
        MessageReaction reaction,
        CancellationToken ct) =>
        await db.MessageReactions.AddAsync(reaction, ct);

    public void RemoveReaction(MessageReaction reaction) =>
        db.MessageReactions.Remove(reaction);

    public Task<Message?> FindByClientIdAsync(
        Guid conversationId,
        Guid senderId,
        string clientMessageId,
        CancellationToken ct) =>
        db.Messages
            .Include(m => m.Media)
            .Include(m => m.ReplyTo)
            .FirstOrDefaultAsync(
                m => m.ConversationId == conversationId &&
                     m.SenderId == senderId &&
                     m.ClientMessageId == clientMessageId,
                ct);

    public async Task<IReadOnlyList<Message>> HistoryAsync(
        Guid conversationId,
        int limit,
        Guid? before,
        DateTimeOffset? since,
        CancellationToken ct)
    {
        var query = db.Messages
            .AsNoTracking()
            .Include(m => m.Media)
            .Include(m => m.ReplyTo)
            .Include(m => m.Reactions)
            .Where(m => m.ConversationId == conversationId && m.DeletedAt == null);

        if (since is { } cleared)
        {
            query = query.Where(m => m.CreatedAt > cleared);
        }

        // Version 7 ids sort by time, so the id alone is a stable cursor into
        // the past even for messages written in the same millisecond.
        if (before is { } cursor)
        {
            query = query.Where(m => m.Id.CompareTo(cursor) < 0);
        }

        return await query
            .OrderByDescending(m => m.Id)
            .Take(limit)
            .ToListAsync(ct);
    }

    public async Task AddAsync(Message message, CancellationToken ct) =>
        await db.Messages.AddAsync(message, ct);
}
