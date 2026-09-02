using Giftbox.Application.Abstractions;
using Giftbox.Application.MediaAssets;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace Giftbox.Infrastructure.Persistence;

/// <summary>The panel's queries, in SQL.</summary>
public sealed class AdminRepository(GiftboxDbContext db)
    : IAdminRepository, IIdentityArchive
{
    public Task<AdminUser?> FindByUsernameAsync(
        string username,
        CancellationToken ct) =>
        db.AdminUsers.FirstOrDefaultAsync(
            a => a.Username == username.ToLowerInvariant(), ct);

    public async Task<AdminStatsResponse> StatsAsync(CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;
        var today = now.AddHours(-24);

        return new AdminStatsResponse(
            await db.Users.CountAsync(u => u.DeletedAt == null, ct),
            await db.RefreshTokens.Where(t => t.CreatedAt > today)
                .Select(t => t.UserId).Distinct().CountAsync(ct),
            await db.Users.CountAsync(
                u => u.Status == UserStatus.Banned && u.DeletedAt == null, ct),
            await db.Giftboxes.CountAsync(
                g => g.Status == GiftboxStatus.Active && g.ExpiresAt > now, ct),
            await db.Reports.CountAsync(r => r.Status == ReportStatus.Open, ct),
            await db.Users.CountAsync(
                u => u.IsPremium && u.DeletedAt == null, ct));
    }

    public async Task<(IReadOnlyList<User> Rows, int Total)> UsersAsync(
        string? query,
        string? filter,
        int page,
        int pageSize,
        CancellationToken ct)
    {
        var rows = db.Users.AsNoTracking().Include(u => u.Avatar).AsQueryable();

        rows = filter switch
        {
            "banned" => rows.Where(u =>
                u.Status == UserStatus.Banned && u.DeletedAt == null),
            "deleted" => rows.Where(u => u.DeletedAt != null),
            _ => rows,
        };

        if (!string.IsNullOrWhiteSpace(query))
        {
            var needle = $"%{query.Trim()}%";
            rows = rows.Where(u =>
                EF.Functions.ILike(u.Username, needle) ||
                EF.Functions.ILike(u.DisplayName, needle) ||
                EF.Functions.ILike(u.Email, needle));
        }

        var total = await rows.CountAsync(ct);
        var list = await rows
            .OrderByDescending(u => u.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync(ct);

        return (list, total);
    }

    public async Task<(int Giftboxes, int Posts, int Friends, int TimesReported)>
        UserCountersAsync(Guid userId, CancellationToken ct) =>
        (await db.Giftboxes.CountAsync(g => g.CreatorId == userId, ct),
         await db.Posts.CountAsync(p => p.AuthorId == userId, ct),
         await db.Friendships.CountAsync(
             f => f.Status == FriendshipStatus.Accepted &&
                  (f.UserAId == userId || f.UserBId == userId), ct),
         await db.Reports.CountAsync(r => r.TargetOwnerId == userId, ct));

    public async Task<(List<AdminGiftboxRow> Rows, int Total)> GiftboxesAsync(
        string? query,
        int page,
        int pageSize,
        CancellationToken ct)
    {
        var rows = db.Giftboxes
            .AsNoTracking()
            .Include(g => g.Creator)
            .Include(g => g.Media)
            .ThenInclude(m => m.Media)
            .Include(g => g.Views)
            .AsQueryable();

        if (!string.IsNullOrWhiteSpace(query))
        {
            var needle = $"%{query.Trim()}%";
            rows = rows.Where(g =>
                EF.Functions.ILike(g.City ?? "", needle) ||
                EF.Functions.ILike(g.Caption ?? "", needle) ||
                (g.Creator != null &&
                 EF.Functions.ILike(g.Creator.Username, needle)));
        }

        var total = await rows.CountAsync(ct);
        var list = await ProjectGiftboxes(rows
                .OrderByDescending(g => g.CreatedAt)
                .Skip((page - 1) * pageSize)
                .Take(pageSize))
            .ToListAsync(ct);

        return (list, total);
    }

    public async Task<(List<AdminGiftboxRow> Rows, int Total)> UserGiftboxesAsync(
        Guid userId,
        int page,
        int pageSize,
        CancellationToken ct)
    {
        var rows = db.Giftboxes.AsNoTracking().Where(g => g.CreatorId == userId);

        var total = await rows.CountAsync(ct);
        var list = await ProjectGiftboxes(rows
                .OrderByDescending(g => g.CreatedAt)
                .Skip((page - 1) * pageSize)
                .Take(pageSize))
            .ToListAsync(ct);

        return (list, total);
    }

    private static IQueryable<AdminGiftboxRow> ProjectGiftboxes(
        IQueryable<Domain.Entities.Giftbox> rows) =>
        rows.Select(g => new AdminGiftboxRow(
            g.Id.ToString(),
            g.Caption ?? "",
            g.City,
            g.Status.ToString(),
            g.Creator != null ? g.Creator.Username : "",
            g.CreatorId.ToString(),
            g.Views.Count,
            g.CreatedAt,
            g.ExpiresAt,
            g.Media
                .OrderBy(m => m.Position)
                .Select(m => m.Media != null && m.Media.StorageKey != null
                    ? "/media/" + m.Media.StorageKey
                    : null)
                .FirstOrDefault()));

    public async Task<AdminGiftboxDetailResponse?> GiftboxDetailAsync(
        Guid giftboxId,
        CancellationToken ct)
    {
        var box = await db.Giftboxes
            .AsNoTracking()
            .Include(g => g.Creator)
            .Include(g => g.Media).ThenInclude(m => m.Media)
            .Include(g => g.Views).ThenInclude(v => v.Viewer)
                .ThenInclude(u => u!.Avatar)
            .FirstOrDefaultAsync(g => g.Id == giftboxId, ct);

        if (box is null) return null;

        var row = new AdminGiftboxRow(
            box.Id.ToString(),
            box.Caption ?? "",
            box.City,
            box.Status.ToString(),
            box.Creator?.Username ?? "",
            box.CreatorId.ToString(),
            box.Views.Count,
            box.CreatedAt,
            box.ExpiresAt,
            box.Media
                .OrderBy(m => m.Position)
                .Select(m => m.Media?.StorageKey is { } key ? "/media/" + key : null)
                .FirstOrDefault(k => k != null));

        return new AdminGiftboxDetailResponse(
            row,
            box.Location.Y,
            box.Location.X,
            box.CreatorGender?.ToString(),
            box.Media
                .OrderBy(m => m.Position)
                .Select(m => m.Media?.StorageKey)
                .Where(k => k != null)
                .Select(k => "/media/" + k)
                .ToList(),
            box.Views
                .OrderByDescending(v => v.OpenedAt)
                .Select(v => new AdminGiftboxOpener(
                    v.ViewerId.ToString(),
                    v.Viewer?.Username ?? "",
                    v.Viewer?.DisplayName ?? "",
                    MediaMapper.ToResponse(v.Viewer),
                    v.OpenedAt))
                .ToList());
    }

    public async Task<(List<AdminPostRow> Rows, int Total)> UserPostsAsync(
        Guid userId,
        int page,
        int pageSize,
        CancellationToken ct)
    {
        var rows = db.Posts.AsNoTracking().Where(p => p.AuthorId == userId);

        var total = await rows.CountAsync(ct);
        var list = await ProjectPosts(rows
                .OrderByDescending(p => p.Id)
                .Skip((page - 1) * pageSize)
                .Take(pageSize))
            .ToListAsync(ct);

        return (list, total);
    }

    public Task<AdminPostRow?> PostAsync(Guid postId, CancellationToken ct) =>
        ProjectPosts(db.Posts.AsNoTracking().Where(p => p.Id == postId))
            .FirstOrDefaultAsync(ct);

    private static IQueryable<AdminPostRow> ProjectPosts(IQueryable<Post> rows) =>
        rows.Select(p => new AdminPostRow(
            p.Id.ToString(),
            p.Caption,
            p.Status.ToString(),
            p.Likes.Count,
            p.CreatedAt,
            p.Media
                .OrderBy(m => m.Position)
                .Where(m => m.Media != null && m.Media.StorageKey != null)
                .Select(m => "/media/" + m.Media!.StorageKey)
                .ToList()));

    public async Task<(List<AdminConversationRow> Rows, int Total)>
        UserConversationsAsync(
            Guid userId,
            int page,
            int pageSize,
            CancellationToken ct)
    {
        var rows = db.Conversations
            .AsNoTracking()
            .Where(c => c.UserAId == userId || c.UserBId == userId);

        var total = await rows.CountAsync(ct);

        var list = await rows
            .OrderByDescending(c => c.LastMessageAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(c => new
            {
                c.Id,
                c.State,
                c.LastMessageAt,
                OtherId = c.UserAId == userId ? c.UserBId : c.UserAId,
                MessageCount = c.Messages.Count,
                LastText = c.Messages
                    .OrderByDescending(m => m.Id)
                    .Select(m => m.Text)
                    .FirstOrDefault(),
            })
            .ToListAsync(ct);

        // Faces in a second query, so the avatar navigation is actually
        // loaded rather than silently null inside a projection.
        var otherIds = list.Select(x => x.OtherId).ToList();
        var others = await db.Users
            .AsNoTracking()
            .Include(u => u.Avatar)
            .Where(u => otherIds.Contains(u.Id))
            .ToDictionaryAsync(u => u.Id, ct);

        return (list.Select(x =>
            {
                var other = others.GetValueOrDefault(x.OtherId);
                return new AdminConversationRow(
                    x.Id.ToString(),
                    x.OtherId.ToString(),
                    other?.Username ?? "",
                    other?.DisplayName ?? "",
                    MediaMapper.ToResponse(other),
                    x.State.ToString(),
                    x.LastText,
                    x.LastMessageAt,
                    x.MessageCount);
            })
            .ToList(), total);
    }

    public async Task<(List<AdminFriendRow> Rows, int Total)> UserFriendsAsync(
        Guid userId,
        int page,
        int pageSize,
        CancellationToken ct)
    {
        var rows = db.Friendships
            .AsNoTracking()
            .Where(f => f.Status == FriendshipStatus.Accepted &&
                        (f.UserAId == userId || f.UserBId == userId));

        var total = await rows.CountAsync(ct);

        var list = await rows
            .OrderByDescending(f => f.RespondedAt ?? f.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(f => new
            {
                OtherId = f.UserAId == userId ? f.UserBId : f.UserAId,
                Since = f.RespondedAt ?? f.CreatedAt,
            })
            .ToListAsync(ct);

        // Faces in a second query, like the conversation list: an entity
        // navigation inside a projection loads without its avatar.
        var otherIds = list.Select(x => x.OtherId).ToList();
        var others = await db.Users
            .AsNoTracking()
            .Include(u => u.Avatar)
            .Where(u => otherIds.Contains(u.Id))
            .ToDictionaryAsync(u => u.Id, ct);

        return (list.Select(x =>
            {
                var other = others.GetValueOrDefault(x.OtherId);
                return new AdminFriendRow(
                    x.OtherId.ToString(),
                    other?.Username ?? "",
                    other?.DisplayName ?? "",
                    MediaMapper.ToResponse(other),
                    other?.Status.ToString() ?? "",
                    other?.DeletedAt is not null,
                    x.Since);
            })
            .ToList(), total);
    }

    public async Task<List<AdminMessageRow>?> ConversationMessagesAsync(
        Guid conversationId,
        Guid? before,
        int limit,
        CancellationToken ct)
    {
        var exists = await db.Conversations
            .AnyAsync(c => c.Id == conversationId, ct);
        if (!exists) return null;

        // No DeletedAt filter and no ClearedAt: review sees the thread as it
        // happened, with deletions marked rather than hidden.
        var query = db.Messages
            .AsNoTracking()
            .Include(m => m.Sender)
            .Include(m => m.Media)
            .Where(m => m.ConversationId == conversationId);

        if (before is { } cursor)
        {
            query = query.Where(m => m.Id.CompareTo(cursor) < 0);
        }

        var rows = await query
            .OrderByDescending(m => m.Id)
            .Take(limit)
            .ToListAsync(ct);

        return rows.Select(ToMessageRow).ToList();
    }

    public async Task<(AdminMessageRow Message, Guid ConversationId,
        List<AdminMessageRow> Context)?> MessageWithContextAsync(
            Guid messageId,
            CancellationToken ct)
    {
        var target = await db.Messages
            .AsNoTracking()
            .Include(m => m.Sender)
            .Include(m => m.Media)
            .FirstOrDefaultAsync(m => m.Id == messageId, ct);

        if (target is null) return null;

        // The thread around the reported line: ten either side, by the v7 id
        // ordering the whole history already uses.
        var beforeRows = await db.Messages
            .AsNoTracking()
            .Include(m => m.Sender)
            .Include(m => m.Media)
            .Where(m => m.ConversationId == target.ConversationId &&
                        m.Id.CompareTo(messageId) < 0)
            .OrderByDescending(m => m.Id)
            .Take(10)
            .ToListAsync(ct);

        var afterRows = await db.Messages
            .AsNoTracking()
            .Include(m => m.Sender)
            .Include(m => m.Media)
            .Where(m => m.ConversationId == target.ConversationId &&
                        m.Id.CompareTo(messageId) > 0)
            .OrderBy(m => m.Id)
            .Take(10)
            .ToListAsync(ct);

        var context = beforeRows
            .OrderBy(m => m.Id)
            .Concat([target])
            .Concat(afterRows)
            .Select(ToMessageRow)
            .ToList();

        return (ToMessageRow(target), target.ConversationId, context);
    }

    private static AdminMessageRow ToMessageRow(Message m) => new(
        m.Id.ToString(),
        m.SenderId.ToString(),
        m.Sender?.Username ?? "",
        m.Kind.ToString(),
        m.Text,
        MediaMapper.ToResponse(m.Media),
        m.DeletedAt is not null,
        m.CreatedAt);

    public Task ExpireGiftboxAsync(Guid giftboxId, CancellationToken ct) =>
        db.Database.ExecuteSqlInterpolatedAsync(
            $"""
            UPDATE giftboxes SET "Status" = 'Removed', "ExpiresAt" = now()
            WHERE "Id" = {giftboxId}
            """,
            ct);

    public async Task<(List<AdminReportRow> Rows, int Total)> ReportsAsync(
        bool openOnly,
        int page,
        int pageSize,
        CancellationToken ct)
    {
        var rows = db.Reports.AsNoTracking().Include(r => r.Reporter).AsQueryable();
        if (openOnly) rows = rows.Where(r => r.Status == ReportStatus.Open);

        var total = await rows.CountAsync(ct);

        var list = await rows
            .OrderByDescending(r => r.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(r => new
            {
                Report = r,
                Owner = db.Users
                    .Where(u => u.Id == r.TargetOwnerId)
                    .Select(u => new { u.Id, u.Username })
                    .FirstOrDefault(),
            })
            .ToListAsync(ct);

        return (list.Select(x => new AdminReportRow(
                x.Report.Id.ToString(),
                x.Report.TargetType.ToString(),
                x.Report.TargetId.ToString(),
                x.Report.Reason.ToString(),
                x.Report.Note,
                x.Report.Status.ToString(),
                x.Report.Reporter != null ? x.Report.Reporter.Username : "",
                x.Owner != null ? x.Owner.Username : null,
                x.Owner != null ? x.Owner.Id.ToString() : null,
                x.Report.CreatedAt))
            .ToList(), total);
    }

    public Task<Report?> ReportAsync(Guid reportId, CancellationToken ct) =>
        db.Reports
            .AsNoTracking()
            .Include(r => r.Reporter)
            .FirstOrDefaultAsync(r => r.Id == reportId, ct);

    public Task<string?> AdminUsernameAsync(Guid adminId, CancellationToken ct) =>
        db.AdminUsers
            .Where(a => a.Id == adminId)
            .Select(a => (string?)a.Username)
            .FirstOrDefaultAsync(ct);

    public Task ResolveReportAsync(
        Guid reportId,
        bool actionTaken,
        string? resolutionNote,
        Guid adminId,
        CancellationToken ct) =>
        db.Database.ExecuteSqlInterpolatedAsync(
            $"""
            UPDATE reports
            SET "Status" = {(actionTaken
                ? ReportStatus.ActionTaken.ToString()
                : ReportStatus.Dismissed.ToString())},
                "ResolvedAt" = now(),
                "ResolutionNote" = {resolutionNote},
                "ResolvedByAdminId" = {adminId}
            WHERE "Id" = {reportId}
            """,
            ct);

    // ---------------------------------------------------------- announcements

    public async Task AddAnnouncementAsync(
        Announcement announcement,
        CancellationToken ct) =>
        await db.Announcements.AddAsync(announcement, ct);

    public async Task<(List<AdminAnnouncementRow> Rows, int Total)>
        AnnouncementsAsync(int page, int pageSize, CancellationToken ct)
    {
        var rows = db.Announcements.AsNoTracking();

        var total = await rows.CountAsync(ct);
        var list = await rows
            .OrderByDescending(a => a.Id)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(a => new AdminAnnouncementRow(
                a.Id.ToString(),
                a.Title,
                a.Body,
                a.Status.ToString(),
                a.CreatedByAdmin != null ? a.CreatedByAdmin.Username : "",
                a.CreatedAt,
                a.FinishedAt,
                a.SentCount,
                a.FailedCount))
            .ToListAsync(ct);

        return (list, total);
    }

    public async Task<Announcement?> ClaimAnnouncementAsync(CancellationToken ct)
    {
        // Sending counts too: a row still marked Sending after a restart is
        // an interrupted fan-out, and finishing it beats abandoning it.
        var next = await db.Announcements
            .Where(a => a.Status != AnnouncementStatus.Done)
            .OrderBy(a => a.Id)
            .FirstOrDefaultAsync(ct);

        if (next is null) return null;

        next.Status = AnnouncementStatus.Sending;
        next.StartedAt ??= DateTimeOffset.UtcNow;
        await db.SaveChangesAsync(ct);
        return next;
    }

    public async Task<(List<AdminAuditRow> Rows, int Total)> AuditAsync(
        int page,
        int pageSize,
        CancellationToken ct)
    {
        var rows = db.AdminActions.AsNoTracking();

        var total = await rows.CountAsync(ct);
        var list = await rows
            .OrderByDescending(a => a.CreatedAt)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(a => new
            {
                a.Id,
                Username = a.Admin != null ? a.Admin.Username : "",
                a.Action,
                a.TargetId,
                a.Detail,
                a.CreatedAt,
            })
            .ToListAsync(ct);

        return (list.Select(a => new AdminAuditRow(
                a.Id.ToString(),
                a.Username,
                a.Action,
                a.TargetId?.ToString(),
                a.Detail,
                a.CreatedAt))
            .ToList(), total);
    }

    // ------------------------------------------------------- identity archive

    public async Task AddAsync(UserIdentityArchive row, CancellationToken ct) =>
        await db.UserIdentityArchives.AddAsync(row, ct);

    public async Task<IReadOnlyList<UserIdentityArchive>> ForUserAsync(
        Guid userId,
        CancellationToken ct) =>
        await db.UserIdentityArchives
            .AsNoTracking()
            .Where(a => a.UserId == userId)
            .OrderByDescending(a => a.CreatedAt)
            .ToListAsync(ct);

    public async Task RecordAsync(
        Guid adminId,
        string action,
        Guid? targetId,
        string? detail,
        CancellationToken ct)
    {
        await db.AdminActions.AddAsync(
            new AdminAction
            {
                AdminId = adminId,
                Action = action,
                TargetId = targetId,
                Detail = detail,
            },
            ct);
    }
}
