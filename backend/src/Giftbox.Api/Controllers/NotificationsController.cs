using System.Security.Claims;
using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Giftbox.Application.Notifications;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Giftbox.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/v1")]
public sealed class NotificationsController(
    NotificationService notifications,
    IDeviceTokenRepository devices) : ControllerBase
{
    [HttpGet("notifications")]
    public async Task<ActionResult<NotificationListResponse>> List(
        [FromQuery] string? cursor,
        CancellationToken ct) =>
        Ok(await notifications.ListAsync(CurrentUserId, cursor, ct));

    /// <summary>How many the bell should show.</summary>
    /// <remarks>
    /// Its own endpoint because the badge is wanted on screens that have no
    /// reason to load the list — the map asks for a number, not for thirty
    /// rows and their avatars.
    /// </remarks>
    [HttpGet("notifications/unread-count")]
    public async Task<ActionResult<int>> UnreadCount(CancellationToken ct) =>
        Ok(await notifications.UnreadCountAsync(CurrentUserId, ct));

    [HttpPost("notifications/read")]
    public async Task<IActionResult> MarkRead(CancellationToken ct)
    {
        await notifications.MarkAllReadAsync(CurrentUserId, ct);
        return NoContent();
    }

    /// <summary>
    /// Registers this device for push.
    /// </summary>
    /// <remarks>
    /// Called on every sign-in and whenever Firebase rotates the token, which
    /// it does on its own schedule. Registering the same token twice moves it
    /// rather than duplicating it.
    /// </remarks>
    [HttpPost("devices")]
    public async Task<IActionResult> RegisterDevice(
        RegisterDeviceRequest request,
        CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(request.Token) ||
            request.Token.Length > DeviceToken.MaxTokenLength)
        {
            throw AppException.BadRequest(ErrorCodes.DeviceTokenInvalid);
        }

        var platform = request.Platform?.ToUpperInvariant() switch
        {
            "IOS" => DevicePlatform.Ios,
            "ANDROID" => DevicePlatform.Android,
            _ => throw AppException.BadRequest(ErrorCodes.DeviceTokenInvalid)
        };

        // Two letters, lowercased, and English when the device says nothing.
        // Anything longer is a locale tag we have no translation for anyway.
        var language = (request.Language ?? "en").Trim().ToLowerInvariant();
        if (language.Length > 2) language = language[..2];

        await devices.RegisterAsync(
            CurrentUserId,
            request.Token,
            platform,
            language,
            ct);
        return NoContent();
    }

    /// <summary>
    /// Forgets a device. Called on sign-out, so the next person to hold this
    /// phone does not receive the last person's notifications.
    /// </summary>
    [HttpDelete("devices/{token}")]
    public async Task<IActionResult> ForgetDevice(string token, CancellationToken ct)
    {
        await devices.RemoveAsync(token, ct);
        return NoContent();
    }

    private Guid CurrentUserId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);
}
