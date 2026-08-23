using System.Security.Claims;
using Giftbox.Application.Errors;
using Giftbox.Application.Premium;
using Giftbox.Contracts;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Giftbox.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/v1")]
public sealed class PremiumController(
    PremiumService premium,
    DailyRewardService rewards) : ControllerBase
{
    /// <summary>Who has been looking at the caller's profile.</summary>
    /// <remarks>
    /// Always about the caller. There is no endpoint for reading somebody
    /// else's visitors, and there should not be one: the whole feature is that
    /// this is private to the person being looked at.
    /// </remarks>
    [HttpGet("users/me/visitors")]
    public async Task<ActionResult<ProfileVisitorsResponse>> Visitors(
        CancellationToken ct) =>
        Ok(await premium.VisitorsAsync(CurrentUserId, ct));

    /// <summary>What the caller has left of today's allowances.</summary>
    [HttpGet("users/me/allowance")]
    public async Task<ActionResult<AllowanceResponse>> Allowance(
        CancellationToken ct) =>
        Ok(await premium.AllowanceAsync(CurrentUserId, ct));

    /// <summary>Where the seven-day run stands.</summary>
    [HttpGet("rewards/daily")]
    public async Task<ActionResult<DailyRewardsResponse>> Rewards(
        CancellationToken ct) =>
        Ok(await rewards.StatusAsync(CurrentUserId, ct));

    /// <summary>Takes today's, if today's is there to take.</summary>
    /// <remarks>
    /// Takes no body. What the claim is worth is decided here from the rows
    /// this server wrote — the app is told the amount afterwards, and is never
    /// in a position to name it.
    /// </remarks>
    [HttpPost("rewards/daily/claim")]
    public async Task<ActionResult<DailyRewardClaimResponse>> Claim(
        CancellationToken ct) =>
        Ok(await rewards.ClaimAsync(CurrentUserId, ct));

    private Guid CurrentUserId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);
}
