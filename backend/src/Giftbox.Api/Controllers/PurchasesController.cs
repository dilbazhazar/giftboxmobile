using System.Security.Claims;
using System.Text.Json;
using Giftbox.Application.Errors;
using Giftbox.Application.Purchases;
using Giftbox.Contracts;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Giftbox.Api.Controllers;

/// <summary>
/// Where money becomes entitlement.
/// </summary>
/// <remarks>
/// Three doors. The app submits signed transactions through the first and
/// reads where it stands through the second; Apple's servers post renewals,
/// cancellations and refunds through the third. Nothing on any of them trusts
/// the caller about what was bought — the signature inside the payload is the
/// only witness heard.
/// </remarks>
[ApiController]
[Route("api/v1")]
public sealed class PurchasesController(PurchaseService purchases)
    : ControllerBase
{
    /// <summary>A signed StoreKit 2 transaction, from the device.</summary>
    /// <remarks>
    /// Idempotent by design: restores and retries resubmit the same
    /// transactions and the answer is the same entitlement, not a second one.
    /// </remarks>
    [HttpPost("purchases/apple")]
    [Authorize]
    public async Task<ActionResult<PurchaseResultResponse>> Validate(
        ApplePurchaseRequest request,
        CancellationToken ct) =>
        Ok(await purchases.ValidateAsync(
            CurrentUserId, request.SignedTransaction, ct));

    /// <summary>The caller's subscription, as the server knows it.</summary>
    [HttpGet("users/me/subscription")]
    [Authorize]
    public async Task<ActionResult<SubscriptionResponse>> Status(
        CancellationToken ct) =>
        Ok(await purchases.StatusAsync(CurrentUserId, ct));

    /// <summary>
    /// App Store Server Notifications V2. Configured in App Store Connect;
    /// called by Apple, not by the app.
    /// </summary>
    /// <remarks>
    /// Anonymous because Apple does not hold one of our tokens — the payload's
    /// own signature is the authentication, and it is a stronger one. The
    /// status codes are Apple's retry protocol: success must be 2xx, and a
    /// payload that fails verification gets 401, which Apple does not retry —
    /// a forged notification retried for days would only be verified and
    /// refused for days.
    /// </remarks>
    [HttpPost("purchases/apple/notifications")]
    [AllowAnonymous]
    public async Task<IActionResult> Notification(
        [FromBody] JsonElement body,
        CancellationToken ct)
    {
        var signed = body.TryGetProperty("signedPayload", out var payload)
            ? payload.GetString()
            : null;

        if (string.IsNullOrEmpty(signed))
        {
            return Unauthorized();
        }

        return await purchases.HandleNotificationAsync(signed, ct)
            ? Ok()
            : Unauthorized();
    }

    private Guid CurrentUserId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);
}
