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
        [FromQuery] int page = 1,
        CancellationToken ct = default) =>
        Ok(await admin.UsersAsync(q, Math.Max(1, page), ct));

    [HttpGet("users/{id:guid}")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<ActionResult<AdminUserResponse>> UserDetail(
        Guid id,
        CancellationToken ct) =>
        Ok(await admin.UserAsync(id, ct));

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

    [HttpPost("reports/{id:guid}/resolve")]
    [Authorize(Policy = "AdminOnly")]
    public async Task<IActionResult> ResolveReport(
        Guid id,
        AdminResolveReportRequest request,
        CancellationToken ct)
    {
        await admin.ResolveReportAsync(CurrentAdminId, id, request.ActionTaken, ct);
        return NoContent();
    }
}
