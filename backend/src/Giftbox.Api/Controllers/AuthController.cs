using System.Security.Claims;
using Giftbox.Api.Extensions;
using Giftbox.Application.Auth;
using Giftbox.Application.Errors;
using Giftbox.Contracts;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;

namespace Giftbox.Api.Controllers;

[ApiController]
[Route("api/v1/auth")]
public sealed class AuthController(AuthService auth) : ControllerBase
{
    /// <summary>
    /// Exchanges a Google ID token for a Giftbox session.
    /// </summary>
    /// <remarks>
    /// Returns 404 with <c>REGISTRATION_REQUIRED</c> when the Google account
    /// is valid but has no Giftbox account yet — that is the signal for the
    /// client to collect a phone number and call <c>/auth/register</c>.
    /// </remarks>
    [HttpPost("google")]
    [EnableRateLimiting(RateLimiterExtensions.SignIn)]
    public async Task<ActionResult<AuthResponse>> Google(
        GoogleSignInRequest request,
        CancellationToken ct) =>
        Ok(await auth.SignInWithGoogleAsync(request.IdToken, ClientIp, ct));

    /// <summary>The only endpoint that creates an account.</summary>
    /// <summary>
    /// Sign in with Apple. Required by Guideline 4.8 wherever a third-party
    /// sign-in is offered, and offered here for its own sake.
    /// </summary>
    [HttpPost("apple")]
    [EnableRateLimiting(RateLimiterExtensions.SignIn)]
    public async Task<ActionResult<AuthResponse>> Apple(
        AppleSignInRequest request,
        CancellationToken ct) =>
        Ok(await auth.SignInWithAppleAsync(request.IdToken, ClientIp, ct));

    [HttpPost("register")]
    [EnableRateLimiting(RateLimiterExtensions.Registration)]
    public async Task<ActionResult<AuthResponse>> Register(
        RegisterRequest request,
        CancellationToken ct) =>
        Ok(await auth.RegisterAsync(request, ClientIp, ct));

    [HttpPost("refresh")]
    [EnableRateLimiting(RateLimiterExtensions.SignIn)]
    public async Task<ActionResult<AuthResponse>> Refresh(
        RefreshRequest request,
        CancellationToken ct) =>
        Ok(await auth.RefreshAsync(request.RefreshToken, ClientIp, ct));

    [HttpPost("logout")]
    [Authorize]
    public async Task<IActionResult> Logout(CancellationToken ct)
    {
        await auth.SignOutAsync(CurrentUserId, ct);
        return NoContent();
    }

    private string? ClientIp => HttpContext.Connection.RemoteIpAddress?.ToString();

    private Guid CurrentUserId =>
        Guid.TryParse(User.FindFirstValue("sub"), out var id)
            ? id
            : throw AppException.Unauthorized(ErrorCodes.Unauthorized);
}
