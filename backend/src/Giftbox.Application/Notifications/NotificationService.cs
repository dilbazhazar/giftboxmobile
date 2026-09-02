using Giftbox.Application.Abstractions;
using Giftbox.Application.MediaAssets;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;
using Microsoft.Extensions.Logging;

namespace Giftbox.Application.Notifications;

/// <summary>
/// Recording what happened to someone, and reading it back as a list.
/// </summary>
/// <remarks>
/// Writing is deliberately quiet: <see cref="RaiseAsync"/> never throws into
/// the operation that triggered it. A like that succeeded must not be undone
/// because telling the author about it failed, and a friend request must not
/// be refused because a push could not be sent.
/// </remarks>
public sealed class NotificationService(
    INotificationRepository notifications,
    IUserBlockRepository blocks,
    IPostRepository posts,
    IChatNotifier realtime,
    IPushSender push,
    IUnitOfWork unitOfWork,
    ILogger<NotificationService> logger)
{
    private const int PageSize = 30;

    /// <summary>How many faces a collapsed line shows before it starts counting.</summary>
    private const int FacesShown = 2;

    /// <summary>
    /// Records something worth telling <paramref name="recipientId"/> about.
    /// </summary>
    public async Task RaiseAsync(
        Guid recipientId,
        Guid actorId,
        NotificationType type,
        Guid? targetId,
        CancellationToken ct,
        string? detail = null)
    {
        try
        {
            // Nobody is told about their own actions, and nobody hears from
            // someone they are separated from.
            if (recipientId == actorId) return;
            if (await blocks.ExistsBetweenAsync(recipientId, actorId, ct)) return;

            // One row per person per thing. Liking, unliking and liking again
            // is one like as far as the author is concerned; without this it
            // is a way to ring somebody's phone all afternoon.
            if (await notifications.ExistsAsync(recipientId, actorId, type, targetId, ct))
            {
                return;
            }

            await notifications.AddAsync(
                new Notification
                {
                    RecipientId = recipientId,
                    ActorId = actorId,
                    Type = type,
                    TargetId = targetId
                },
                ct);
            await unitOfWork.SaveChangesAsync(ct);

            // The socket carries the fact that something arrived, never the
            // thing itself: the list is read from the API, which is the only
            // place that knows how the lines collapse.
            await realtime.NotificationAsync(recipientId, ct);
            await push.SendAsync(recipientId, type, actorId, targetId, ct, detail);
        }
        catch (Exception e)
        {
            // Never the reason an action fails. The like happened; the telling
            // is what went wrong, and that is ours to notice, not the user's.
            logger.LogError(
                e,
                "Could not raise {Type} for {Recipient} from {Actor}",
                type,
                recipientId,
                actorId);
        }
    }

    /// <summary>Withdraws a pending line once it has been answered.</summary>
    /// <remarks>
    /// A friend request that was accepted is no longer something to decide, so
    /// it stops being shown. A like is not withdrawn when it is taken back —
    /// it still happened, and quietly deleting history is worse than a line
    /// that is slightly out of date.
    /// </remarks>
    public async Task WithdrawAsync(
        Guid recipientId,
        Guid actorId,
        NotificationType type,
        CancellationToken ct)
    {
        try
        {
            await notifications.RemoveAsync(recipientId, actorId, type, ct);
            await realtime.NotificationAsync(recipientId, ct);
        }
        catch (Exception e)
        {
            logger.LogError(e, "Could not withdraw {Type} for {Recipient}", type, recipientId);
        }
    }

    public async Task<NotificationListResponse> ListAsync(
        Guid userId,
        string? cursor,
        CancellationToken ct)
    {
        Guid? before = Guid.TryParse(cursor, out var parsed) ? parsed : null;

        // Read wider than a page, because collapsing several events into one
        // line means a page of rows is fewer than a page of lines.
        var rows = await notifications.ForRecipientAsync(
            userId,
            before,
            PageSize * 4,
            ct);

        var lines = Collapse(rows);
        var hasMore = lines.Count > PageSize;
        var page = hasMore ? lines.Take(PageSize).ToList() : lines;

        var previews = await PreviewsAsync(page, ct);

        return new NotificationListResponse(
            page.Select(line => Map(line, previews)).ToList(),
            hasMore ? page[^1].Newest.Id.ToString() : null,
            await notifications.UnreadCountAsync(userId, ct));
    }

    /// <summary>Marks everything currently in the list as read.</summary>
    public async Task<int> MarkAllReadAsync(Guid userId, CancellationToken ct)
    {
        var count = await notifications.MarkAllReadAsync(userId, ct);
        if (count > 0) await realtime.NotificationAsync(userId, ct);
        return count;
    }

    public Task<int> UnreadCountAsync(Guid userId, CancellationToken ct) =>
        notifications.UnreadCountAsync(userId, ct);

    /// <summary>
    /// Groups events that are one thing to the reader.
    /// </summary>
    /// <remarks>
    /// Likes on the same Post collapse; everything else stands alone. Ordering
    /// follows the newest event in each group, so a photo that was liked again
    /// this morning comes back to the top rather than staying where its first
    /// like left it.
    /// </remarks>
    private static List<NotificationLine> Collapse(IReadOnlyList<Notification> rows)
    {
        var lines = new List<NotificationLine>();
        var byTarget = new Dictionary<(NotificationType, Guid), NotificationLine>();

        foreach (var row in rows)
        {
            var collapses = row.Type == NotificationType.PostLiked && row.TargetId is not null;

            if (!collapses)
            {
                lines.Add(new NotificationLine(row, [row]));
                continue;
            }

            var key = (row.Type, row.TargetId!.Value);
            if (byTarget.TryGetValue(key, out var existing))
            {
                existing.Events.Add(row);
                continue;
            }

            var line = new NotificationLine(row, [row]);
            byTarget[key] = line;
            lines.Add(line);
        }

        return lines;
    }

    /// <summary>The thumbnail shown on the right of a line, where there is one.</summary>
    private async Task<Dictionary<Guid, MediaResponse?>> PreviewsAsync(
        List<NotificationLine> lines,
        CancellationToken ct)
    {
        var postIds = lines
            .Where(l => l.Newest.Type == NotificationType.PostLiked)
            .Select(l => l.Newest.TargetId)
            .OfType<Guid>()
            .Distinct()
            .ToList();

        var previews = new Dictionary<Guid, MediaResponse?>();
        foreach (var id in postIds)
        {
            // Guid.Empty as the viewer: this is the author's own Post and the
            // like state of a stranger is not being asked for.
            var post = await posts.FindAsync(id, Guid.Empty, ct);
            var cover = post?.Post.Media.OrderBy(m => m.Position).FirstOrDefault();
            previews[id] = MediaMapper.ToResponse(cover?.Media);
        }

        return previews;
    }

    private static NotificationResponse Map(
        NotificationLine line,
        IReadOnlyDictionary<Guid, MediaResponse?> previews)
    {
        var newest = line.Newest;

        // Newest faces first, and one face per person however many times they
        // appear — a person who liked two of your photos is still one person.
        var actors = line.Events
            .OrderByDescending(e => e.CreatedAt)
            .Select(e => e.Actor)
            .OfType<User>()
            .DistinctBy(a => a.Id)
            .ToList();

        return new NotificationResponse(
            newest.Id.ToString(),
            newest.Type.ToString().ToUpperInvariant(),
            actors
                .Take(FacesShown)
                .Select(a => new NotificationActorResponse(
                    a.Id.ToString(),
                    a.Username,
                    a.DisplayName,
                    MediaMapper.ToResponse(a),
                    IsPremium: a.IsPremium))
                .ToList(),
            actors.Count,
            newest.TargetId?.ToString(),
            newest.TargetId is { } target ? previews.GetValueOrDefault(target) : null,
            newest.CreatedAt,
            // One unread event makes the whole line unread: the reader has not
            // seen all of it.
            line.Events.Any(e => e.IsUnread));
    }

    private sealed record NotificationLine(
        Notification Newest,
        List<Notification> Events);
}
