using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Giftbox.Application.MediaAssets;
using Giftbox.Application.Notifications;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;
using Microsoft.Extensions.Logging;

namespace Giftbox.Application.Posts;

/// <summary>
/// Publishing, reading, liking and deleting Posts.
/// </summary>
/// <remarks>
/// Two rules live here rather than on the client, because a rule the client
/// owns is a rule an attacker owns: every photo must be the one shape a Post
/// is stored in, and one account may publish only so many in a day.
/// </remarks>
public sealed class PostService(
    IPostRepository posts,
    IMediaRepository media,
    IUserRepository users,
    IUserBlockRepository blocks,
    IReportRepository reports,
    NotificationService notifications,
    IUnitOfWork unitOfWork,
    ILogger<PostService> logger)
{
    private const int PageSize = 24;

    public async Task<PostResponse> CreateAsync(
        Guid userId,
        CreatePostRequest request,
        CancellationToken ct)
    {
        _ = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.Unauthorized(ErrorCodes.Unauthorized);

        if (request.MediaIds.Count is < Post.MinMedia or > Post.MaxMedia)
        {
            throw AppException.BadRequest(ErrorCodes.PostMediaCount);
        }

        var caption = request.Caption?.Trim();
        if (caption is { Length: > Post.MaxCaptionLength })
        {
            throw AppException.BadRequest(ErrorCodes.PostCaptionTooLong);
        }

        // Counted in the database, so the limit survives a reinstall, a second
        // device, and a client that simply does not ask.
        var since = DateTimeOffset.UtcNow - Post.DailyWindow;
        if (await posts.CountSinceAsync(userId, since, ct) >= Post.DailyLimit)
        {
            throw AppException.TooManyRequests(ErrorCodes.PostDailyLimit);
        }

        var mediaIds = new List<Guid>();
        foreach (var raw in request.MediaIds)
        {
            if (!Guid.TryParse(raw, out var id))
            {
                throw AppException.BadRequest(ErrorCodes.MediaNotFound);
            }

            // The same photo twice is a broken carousel, and it would make the
            // page dots lie about how many there are.
            if (mediaIds.Contains(id))
            {
                throw AppException.BadRequest(ErrorCodes.PostMediaCount);
            }

            var item = await media.FindAsync(id, ct);
            // Must exist, be confirmed, be a Post photo, and belong to the
            // caller — otherwise anyone could publish anyone else's image.
            if (item is null
                || !item.IsUsable
                || item.OwnerId != userId
                || item.Type != MediaType.Post)
            {
                throw AppException.BadRequest(ErrorCodes.MediaNotFound);
            }

            if (!Post.HasExpectedShape(item.Width, item.Height))
            {
                throw AppException.BadRequest(ErrorCodes.PostAspectInvalid);
            }

            mediaIds.Add(id);
        }

        var post = new Post
        {
            AuthorId = userId,
            Caption = string.IsNullOrWhiteSpace(caption) ? null : caption
        };

        for (var i = 0; i < mediaIds.Count; i++)
        {
            post.Media.Add(new PostMedia { MediaId = mediaIds[i], Position = i });
        }

        await posts.AddAsync(post, ct);
        await unitOfWork.SaveChangesAsync(ct);

        logger.LogInformation(
            "Post {PostId} published by {UserId} with {Count} photos",
            post.Id,
            userId,
            mediaIds.Count);

        var created = await posts.FindAsync(post.Id, userId, ct);
        return Map(created!, userId);
    }

    /// <summary>One person's wall, newest first.</summary>
    public async Task<PostListResponse> ByAuthorAsync(
        Guid viewerId,
        Guid authorId,
        string? cursor,
        CancellationToken ct)
    {
        if (viewerId != authorId
            && await blocks.ExistsBetweenAsync(viewerId, authorId, ct))
        {
            // The same answer an empty wall gives. Confirming that there is
            // content behind a block is still telling them about it.
            return new PostListResponse([], null);
        }

        Guid? before = Guid.TryParse(cursor, out var parsed) ? parsed : null;

        // Nothing the viewer has reported: having flagged something, seeing it
        // again is the one outcome they did not want.
        IReadOnlyList<Guid> reported = viewerId == authorId
            ? []
            : await reports.TargetIdsAsync(viewerId, ReportTargetType.Post, ct);

        var rows = await posts.ByAuthorAsync(
            authorId,
            viewerId,
            before,
            PageSize + 1,
            reported,
            ct);

        var hasMore = rows.Count > PageSize;
        var page = hasMore ? rows.Take(PageSize).ToList() : rows.ToList();

        return new PostListResponse(
            page.Select(r => Map(r, viewerId)).ToList(),
            hasMore ? page[^1].Post.Id.ToString() : null);
    }

    public async Task<PostResponse> GetAsync(Guid viewerId, Guid id, CancellationToken ct) =>
        Map(await LoadVisibleAsync(viewerId, id, ct), viewerId);

    /// <summary>
    /// Likes or unlikes, and answers with the state that resulted.
    /// </summary>
    /// <remarks>
    /// The caller states the state it wants rather than asking for a toggle,
    /// so a double tap that arrives twice cannot land as a like followed by an
    /// unlike, and the same photo cannot be liked twice by one person.
    /// </remarks>
    public async Task<PostLikeResponse> SetLikeAsync(
        Guid userId,
        Guid id,
        bool liked,
        CancellationToken ct)
    {
        var row = await LoadVisibleAsync(userId, id, ct);
        var count = await posts.SetLikeAsync(id, userId, liked, ct);

        // Only on the way in. Taking a like back does not withdraw the fact
        // that it was given, and re-giving it does not ring the phone twice —
        // the notification layer keeps one per person per Post.
        if (liked)
        {
            await notifications.RaiseAsync(
                row.Post.AuthorId,
                userId,
                NotificationType.PostLiked,
                row.Post.Id,
                ct);
        }

        return new PostLikeResponse(row.Post.Id.ToString(), count, liked);
    }

    public async Task DeleteAsync(Guid userId, Guid id, CancellationToken ct)
    {
        var row = await posts.FindAsync(id, userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.PostNotFound);

        // Not found rather than forbidden: whose Post it is, is not something
        // a stranger needs confirmed.
        if (row.Post.AuthorId != userId)
        {
            throw AppException.NotFound(ErrorCodes.PostNotFound);
        }

        // Marked, not erased. The photos are freed by the media worker, and a
        // report filed against this Post must still have something to point at
        // when a moderator reads it.
        await posts.SetStatusAsync(id, PostStatus.Removed, ct);

        logger.LogInformation("Post {PostId} deleted by {UserId}", id, userId);
    }

    /// <summary>How many Posts an account shows on its profile.</summary>
    public Task<int> CountForAsync(Guid authorId, CancellationToken ct) =>
        posts.CountByAuthorAsync(authorId, ct);

    public Task<IReadOnlyDictionary<Guid, int>> CountForAsync(
        IReadOnlyCollection<Guid> authorIds,
        CancellationToken ct) =>
        posts.CountByAuthorsAsync(authorIds, ct);

    private async Task<PostRow> LoadVisibleAsync(
        Guid viewerId,
        Guid id,
        CancellationToken ct)
    {
        var row = await posts.FindAsync(id, viewerId, ct)
            ?? throw AppException.NotFound(ErrorCodes.PostNotFound);

        // A hidden or deleted Post is gone for its author too. Leaving it
        // readable to them would make a takedown look like a display bug
        // rather than a decision.
        if (!row.Post.IsVisible)
        {
            throw AppException.NotFound(ErrorCodes.PostNotFound);
        }

        if (row.Post.AuthorId != viewerId
            && await blocks.ExistsBetweenAsync(viewerId, row.Post.AuthorId, ct))
        {
            throw AppException.NotFound(ErrorCodes.PostNotFound);
        }

        return row;
    }

    private static PostResponse Map(PostRow row, Guid viewerId)
    {
        var post = row.Post;

        return new PostResponse(
            post.Id.ToString(),
            new PostAuthorResponse(
                post.AuthorId.ToString(),
                post.Author?.Username ?? string.Empty,
                post.Author?.DisplayName,
                MediaMapper.ToResponse(post.Author),
                IsPremium: post.Author?.IsPremium ?? false),
            post.Caption,
            post.CreatedAt,
            post.Media
                .OrderBy(m => m.Position)
                .Select(m => MediaMapper.ToResponse(m.Media))
                .Where(m => m is not null)
                .Select(m => m!)
                .ToList(),
            row.LikeCount,
            row.LikedByMe,
            post.AuthorId == viewerId);
    }
}
