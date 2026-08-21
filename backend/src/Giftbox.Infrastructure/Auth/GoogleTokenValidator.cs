using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Google.Apis.Auth;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace Giftbox.Infrastructure.Auth;

public sealed class GoogleAuthOptions
{
    public const string SectionName = "GoogleAuth";

    /// <summary>
    /// Every client id that may legitimately appear in an ID token's
    /// <c>aud</c>: the web/server client (Android sends this as
    /// <c>serverClientId</c>), plus the iOS client.
    /// </summary>
    public List<string> AllowedAudiences { get; set; } = [];
}

/// <summary>
/// Verifies Google ID tokens.
/// </summary>
/// <remarks>
/// This is the security boundary of sign-in. The library checks the signature
/// against Google's rotating keys, the issuer, and the expiry; we additionally
/// pin the audience, because a token minted for a *different* application
/// would otherwise be perfectly valid and let anyone impersonate a user.
/// </remarks>
public sealed class GoogleTokenValidator(
    IOptions<GoogleAuthOptions> options,
    ILogger<GoogleTokenValidator> logger) : IGoogleTokenValidator
{
    private readonly GoogleAuthOptions _options = options.Value;

    public async Task<ExternalIdentity> ValidateAsync(string idToken, CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(idToken))
        {
            throw AppException.Unauthorized(ErrorCodes.InvalidIdToken, "Empty token.");
        }

        if (_options.AllowedAudiences.Count == 0)
        {
            // Refusing is the safe failure: accepting any audience would make
            // the whole check meaningless.
            logger.LogError("GoogleAuth:AllowedAudiences is empty; refusing every sign-in.");
            throw AppException.Unauthorized(ErrorCodes.InvalidIdToken, "Server misconfigured.");
        }

        GoogleJsonWebSignature.Payload payload;
        try
        {
            payload = await GoogleJsonWebSignature.ValidateAsync(
                idToken,
                new GoogleJsonWebSignature.ValidationSettings
                {
                    Audience = _options.AllowedAudiences
                });
        }
        catch (InvalidJwtException e)
        {
            logger.LogWarning("Rejected Google ID token: {Reason}", e.Message);
            throw AppException.Unauthorized(ErrorCodes.InvalidIdToken);
        }

        if (string.IsNullOrWhiteSpace(payload.Subject) ||
            string.IsNullOrWhiteSpace(payload.Email))
        {
            throw AppException.Unauthorized(ErrorCodes.InvalidIdToken, "Token lacks subject or email.");
        }

        // An unverified email means Google itself does not vouch for it.
        if (payload.EmailVerified is false)
        {
            throw AppException.Unauthorized(ErrorCodes.InvalidIdToken, "Email is not verified.");
        }

        return new ExternalIdentity(
            IdentityProvider.Google,
            payload.Subject,
            payload.Email,
            payload.Name,
            payload.Picture);
    }
}
