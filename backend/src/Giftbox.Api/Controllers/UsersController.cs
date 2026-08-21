using System.Security.Claims;
using Giftbox.Api.Extensions;
using Giftbox.Application.Errors;
using Giftbox.Application.Users;
using Giftbox.Contracts;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace Giftbox.Api.Controllers;

[ApiController]
[Route("api/v1/users")]
public sealed class UsersController(UserService users) : ControllerBase
{
    [HttpGet("me")]
    [Authorize]
    public async Task<ActionResult<UserResponse>> Me(CancellationToken ct) =>
        Ok(await users.GetAsync(CurrentUserId, ct));

    [HttpPatch("me")]
    [Authorize]
    public async Task<ActionResult<UserResponse>> Update(
        UpdateProfileRequest request,
        CancellationToken ct) =>
        Ok(await users.UpdateAsync(CurrentUserId, request, ct));

    public record SetAvatarRequest(Guid MediaId);

    /// <summary>Turns the online indicator on or off.</summary>
    [HttpPut("me/presence")]
    [Authorize]
    public async Task<ActionResult<PresencePreferenceResponse>> SetPresence(
        UpdatePresencePreferenceRequest request,
        CancellationToken ct) =>
        Ok(await users.SetPresenceAsync(CurrentUserId, request.SharesPresence, ct));

    /// <summary>
    /// Points the profile at an image that was uploaded beforehand.
    /// </summary>
    [HttpPut("me/avatar")]
    [Authorize]
    public async Task<ActionResult<UserResponse>> SetAvatar(
        SetAvatarRequest request,
        CancellationToken ct) =>
        Ok(await users.SetAvatarAsync(CurrentUserId, request.MediaId, ct));

    [HttpDelete("me/avatar")]
    [Authorize]
    public async Task<ActionResult<UserResponse>> RemoveAvatar(
        CancellationToken ct) =>
        Ok(await users.RemoveAvatarAsync(CurrentUserId, ct));

    /// <summary>
    /// Deletes the account permanently. Both app stores require this to be
    /// reachable from inside the app.
    /// </summary>
    [HttpDelete("me")]
    [Authorize]
    public async Task<IActionResult> Delete(CancellationToken ct)
    {
        await users.DeleteAsync(CurrentUserId, ct);
        return NoContent();
    }

    /// <summary>
    /// Whether a handle can be claimed. Open to unauthenticated callers
    /// because it is needed during registration, hence the tight rate limit.
    /// </summary>
    [HttpGet("username-available")]
    [AllowAnonymous]
    [EnableRateLimiting(RateLimiterExtensions.UsernameCheck)]
    public async Task<ActionResult<UsernameAvailabilityResponse>> UsernameAvailable(
        [FromQuery] string username,
        CancellationToken ct)
    {
        var current = Guid.TryParse(
            User.FindFirstValue("sub"), out var id)
            ? id
            : (Guid?)null;

        var available = await users.IsUsernameAvailableAsync(username, current, ct);
        return Ok(new UsernameAvailabilityResponse(username, available));
    }

    private Guid CurrentUserId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);
}
