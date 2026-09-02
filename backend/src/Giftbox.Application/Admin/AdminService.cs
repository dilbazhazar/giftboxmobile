using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Giftbox.Application.MediaAssets;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;
using Microsoft.Extensions.Logging;

namespace Giftbox.Application.Admin;

/// <summary>What the management panel can see and do.</summary>
/// <remarks>
/// Every mutating action lands in the audit table with who did it, to what,
/// and the reason typed at the time. An admin panel without an audit trail is
/// a shared password with a UI.
/// </remarks>
public sealed class AdminService(
    IAdminRepository admins,
    IUserRepository users,
    IRefreshTokenRepository refreshTokens,
    IReferralRepository referrals,
    IIdentityArchive identityArchive,
    IEmailSender email,
    IUnitOfWork unitOfWork,
    ILogger<AdminService> logger)
{
    /// <summary>The numbers the dashboard opens on.</summary>
    public Task<AdminStatsResponse> StatsAsync(CancellationToken ct) =>
        admins.StatsAsync(ct);

    public async Task<AdminUserListResponse> UsersAsync(
        string? query,
        string? filter,
        int page,
        CancellationToken ct)
    {
        var (rows, total) = await admins.UsersAsync(
            query, filter, page, PageSize, ct);
        return new AdminUserListResponse(
            rows.Select(ToAdminUser).ToList(),
            total,
            page,
            PageSize);
    }

    public async Task<AdminUserDetailResponse> UserAsync(
        Guid id,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(id, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);
        var (giftboxes, posts, friends, reported) =
            await admins.UserCountersAsync(id, ct);

        return new AdminUserDetailResponse(
            ToAdminUser(user),
            user.AppleSubject is not null ? "APPLE" : "GOOGLE",
            giftboxes,
            posts,
            friends,
            reported);
    }

    public async Task<AdminGiftboxListResponse> UserGiftboxesAsync(
        Guid userId,
        int page,
        CancellationToken ct)
    {
        var (rows, total) = await admins.UserGiftboxesAsync(
            userId, page, PageSize, ct);
        return new AdminGiftboxListResponse(rows, total, page, PageSize);
    }

    public async Task<AdminPostListResponse> UserPostsAsync(
        Guid userId,
        int page,
        CancellationToken ct)
    {
        var (rows, total) = await admins.UserPostsAsync(userId, page, PageSize, ct);
        return new AdminPostListResponse(rows, total, page, PageSize);
    }

    public async Task<AdminConversationListResponse> UserConversationsAsync(
        Guid userId,
        int page,
        CancellationToken ct)
    {
        var (rows, total) = await admins.UserConversationsAsync(
            userId, page, PageSize, ct);
        return new AdminConversationListResponse(rows, total, page, PageSize);
    }

    public async Task<AdminFriendListResponse> UserFriendsAsync(
        Guid userId,
        int page,
        CancellationToken ct)
    {
        var (rows, total) = await admins.UserFriendsAsync(
            userId, page, PageSize, ct);
        return new AdminFriendListResponse(rows, total, page, PageSize);
    }

    public async Task<AdminMessagePageResponse> ConversationMessagesAsync(
        Guid conversationId,
        Guid? before,
        int limit,
        CancellationToken ct)
    {
        var rows = await admins.ConversationMessagesAsync(
            conversationId, before, limit, ct)
            ?? throw AppException.NotFound(ErrorCodes.ConversationNotFound);

        return new AdminMessagePageResponse(
            rows,
            rows.Count == limit ? rows[^1].Id : null);
    }

    public async Task<List<AdminIdentityArchiveRow>> IdentityHistoryAsync(
        Guid userId,
        CancellationToken ct)
    {
        var rows = await identityArchive.ForUserAsync(userId, ct);
        return rows
            .Select(a => new AdminIdentityArchiveRow(
                a.Id.ToString(),
                a.Username,
                a.DisplayName,
                a.Email,
                a.PhoneNumber,
                a.Reason,
                a.CreatedAt))
            .ToList();
    }

    /// <summary>
    /// Bans an account: locked out, told why, written down.
    /// </summary>
    /// <remarks>
    /// Three things happen and their order matters. The status flips first,
    /// so the decision holds even if everything after it fails. The refresh
    /// chain is revoked next, so the phone in their pocket is signed out at
    /// its next token renewal rather than at its next reinstall. The email
    /// goes last and non-fatally — a ban that could be cancelled by a mail
    /// server hiccup would not be a ban.
    /// </remarks>
    public async Task BanAsync(
        Guid adminId,
        Guid userId,
        string reason,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        if (string.IsNullOrWhiteSpace(reason))
        {
            throw AppException.BadRequest(ErrorCodes.BanReasonRequired);
        }

        user.Status = UserStatus.Banned;
        user.BanReason = reason.Trim();
        user.BannedAt = DateTimeOffset.UtcNow;
        user.UpdatedAt = DateTimeOffset.UtcNow;

        await refreshTokens.RevokeChainAsync(userId, ct);
        await admins.RecordAsync(adminId, "ban", userId, reason.Trim(), ct);
        await unitOfWork.SaveChangesAsync(ct);

        // Told last, and never fatally: the ban stands whether or not the
        // mail arrives. The address is the one they registered with.
        if (!string.IsNullOrWhiteSpace(user.Email))
        {
            try
            {
                await email.SendAsync(
                    user.Email,
                    "GiftBox hesabın kapatıldı",
                    BanMail(user.DisplayName, reason.Trim()),
                    ct);
            }
            catch (Exception e)
            {
                logger.LogError(e, "Ban mail for {User} could not be sent", userId);
            }
        }
    }

    public async Task UnbanAsync(
        Guid adminId,
        Guid userId,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        user.Status = UserStatus.Active;
        user.BanReason = null;
        user.BannedAt = null;
        user.UpdatedAt = DateTimeOffset.UtcNow;

        await admins.RecordAsync(adminId, "unban", userId, null, ct);
        await unitOfWork.SaveChangesAsync(ct);
    }

    public async Task<AdminGiftboxListResponse> GiftboxesAsync(
        string? query,
        int page,
        CancellationToken ct)
    {
        var (rows, total) = await admins.GiftboxesAsync(query, page, PageSize, ct);
        return new AdminGiftboxListResponse(rows, total, page, PageSize);
    }

    /// <summary>Takes a Giftbox down, whatever its clock says.</summary>
    public async Task RemoveGiftboxAsync(
        Guid adminId,
        Guid giftboxId,
        string? reason,
        CancellationToken ct)
    {
        await admins.ExpireGiftboxAsync(giftboxId, ct);
        await admins.RecordAsync(adminId, "giftbox-remove", giftboxId, reason, ct);
        await unitOfWork.SaveChangesAsync(ct);
    }

    public async Task<AdminReportListResponse> ReportsAsync(
        bool openOnly,
        int page,
        CancellationToken ct)
    {
        var (rows, total) = await admins.ReportsAsync(openOnly, page, PageSize, ct);
        return new AdminReportListResponse(rows, total, page, PageSize);
    }

    /// <summary>The ticket: the report, and the reported thing itself.</summary>
    /// <remarks>
    /// Content is resolved at read time by target type. It may be gone by now
    /// — deleted, taken down, scrubbed — which is exactly when the snapshot
    /// captured at submit time earns its keep.
    /// </remarks>
    public async Task<AdminReportDetailResponse> ReportAsync(
        Guid reportId,
        CancellationToken ct)
    {
        var report = await admins.ReportAsync(reportId, ct)
            ?? throw AppException.NotFound(ErrorCodes.ReportNotFound);

        var owner = report.TargetOwnerId is { } ownerId
            ? await users.FindByIdAsync(ownerId, ct)
            : null;

        var content = await ContentOfAsync(report, ct);

        var row = new AdminReportRow(
            report.Id.ToString(),
            report.TargetType.ToString(),
            report.TargetId.ToString(),
            report.Reason.ToString(),
            report.Note,
            report.Status.ToString(),
            report.Reporter?.Username ?? "",
            owner?.Username,
            owner?.Id.ToString(),
            report.CreatedAt);

        return new AdminReportDetailResponse(
            row,
            report.ReporterId.ToString(),
            report.ContentSnapshot,
            report.ResolutionNote,
            report.ResolvedByAdminId is { } resolver
                ? await admins.AdminUsernameAsync(resolver, ct)
                : null,
            report.ResolvedAt,
            content);
    }

    private async Task<AdminReportContent> ContentOfAsync(
        Report report,
        CancellationToken ct)
    {
        switch (report.TargetType)
        {
            case ReportTargetType.User:
                var user = await users.FindByIdAsync(report.TargetId, ct);
                return new AdminReportContent(
                    user is not null,
                    user is null ? null : ToAdminUser(user),
                    null, null, null, null, null);

            case ReportTargetType.Giftbox:
                var box = await admins.GiftboxDetailAsync(report.TargetId, ct);
                return new AdminReportContent(
                    box is not null, null, box, null, null, null, null);

            case ReportTargetType.Post:
                var post = await admins.PostAsync(report.TargetId, ct);
                return new AdminReportContent(
                    post is not null, null, null, post, null, null, null);

            case ReportTargetType.Message:
                var found = await admins.MessageWithContextAsync(
                    report.TargetId, ct);
                return found is { } m
                    ? new AdminReportContent(
                        true, null, null, null,
                        m.Message, m.ConversationId.ToString(), m.Context)
                    : new AdminReportContent(
                        false, null, null, null, null, null, null);

            default:
                return new AdminReportContent(
                    false, null, null, null, null, null, null);
        }
    }

    public async Task ResolveReportAsync(
        Guid adminId,
        Guid reportId,
        bool actionTaken,
        string? resolutionNote,
        CancellationToken ct)
    {
        var note = string.IsNullOrWhiteSpace(resolutionNote)
            ? null
            : resolutionNote.Trim();

        if (note is { Length: > Report.MaxResolutionNoteLength })
        {
            throw AppException.BadRequest(ErrorCodes.ReportNoteTooLong);
        }

        // Read before writing: the mail below needs the reporter, and a
        // resolve against a report that does not exist should say so rather
        // than update zero rows in silence.
        var report = await admins.ReportAsync(reportId, ct)
            ?? throw AppException.NotFound(ErrorCodes.ReportNotFound);

        await admins.ResolveReportAsync(
            reportId, actionTaken, note, adminId, ct);
        await admins.RecordAsync(
            adminId,
            "report-resolve",
            reportId,
            note is null
                ? (actionTaken ? "action-taken" : "dismissed")
                : $"{(actionTaken ? "action-taken" : "dismissed")}: {note}",
            ct);
        await unitOfWork.SaveChangesAsync(ct);

        // The person who bothered to report deserves to hear it was looked
        // at. Non-fatal like the ban mail, and only on the first close — a
        // re-resolve of an already closed ticket would double-mail them.
        var reporterMail = report.Reporter?.Email;
        if (report.Status == ReportStatus.Open &&
            !string.IsNullOrWhiteSpace(reporterMail) &&
            !reporterMail.EndsWith("@giftbox.invalid", StringComparison.Ordinal))
        {
            try
            {
                await email.SendAsync(
                    reporterMail,
                    "Raporun incelendi",
                    ReportResolvedMail(
                        report.Reporter!.DisplayName, actionTaken),
                    ct);
            }
            catch (Exception e)
            {
                logger.LogError(
                    e, "Resolve mail for report {Report} could not be sent",
                    reportId);
            }
        }
    }

    /// <summary>
    /// What the reporter hears back. Deliberately spare: it confirms a human
    /// looked, states the outcome, and names no one — the reported person's
    /// consequences are between them and us.
    /// </summary>
    private static string ReportResolvedMail(string name, bool actionTaken) =>
        $"""
        Merhaba {name},

        GiftBox'ta bildirdiğin içerik incelendi.

        {(actionTaken
            ? "Sonuç: Bildirimin haklı bulundu ve gerekli işlem yapıldı."
            : "Sonuç: İçerik kurallarımıza aykırı bulunmadı, herhangi bir " +
              "işlem yapılmadı.")}

        Topluluğu güvenli tutmamıza yardım ettiğin için teşekkürler. Yeni bir
        sorun görürsen uygulama içinden bildirmeye devam edebilirsin.

        GiftBox
        support@dropgiftbox.com
        """;

    public async Task<AdminGiftboxDetailResponse> GiftboxAsync(
        Guid giftboxId,
        CancellationToken ct) =>
        await admins.GiftboxDetailAsync(giftboxId, ct)
            ?? throw AppException.NotFound(ErrorCodes.GiftboxNotFound);

    // ------------------------------------------------------ referral settings

    public async Task<AdminReferralSettingsResponse> ReferralSettingsAsync(
        CancellationToken ct)
    {
        var settings = await referrals.SettingsAsync(ct);
        return new AdminReferralSettingsResponse(
            settings.ReferrerReward,
            settings.InviteeReward,
            settings.MaxUses,
            settings.UpdatedAt);
    }

    /// <summary>Rewrites the campaign. Effective on the next registration —
    /// the settings row is read uncached on every use.</summary>
    public async Task<AdminReferralSettingsResponse> UpdateReferralSettingsAsync(
        Guid adminId,
        AdminReferralSettingsRequest request,
        CancellationToken ct)
    {
        if (request.ReferrerReward is < 0 or > 100_000 ||
            request.InviteeReward is < 0 or > 100_000 ||
            request.MaxUses is < 0 or > 100)
        {
            throw AppException.BadRequest(ErrorCodes.ReferralSettingsInvalid);
        }

        var old = await referrals.SettingsAsync(ct);
        await referrals.UpdateSettingsAsync(
            request.ReferrerReward, request.InviteeReward, request.MaxUses, ct);
        await admins.RecordAsync(
            adminId,
            "referral-settings",
            null,
            $"{old.ReferrerReward}/{old.InviteeReward}/{old.MaxUses} -> " +
            $"{request.ReferrerReward}/{request.InviteeReward}/{request.MaxUses}",
            ct);
        await unitOfWork.SaveChangesAsync(ct);

        return await ReferralSettingsAsync(ct);
    }

    // ----------------------------------------------------------- announcements

    /// <summary>Queues a message to every device. The worker sends it.</summary>
    public async Task AnnounceAsync(
        Guid adminId,
        string title,
        string body,
        CancellationToken ct)
    {
        title = title?.Trim() ?? "";
        body = body?.Trim() ?? "";

        if (title.Length is 0 or > Announcement.MaxTitleLength ||
            body.Length is 0 or > Announcement.MaxBodyLength)
        {
            throw AppException.BadRequest(ErrorCodes.AnnouncementInvalid);
        }

        var announcement = new Announcement
        {
            Title = title,
            Body = body,
            CreatedByAdminId = adminId,
        };

        await admins.AddAnnouncementAsync(announcement, ct);
        await admins.RecordAsync(
            adminId, "announcement", announcement.Id, title, ct);
        await unitOfWork.SaveChangesAsync(ct);
    }

    public async Task<AdminAnnouncementListResponse> AnnouncementsAsync(
        int page,
        CancellationToken ct)
    {
        var (rows, total) = await admins.AnnouncementsAsync(page, PageSize, ct);
        return new AdminAnnouncementListResponse(rows, total, page, PageSize);
    }

    public async Task<AdminAuditListResponse> AuditAsync(
        int page,
        CancellationToken ct)
    {
        var (rows, total) = await admins.AuditAsync(page, PageSize, ct);
        return new AdminAuditListResponse(rows, total, page, PageSize);
    }

    private static AdminUserResponse ToAdminUser(User user) => new(
        user.Id.ToString(),
        user.Username,
        user.DisplayName,
        user.Email,
        user.PhoneNumber,
        MediaMapper.ToResponse(user),
        user.Status.ToString(),
        user.BanReason,
        user.BannedAt,
        user.Gender?.ToString(),
        user.BirthDate?.ToString("yyyy-MM-dd"),
        user.GiftCoins,
        user.IsPremium,
        user.CreatedAt,
        user.DeletedAt is not null);

    /// <summary>
    /// The mail a banned person receives. Plain text: this is a formal
    /// notice, not a campaign, and plain text survives every client.
    /// </summary>
    private static string BanMail(string name, string reason) =>
        $"""
        Merhaba {name},

        GiftBox hesabın, kullanım koşullarımızın ihlali nedeniyle kapatıldı.

        Gerekçe: {reason}

        Bu karara itiraz etmek istersen bu e-postayı yanıtlayabilir veya
        support@dropgiftbox.com adresine yazabilirsin. İtirazlar bir kişi
        tarafından incelenir.

        Kullanım koşulları: https://dropgiftbox.com/tr/terms

        GiftBox
        """;

    private const int PageSize = 25;
}
