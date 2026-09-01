using System.Security.Claims;
using Giftbox.Application.Abstractions;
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
    DailyRewardService rewards,
    RewardedAdService ads,
    IAdSsvVerifier ssv,
    ILogger<PremiumController> logger) : ControllerBase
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
    /// <summary>Asks for a rewarded ad, before showing one.</summary>
    /// <remarks>
    /// Costs nothing. The day's allowance is spent when the ad has been
    /// watched, not when it is asked for, so an ad that fails to fill or is
    /// abandoned takes nothing away from somebody who never saw one.
    /// </remarks>
    [HttpPost("rewards/ad")]
    public async Task<ActionResult<RewardedAdStartResponse>> StartAd(
        CancellationToken ct) =>
        Ok(await ads.StartAsync(CurrentUserId, ct));

    /// <summary>
    /// Google, calling to say an advert was watched through.
    /// </summary>
    /// <remarks>
    /// Anonymous because Google does not hold a session; the proof is the
    /// signature over the query, not a token. That signature covers
    /// <c>custom_data</c>, which is where the view id rides — so a callback
    /// that names a view is a callback Google was given that view by us.
    /// <para>
    /// The signed bytes are the raw query up to <c>&amp;signature=</c>,
    /// exactly as it arrived. <c>Request.QueryString.Value</c> is the
    /// untouched string; reading the parameters and putting them back
    /// together would re-encode a character somewhere and nothing would ever
    /// verify again.
    /// </para>
    /// <para>
    /// The answer is 200 for anything already dealt with — a duplicate, a
    /// view we have no row for, a day that filled up — because Google retries
    /// a callback it thinks failed, and none of those get better on a second
    /// attempt. A bad signature is the one thing answered with a refusal.
    /// </para>
    /// </remarks>
    [AllowAnonymous]
    [HttpGet("rewards/ad/ssv")]
    public async Task<IActionResult> AdCallback(CancellationToken ct)
    {
        var raw = Request.QueryString.Value ?? string.Empty;
        var query = raw.StartsWith('?') ? raw[1..] : raw;

        const string marker = "&signature=";
        var cut = query.IndexOf(marker, StringComparison.Ordinal);
        if (cut < 0) return BadRequest();

        var signed = query[..cut];

        var signature = Request.Query["signature"].ToString();
        var keyId = Request.Query["key_id"].ToString();

        if (!await ssv.VerifyAsync(signed, signature, keyId, ct))
        {
            logger.LogWarning(
                "Refused an ad callback: signature did not verify (key {KeyId}).",
                keyId);
            return BadRequest();
        }

        // Signed by Google, so everything in it can be believed — including
        // which view it is about.
        if (!Guid.TryParse(Request.Query["custom_data"].ToString(), out var viewId))
        {
            logger.LogWarning("Verified ad callback carried no usable view id.");
            return Ok();
        }

        await ads.VerifyAsync(
            viewId,
            Request.Query["transaction_id"].ToString(),
            ct);

        return Ok();
    }

    /// <summary>Pays for an ad that was watched through.</summary>
    [HttpPost("rewards/ad/{viewId:guid}/claim")]
    public async Task<ActionResult<RewardedAdClaimResponse>> ClaimAd(
        Guid viewId,
        CancellationToken ct) =>
        Ok(await ads.ClaimAsync(CurrentUserId, viewId, ct));

    [HttpPost("rewards/daily/claim")]
    public async Task<ActionResult<DailyRewardClaimResponse>> Claim(
        CancellationToken ct) =>
        Ok(await rewards.ClaimAsync(CurrentUserId, ct));

    private Guid CurrentUserId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);
}
