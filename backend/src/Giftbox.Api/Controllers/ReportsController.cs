using System.Security.Claims;
using Giftbox.Api.Extensions;
using Giftbox.Application.Errors;
using Giftbox.Application.Moderation;
using Giftbox.Contracts;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace Giftbox.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/v1/reports")]
public sealed class ReportsController(ReportService reports) : ControllerBase
{
    /// <summary>
    /// Flags content for moderation.
    /// </summary>
    /// <remarks>
    /// Filing the same report twice is not an error: the reporter wanted the
    /// content flagged, and it is. They get the existing report back.
    /// </remarks>
    [HttpPost]
    [EnableRateLimiting(RateLimiterExtensions.Report)]
    public async Task<ActionResult<ReportResponse>> Submit(
        SubmitReportRequest request,
        CancellationToken ct) =>
        Ok(await reports.SubmitAsync(CurrentUserId, request, ct));

    private Guid CurrentUserId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);
}
