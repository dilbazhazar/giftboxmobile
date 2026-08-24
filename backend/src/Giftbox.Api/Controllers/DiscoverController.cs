using System.Security.Claims;
using Giftbox.Application.Errors;
using Giftbox.Application.Giftboxes;
using Giftbox.Contracts;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Giftbox.Api.Controllers;

/// <summary>
/// Giftboxes from cities nobody here is going to walk to.
/// </summary>
/// <remarks>
/// Two calls rather than one, and the split is where the money is. The deck is
/// free and carries names, towns and distances; opening carries the
/// photographs and costs coins. Putting the photographs in the free call and
/// covering them in the app would be a paywall anybody with a proxy could read
/// straight through.
/// </remarks>
[ApiController]
[Authorize]
[Route("api/v1/discover")]
public sealed class DiscoverController(DiscoverService discover) : ControllerBase
{
    /// <summary>The cards, without their contents.</summary>
    [HttpGet("deck")]
    public async Task<ActionResult<DiscoverDeckResponse>> Deck(
        [FromQuery] double latitude,
        [FromQuery] double longitude,
        [FromQuery] string? gender,
        CancellationToken ct) =>
        Ok(await discover.DeckAsync(CurrentUserId, latitude, longitude, gender, ct));

    /// <summary>Pays for one, and returns it.</summary>
    /// <remarks>
    /// A POST because it takes money and records a view. Safe to repeat: the
    /// second call for the same Giftbox returns the same thing and charges
    /// nothing, which is what makes a dropped connection survivable rather
    /// than expensive.
    /// </remarks>
    [HttpPost("{id:guid}/open")]
    public async Task<ActionResult<DiscoverOpenResponse>> Open(
        Guid id,
        [FromBody] OpenGiftboxRequest request,
        CancellationToken ct) =>
        Ok(await discover.OpenAsync(
            CurrentUserId, id, request.Latitude, request.Longitude, ct));

    private Guid CurrentUserId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);
}
