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
    IEmailSender email,
    IUnitOfWork unitOfWork,
    ILogger<AdminService> logger)
{
    /// <summary>The numbers the dashboard opens on.</summary>
    public Task<AdminStatsResponse> StatsAsync(CancellationToken ct) =>
        admins.StatsAsync(ct);

    public async Task<AdminUserListResponse> UsersAsync(
        string? query,
        int page,
        CancellationToken ct)
    {
        var (rows, total) = await admins.UsersAsync(query, page, PageSize, ct);
        return new AdminUserListResponse(
            rows.Select(ToAdminUser).ToList(),
            total,
            page,
            PageSize);
    }

    public async Task<AdminUserResponse> UserAsync(Guid id, CancellationToken ct)
    {
        var user = await users.FindByIdAsync(id, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);
        return ToAdminUser(user);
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

    public async Task ResolveReportAsync(
        Guid adminId,
        Guid reportId,
        bool actionTaken,
        CancellationToken ct)
    {
        await admins.ResolveReportAsync(reportId, actionTaken, ct);
        await admins.RecordAsync(
            adminId,
            "report-resolve",
            reportId,
            actionTaken ? "action-taken" : "dismissed",
            ct);
        await unitOfWork.SaveChangesAsync(ct);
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
