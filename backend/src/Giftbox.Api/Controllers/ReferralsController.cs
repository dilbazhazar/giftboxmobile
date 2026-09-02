using System.Security.Claims;
using Giftbox.Application.Errors;
using Giftbox.Application.Referrals;
using Giftbox.Contracts;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Giftbox.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/v1/referrals")]
public sealed class ReferralsController(ReferralService referrals) : ControllerBase
{
    // "sub", the way every other controller reads it: the default claim-type
    // mapping renames it, and NameIdentifier arrives empty.
    private Guid CurrentUserId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);

    /// <summary>The campaign's numbers, for anyone.</summary>
    /// <remarks>
    /// Anonymous because the registration screen shows them, and at
    /// registration there is no session yet. It exposes nothing personal —
    /// only what a poster in a shop window would say: what joining with a
    /// code pays, and how many times one code works.
    /// </remarks>
    [HttpGet("config")]
    [AllowAnonymous]
    public async Task<ActionResult<ReferralConfigResponse>> Config(
        CancellationToken ct) =>
        Ok(await referrals.ConfigAsync(ct));

    /// <summary>The caller's page: code, progress, and who came.</summary>
    [HttpGet("mine")]
    public async Task<ActionResult<ReferralMineResponse>> Mine(
        CancellationToken ct) =>
        Ok(await referrals.MineAsync(CurrentUserId, ct));
}
