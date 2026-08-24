using System.Security.Claims;
using Giftbox.Application.Errors;
using Giftbox.Application.Giftboxes;
using Giftbox.Contracts;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace Giftbox.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/v1")]
public sealed class GiftboxesController(GiftboxService giftboxes) : ControllerBase
{
    /// <summary>
    /// Giftboxes around a point.
    /// </summary>
    /// <remarks>
    /// The radius comes from the caller's entitlement, never from the query
    /// string, and the search is a bounded PostGIS index scan — never the
    /// whole city.
    /// </remarks>
    [HttpGet("map/giftboxes")]
    public async Task<ActionResult<GiftboxListResponse>> Nearby(
        [FromQuery] double latitude,
        [FromQuery] double longitude,
        [FromQuery] string? gender,
        CancellationToken ct) =>
        Ok(await giftboxes.NearbyAsync(
            CurrentUserId, latitude, longitude, gender, ct));

    /// <summary>
    /// The caller's own Giftboxes.
    /// </summary>
    /// <remarks>
    /// A separate read from the map, because the map no longer shows them:
    /// your own drops crowd the pins you could actually walk to, and their
    /// reach belongs on your profile.
    /// </remarks>
    [HttpGet("giftboxes/mine")]
    public async Task<ActionResult<GiftboxListResponse>> Mine(
        [FromQuery] double? latitude,
        [FromQuery] double? longitude,
        CancellationToken ct) =>
        Ok(await giftboxes.MineAsync(CurrentUserId, latitude, longitude, ct));

    [HttpGet("giftboxes/{id:guid}")]
    public async Task<ActionResult<GiftboxResponse>> Get(
        Guid id,
        [FromQuery] double? latitude,
        [FromQuery] double? longitude,
        CancellationToken ct) =>
        Ok(await giftboxes.GetAsync(CurrentUserId, id, latitude, longitude, ct));

    /// <summary>Opens a Giftbox, if the caller is actually close enough.</summary>
    [HttpPost("giftboxes/{id:guid}/open")]
    [EnableRateLimiting("giftbox-open")]
    public async Task<ActionResult<GiftboxResponse>> Open(
        Guid id,
        OpenGiftboxRequest request,
        CancellationToken ct) =>
        Ok(await giftboxes.OpenAsync(
            CurrentUserId,
            id,
            request.Latitude,
            request.Longitude,
            ct));

    [HttpPost("giftboxes")]
    [EnableRateLimiting("giftbox-create")]
    public async Task<ActionResult<GiftboxResponse>> Create(
        CreateGiftboxRequest request,
        CancellationToken ct) =>
        Ok(await giftboxes.CreateAsync(CurrentUserId, request, ct));

    [HttpDelete("giftboxes/{id:guid}")]
    public async Task<IActionResult> Delete(Guid id, CancellationToken ct)
    {
        await giftboxes.DeleteAsync(CurrentUserId, id, ct);
        return NoContent();
    }

    private Guid CurrentUserId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);
}
