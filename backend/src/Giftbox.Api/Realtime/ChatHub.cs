using System.Collections.Concurrent;
using System.Security.Claims;
using Giftbox.Application.Abstractions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;

namespace Giftbox.Api.Realtime;

/// <summary>
/// The realtime channel.
/// </summary>
/// <remarks>
/// Delivery only. Sending, accepting and reading all stay on REST, and the hub
/// carries the result outwards — because a socket is the one part of this that
/// is allowed to be missing. A phone in a lift must still be able to send a
/// message and have it arrive; if writes went over the socket, every write
/// would inherit the socket's reliability.
/// <para>
/// Typing is the exception: it is worthless once late, has nothing to persist,
/// and losing it costs nothing. That is exactly the kind of thing a socket is
/// for.
/// </para>
/// </remarks>
[Authorize]
public sealed class ChatHub(
    IPresenceTracker presence,
    IUserRepository users,
    IFriendshipRepository friendships,
    IConversationRepository conversations) : Hub
{
    public override async Task OnConnectedAsync()
    {
        var userId = UserId;
        if (userId is null)
        {
            Context.Abort();
            return;
        }

        // One group per person, not per conversation: someone with two hundred
        // threads would otherwise join two hundred groups on every reconnect.
        await Groups.AddToGroupAsync(Context.ConnectionId, Group(userId.Value));

        // Presence is a trade. Someone who has turned it off is not announced
        // and is not told about anyone else — read once here rather than on
        // every event.
        var account = await users.FindByIdAsync(userId.Value, Context.ConnectionAborted);
        var shares = account?.SharesPresence ?? true;

        // Everyone this person's presence concerns, in either direction. One
        // pair of queries per connect; the tracker holds the answer for the
        // life of the socket.
        var circle = new HashSet<Guid>(
            await friendships.FriendIdsAsync(userId.Value, Context.ConnectionAborted));
        circle.UnionWith(
            await conversations.PeerIdsAsync(userId.Value, Context.ConnectionAborted));

        await presence.ConnectedAsync(
            userId.Value,
            Context.ConnectionId,
            shares,
            circle);

        if (shares)
        {
            // Who is already online. Without this a client only ever learns
            // about people who connect *after* it does, so everyone who was
            // already there reads as offline until they reconnect.
            foreach (var online in presence.Online(userId.Value))
            {
                if (online == userId.Value) continue;
                await Clients.Caller.SendAsync(
                    ChatEvents.Presence,
                    new { userId = online.ToString(), isOnline = true });
            }
        }

        await base.OnConnectedAsync();
    }

    public override async Task OnDisconnectedAsync(Exception? exception)
    {
        if (UserId is { } userId)
        {
            await presence.DisconnectedAsync(userId, Context.ConnectionId);
        }

        await base.OnDisconnectedAsync(exception);
    }

    /// <summary>
    /// Tells the other side that the caller is typing.
    /// </summary>
    /// <remarks>
    /// The recipient id comes from the caller, so this is the one place a
    /// client could aim an event at a stranger. It carries no content and no
    /// claim beyond "someone is typing", and the receiving client only renders
    /// it inside a thread it already has open — so the worst a forged call
    /// achieves is a flicker in a conversation the two already share.
    /// </remarks>
    public async Task Typing(string conversationId, string recipientId, bool isTyping)
    {
        if (UserId is not { } userId) return;
        if (!Guid.TryParse(recipientId, out var target)) return;

        await Clients.Group(Group(target)).SendAsync(
            ChatEvents.Typing,
            new
            {
                conversationId,
                userId = userId.ToString(),
                isTyping
            });
    }

    internal static string Group(Guid userId) => $"user:{userId}";

    private Guid? UserId =>
        Guid.TryParse(Context.User?.FindFirstValue("sub"), out var id) ? id : null;
}

