using System.Security.Claims;
using Giftbox.Api.Extensions;
using Giftbox.Application.Admin;
using Giftbox.Application.Errors;
using Giftbox.Contracts;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace Giftbox.Api.Controllers;

/// <summary>The management panel's door.</summary>
[ApiController]
[Route("api/admin/v1")]
public sealed class AdminController(
    AdminAuthService auth,
    AdminService admin) : ControllerBase
{
    private Guid CurrentAdminId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);

    /// <summary>Username and password, rate limited like the app's sign-in.</summary>
    [HttpPost("auth/login")]
    [AllowAnonymous]
    [EnableRateLimiting(RateLimiterExtensions.SignIn)]
    public async Task<ActionResult<AdminLoginResponse>> Login(
        AdminLoginRequest request,
        CancellationToken ct) =>
        Ok(await auth.LoginAsync(request.Username, request.Password, ct));

    [HttpGet("stats")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminStatsResponse>> Stats(CancellationToken ct) =>
        Ok(await admin.StatsAsync(ct));

    [HttpGet("users")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminUserListResponse>> Users(
        [FromQuery] string? q,
        [FromQuery] string? filter,
        [FromQuery] int page = 1,
        CancellationToken ct = default) =>
        Ok(await admin.UsersAsync(q, filter, Math.Max(1, page), ct));

    [HttpGet("users/{id:guid}")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminUserDetailResponse>> UserDetail(
        Guid id,
        CancellationToken ct) =>
        Ok(await admin.UserAsync(id, ct));

    [HttpGet("users/{id:guid}/giftboxes")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminGiftboxListResponse>> UserGiftboxes(
        Guid id,
        [FromQuery] int page = 1,
        CancellationToken ct = default) =>
        Ok(await admin.UserGiftboxesAsync(id, Math.Max(1, page), ct));

    [HttpGet("users/{id:guid}/posts")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminPostListResponse>> UserPosts(
        Guid id,
        [FromQuery] int page = 1,
        CancellationToken ct = default) =>
        Ok(await admin.UserPostsAsync(id, Math.Max(1, page), ct));

    [HttpGet("users/{id:guid}/conversations")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminConversationListResponse>> UserConversations(
        Guid id,
        [FromQuery] int page = 1,
        CancellationToken ct = default) =>
        Ok(await admin.UserConversationsAsync(id, Math.Max(1, page), ct));

    /// <summary>A thread for review: deleted lines included and marked.</summary>
    [HttpGet("conversations/{id:guid}/messages")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminMessagePageResponse>> ConversationMessages(
        Guid id,
        [FromQuery] Guid? before,
        [FromQuery] int limit = 50,
        CancellationToken ct = default) =>
        Ok(await admin.ConversationMessagesAsync(
            id, before, Math.Clamp(limit, 1, 100), ct));

    [HttpGet("users/{id:guid}/friends")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminFriendListResponse>> UserFriends(
        Guid id,
        [FromQuery] int page = 1,
        CancellationToken ct = default) =>
        Ok(await admin.UserFriendsAsync(id, Math.Max(1, page), ct));

    [HttpGet("users/{id:guid}/history")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<List<AdminIdentityArchiveRow>>> UserHistory(
        Guid id,
        CancellationToken ct) =>
        Ok(await admin.IdentityHistoryAsync(id, ct));

    [HttpPost("users/{id:guid}/ban")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<IActionResult> Ban(
        Guid id,
        AdminBanRequest request,
        CancellationToken ct)
    {
        await admin.BanAsync(CurrentAdminId, id, request.Reason, ct);
        return NoContent();
    }

    [HttpPost("users/{id:guid}/unban")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<IActionResult> Unban(Guid id, CancellationToken ct)
    {
        await admin.UnbanAsync(CurrentAdminId, id, ct);
        return NoContent();
    }

    [HttpGet("giftboxes")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminGiftboxListResponse>> Giftboxes(
        [FromQuery] string? q,
        [FromQuery] int page = 1,
        CancellationToken ct = default) =>
        Ok(await admin.GiftboxesAsync(q, Math.Max(1, page), ct));

    /// <summary>Everything about one box — the viewer gates the app applies
    /// (owner-only, premium) do not apply here.</summary>
    [HttpGet("giftboxes/{id:guid}")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminGiftboxDetailResponse>> GiftboxDetail(
        Guid id,
        CancellationToken ct) =>
        Ok(await admin.GiftboxAsync(id, ct));

    [HttpPost("giftboxes/{id:guid}/remove")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<IActionResult> RemoveGiftbox(
        Guid id,
        AdminRemoveRequest request,
        CancellationToken ct)
    {
        await admin.RemoveGiftboxAsync(CurrentAdminId, id, request.Reason, ct);
        return NoContent();
    }

    [HttpGet("reports")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminReportListResponse>> Reports(
        [FromQuery] bool open = true,
        [FromQuery] int page = 1,
        CancellationToken ct = default) =>
        Ok(await admin.ReportsAsync(open, Math.Max(1, page), ct));

    /// <summary>The ticket: report plus the reported content itself.</summary>
    [HttpGet("reports/{id:guid}")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminReportDetailResponse>> ReportDetail(
        Guid id,
        CancellationToken ct) =>
        Ok(await admin.ReportAsync(id, ct));

    [HttpPost("reports/{id:guid}/resolve")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<IActionResult> ResolveReport(
        Guid id,
        AdminResolveReportRequest request,
        CancellationToken ct)
    {
        await admin.ResolveReportAsync(
            CurrentAdminId, id, request.ActionTaken, request.ResolutionNote, ct);
        return NoContent();
    }

    [HttpGet("referrals/settings")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminReferralSettingsResponse>> ReferralSettings(
        CancellationToken ct) =>
        Ok(await admin.ReferralSettingsAsync(ct));

    [HttpPut("referrals/settings")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminReferralSettingsResponse>> UpdateReferralSettings(
        AdminReferralSettingsRequest request,
        CancellationToken ct) =>
        Ok(await admin.UpdateReferralSettingsAsync(CurrentAdminId, request, ct));

    [HttpPost("announcements")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<IActionResult> Announce(
        AdminAnnouncementRequest request,
        CancellationToken ct)
    {
        await admin.AnnounceAsync(CurrentAdminId, request.Title, request.Body, ct);
        return NoContent();
    }

    [HttpGet("announcements")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminAnnouncementListResponse>> Announcements(
        [FromQuery] int page = 1,
        CancellationToken ct = default) =>
        Ok(await admin.AnnouncementsAsync(Math.Max(1, page), ct));

    [HttpGet("audit")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminAuditListResponse>> Audit(
        [FromQuery] int page = 1,
        CancellationToken ct = default) =>
        Ok(await admin.AuditAsync(Math.Max(1, page), ct));
}
