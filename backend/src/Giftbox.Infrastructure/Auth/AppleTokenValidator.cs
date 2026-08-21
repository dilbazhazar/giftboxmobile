using System.Text.Json;
using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.JsonWebTokens;
using Microsoft.IdentityModel.Tokens;

namespace Giftbox.Infrastructure.Auth;

public sealed class AppleAuthOptions
{
    public const string SectionName = "AppleAuth";

    /// <summary>
    /// Every client id that may legitimately appear in a token's <c>aud</c>:
    /// the iOS bundle id, plus any Services ID if the web flow is ever added.
    /// </summary>
    public List<string> AllowedAudiences { get; set; } = [];

    public string Issuer { get; set; } = "https://appleid.apple.com";

    public string KeysUrl { get; set; } = "https://appleid.apple.com/auth/keys";

    /// <summary>How long Apple's public keys are held before refetching.</summary>
    public TimeSpan KeyCacheDuration { get; set; } = TimeSpan.FromHours(12);
}

/// <summary>
/// Verifies Apple identity tokens.
/// </summary>
/// <remarks>
/// The security boundary of Sign in with Apple, and written out by hand
/// because Apple publishes no server SDK — there is only a JWKS endpoint and
/// a specification.
/// <para>
/// Four things are checked and all four matter. The signature, against
/// Apple's published keys, proves Apple minted it. The issuer proves it came
/// from Apple's own service rather than something that borrowed a key id. The
/// expiry keeps a captured token from being replayed forever. And the
/// audience is pinned to our bundle id, because a token minted for a
/// *different* app would otherwise pass every other check and let anyone sign
/// in as anyone.
/// </para>
/// </remarks>
public sealed class AppleTokenValidator(
    IOptions<AppleAuthOptions> options,
    IHttpClientFactory httpClientFactory,
    ILogger<AppleTokenValidator> logger) : IAppleTokenValidator
{
    private readonly AppleAuthOptions _options = options.Value;
    private readonly SemaphoreSlim _keyLock = new(1, 1);

    private IReadOnlyList<JsonWebKey> _keys = [];
    private DateTimeOffset _keysFetchedAt = DateTimeOffset.MinValue;

    public async Task<ExternalIdentity> ValidateAsync(
        string identityToken,
        CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(identityToken))
        {
            throw AppException.Unauthorized(ErrorCodes.InvalidIdToken, "Empty token.");
        }

        if (_options.AllowedAudiences.Count == 0)
        {
            // Refusing is the safe failure: accepting any audience would make
            // the whole check meaningless.
            logger.LogError("AppleAuth:AllowedAudiences is empty; refusing every sign-in.");
            throw AppException.Unauthorized(ErrorCodes.InvalidIdToken, "Server misconfigured.");
        }

        var result = await ValidateAgainstKeysAsync(identityToken, refreshed: false, ct);

        // Apple rotates its keys, and a token signed with one we have never
        // seen is the expected outcome the first time that happens — not an
        // attack. One forced refetch tells the two apart.
        if (!result.IsValid && result.Exception is SecurityTokenSignatureKeyNotFoundException)
        {
            logger.LogInformation("Unknown Apple key id; refetching Apple's keys.");
            result = await ValidateAgainstKeysAsync(identityToken, refreshed: true, ct);
        }

        if (!result.IsValid)
        {
            logger.LogWarning(
                "Rejected Apple identity token: {Reason}",
                result.Exception?.Message);
            throw AppException.Unauthorized(ErrorCodes.InvalidIdToken);
        }

        var token = (JsonWebToken)result.SecurityToken;

        var subject = token.Subject;
        if (string.IsNullOrWhiteSpace(subject))
        {
            throw AppException.Unauthorized(ErrorCodes.InvalidIdToken, "Token lacks subject.");
        }

        token.TryGetClaim("email", out var emailClaim);
        var email = emailClaim?.Value;

        if (string.IsNullOrWhiteSpace(email))
        {
            // Apple only includes the address when the person shared it, and
            // an account has to have one. Refusing here is honest: we cannot
            // create an account we could never contact, and inventing an
            // address would make the column a lie.
            throw AppException.Unauthorized(
                ErrorCodes.InvalidIdToken,
                "Token lacks email.");
        }

        // "Is it verified" means something different here than with Google: a
        // private relay address is verified by Apple and forwards to a real
        // inbox. Both kinds are fine; an unverified one is not.
        if (token.TryGetClaim("email_verified", out var verified) &&
            !IsTrue(verified.Value))
        {
            throw AppException.Unauthorized(
                ErrorCodes.InvalidIdToken,
                "Email is not verified.");
        }

        return new ExternalIdentity(
            IdentityProvider.Apple,
            subject,
            email,
            // Apple never puts a name in the token, and no photo exists at
            // all. Registration asks the person directly.
            Name: null,
            PictureUrl: null);
    }

    private async Task<TokenValidationResult> ValidateAgainstKeysAsync(
        string identityToken,
        bool refreshed,
        CancellationToken ct)
    {
        var keys = await KeysAsync(force: refreshed, ct);

        return await new JsonWebTokenHandler().ValidateTokenAsync(
            identityToken,
            new TokenValidationParameters
            {
                ValidIssuer = _options.Issuer,
                ValidAudiences = _options.AllowedAudiences,
                IssuerSigningKeys = keys,
                ValidateIssuer = true,
                ValidateAudience = true,
                ValidateLifetime = true,
                ValidateIssuerSigningKey = true,
                // Apple's tokens are short-lived and clocks are not perfect.
                ClockSkew = TimeSpan.FromMinutes(2)
            });
    }

    private async Task<IReadOnlyList<JsonWebKey>> KeysAsync(
        bool force,
        CancellationToken ct)
    {
        var fresh = DateTimeOffset.UtcNow - _keysFetchedAt < _options.KeyCacheDuration;
        if (!force && fresh && _keys.Count > 0) return _keys;

        await _keyLock.WaitAsync(ct);
        try
        {
            // Someone else may have refetched while this call waited.
            fresh = DateTimeOffset.UtcNow - _keysFetchedAt < _options.KeyCacheDuration;
            if (!force && fresh && _keys.Count > 0) return _keys;

            var client = httpClientFactory.CreateClient(nameof(AppleTokenValidator));
            var json = await client.GetStringAsync(_options.KeysUrl, ct);

            using var document = JsonDocument.Parse(json);
            var keys = new List<JsonWebKey>();
            foreach (var element in document.RootElement.GetProperty("keys").EnumerateArray())
            {
                keys.Add(new JsonWebKey(element.GetRawText()));
            }

            if (keys.Count == 0)
            {
                logger.LogError("Apple returned no signing keys.");
                // Keeping the previous set is better than having none: a
                // momentary bad answer should not lock everyone out.
                return _keys;
            }

            _keys = keys;
            _keysFetchedAt = DateTimeOffset.UtcNow;
            return _keys;
        }
        catch (Exception e) when (e is not OperationCanceledException)
        {
            logger.LogError(e, "Could not fetch Apple's signing keys.");
            return _keys;
        }
        finally
        {
            _keyLock.Release();
        }
    }

    private static bool IsTrue(string value) =>
        // Apple sends this as the string "true" rather than a boolean.
        string.Equals(value, "true", StringComparison.OrdinalIgnoreCase);
}