/// <summary>Names of the events the client subscribes to.</summary>
public static class ChatEvents
{
    public const string Message = "message";
    public const string Read = "read";
    public const string Delivered = "delivered";
    public const string Conversation = "conversation";
    public const string Friendship = "friendship";
    public const string Typing = "typing";
    public const string Presence = "presence";
    public const string Notification = "notification";
}

/// <summary>
/// Who is currently connected.
/// </summary>
/// <remarks>
/// Held in memory, which is correct for the single API instance this runs on
/// today. The moment a second instance exists this becomes half an answer and
/// has to move to the Redis that is already alongside — hence the interface.
/// </remarks>
public interface IPresenceTracker
{
    /// <param name="shares">
    /// Whether this person's status may be announced. Someone who has turned
    /// the indicator off still needs tracking — messages are delivered to
    /// live connections either way — they are simply never broadcast.
    /// </param>
    /// <param name="circle">
    /// The only people this person's presence concerns, in either direction:
    /// their friends and anyone they have a thread with. Presence used to go
    /// to everybody, which meant a fresh socket was handed the id of every
    /// live account — and an id is all /people/{id} needs to become a profile.
    /// Enumeration of the active user base, for the price of connecting.
    /// </param>
    Task ConnectedAsync(
        Guid userId,
        string connectionId,
        bool shares,
        IReadOnlyCollection<Guid> circle);

    Task DisconnectedAsync(Guid userId, string connectionId);

    /// <summary>Whether a live connection exists. Delivery, not presence.</summary>
    bool IsOnline(Guid userId);

    /// <summary>Who <paramref name="forUser"/> may be shown as online.</summary>
    IReadOnlyCollection<Guid> Online(Guid forUser);
}

public sealed class InMemoryPresenceTracker(IHubContext<ChatHub> hub) : IPresenceTracker
{
    // A person may hold several connections at once — phone and tablet, or a
    // reconnect that overlaps the old socket — so presence is a count, not a
    // flag. Dropping one connection must not report them offline.
    private readonly ConcurrentDictionary<Guid, HashSet<string>> _connections = new();

    /// <summary>Who is willing to be seen. A subset of <c>_connections</c>.</summary>
    private readonly ConcurrentDictionary<Guid, bool> _sharing = new();

    /// <summary>
    /// Who each connected person is entitled to hear about.
    /// </summary>
    /// <remarks>
    /// Read once per connect rather than per event, which is what made
    /// scoping look expensive when this was first written. It goes stale for
    /// the length of a session: somebody who becomes a friend mid-session
    /// reads as offline until the next reconnect. That is the right way round
    /// — the failure is a missing dot, not a leaked id.
    /// </remarks>
    private readonly ConcurrentDictionary<Guid, HashSet<Guid>> _circles = new();

    public async Task ConnectedAsync(
        Guid userId,
        string connectionId,
        bool shares,
        IReadOnlyCollection<Guid> circle)
    {
        var first = false;
        _circles[userId] = [.. circle];

        _connections.AddOrUpdate(
            userId,
            _ =>
            {
                first = true;
                return [connectionId];
            },
            (_, existing) =>
            {
                lock (existing) existing.Add(connectionId);
                return existing;
            });

        if (shares) _sharing[userId] = true; else _sharing.TryRemove(userId, out _);

        if (first && shares) await BroadcastAsync(userId, isOnline: true);
    }

    public async Task DisconnectedAsync(Guid userId, string connectionId)
    {
        if (!_connections.TryGetValue(userId, out var existing)) return;

        bool empty;
        lock (existing)
        {
            existing.Remove(connectionId);
            empty = existing.Count == 0;
        }

        if (!empty) return;

        _connections.TryRemove(userId, out _);
        _circles.TryRemove(userId, out _);

        // Only announce the departure of someone whose arrival was announced.
        if (_sharing.TryRemove(userId, out _))
        {
            await BroadcastAsync(userId, isOnline: false);
        }
    }

    public bool IsOnline(Guid userId) => _connections.ContainsKey(userId);

    public IReadOnlyCollection<Guid> Online(Guid forUser)
    {
        if (!_circles.TryGetValue(forUser, out var circle)) return [];
        return _sharing.Keys.Where(circle.Contains).ToList();
    }

    /// <summary>
    /// Announces a presence change to everyone entitled to hear it.
    /// </summary>
    /// <remarks>
    /// Addressed to connections rather than to <c>Clients.All</c>, because the
    /// setting is a trade: someone who has switched their own indicator off
    /// does not get told about anybody else's. Sending to everyone and letting
    /// clients filter would leave the answer sitting on the wire, where a
    /// setting is not a setting.
    /// <para>
    /// And only to people who know this person. The first version sent to
    /// everybody on the grounds that an id and a boolean are harmless to
    /// somebody who does not recognise them — which was true of the event and
    /// false of the id. Every one was a live account, and a live account id is
    /// a profile. The circle is read once per connect, so scoping costs a
    /// lookup on connect rather than a query per event.
    /// </para>
    /// </remarks>
    private Task BroadcastAsync(Guid userId, bool isOnline)
    {
        var audience = new List<string>();

        foreach (var listener in _sharing.Keys)
        {
            // Nobody needs telling about themselves.
            if (listener == userId) continue;
            // And nobody needs telling about a stranger.
            if (!_circles.TryGetValue(listener, out var circle)) continue;
            if (!circle.Contains(userId)) continue;
            if (!_connections.TryGetValue(listener, out var sockets)) continue;
            lock (sockets) audience.AddRange(sockets);
        }

        if (audience.Count == 0) return Task.CompletedTask;

        return hub.Clients.Clients(audience).SendAsync(
            ChatEvents.Presence,
            new { userId = userId.ToString(), isOnline });
    }
}

/// <summary>Pushes what REST just wrote out to whoever is listening.</summary>
public sealed class SignalRChatNotifier(
    IHubContext<ChatHub> hub,
    IPresenceTracker presence) : IChatNotifier
{
    public async Task<bool> MessageAsync(
        Guid userId,
        object message,
        CancellationToken ct)
    {
        await hub.Clients.Group(ChatHub.Group(userId))
            .SendAsync(ChatEvents.Message, message, ct);

        // SignalR does not report who a group send reached, so delivery is
        // answered by the same tracker that answers presence: a person with a
        // live connection just received it.
        return presence.IsOnline(userId);
    }

    public Task ReadAsync(
        Guid userId,
        string conversationId,
        DateTimeOffset until,
        CancellationToken ct) =>
        hub.Clients.Group(ChatHub.Group(userId)).SendAsync(
            ChatEvents.Read,
            new { conversationId, until },
            ct);

    public Task DeliveredAsync(
        Guid userId,
        string conversationId,
        DateTimeOffset until,
        CancellationToken ct) =>
        hub.Clients.Group(ChatHub.Group(userId)).SendAsync(
            ChatEvents.Delivered,
            new { conversationId, until },
            ct);

    public Task NotificationAsync(Guid userId, CancellationToken ct) =>
        hub.Clients.Group(ChatHub.Group(userId)).SendAsync(
            ChatEvents.Notification,
            // Nothing but the fact that there is something new. The list is
            // read from the API, which is the only place that knows how
            // several events collapse into one line.
            new { },
            ct);

    public Task ConversationChangedAsync(
        Guid userId,
        string conversationId,
        CancellationToken ct) =>
        hub.Clients.Group(ChatHub.Group(userId)).SendAsync(
            ChatEvents.Conversation,
            new { conversationId },
            ct);

    public Task FriendshipChangedAsync(Guid userId, CancellationToken ct) =>
        hub.Clients.Group(ChatHub.Group(userId)).SendAsync(
            ChatEvents.Friendship,
            new { },
            ct);
}
