using System.Globalization;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using Giftbox.Application.Abstractions;
using Giftbox.Application.Common;
using Giftbox.Application.Errors;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;

namespace Giftbox.Application.Auth;

/// <summary>
/// Sign-in and registration.
/// </summary>
/// <remarks>
/// Two steps on purpose: proving an identity with Google creates nothing. An
/// account exists only after <see cref="RegisterAsync"/> succeeds, which is
/// also the only place the uniqueness rules are enforced.
/// </remarks>
public sealed partial class AuthService(
    IGoogleTokenValidator google,
    IAppleTokenValidator apple,
    IUserRepository users,
    IRefreshTokenRepository refreshTokens,
    IJwtService jwt,
    Referrals.ReferralService referralService,
    IUnitOfWork unitOfWork)
{
    /// <summary>
    /// Exchanges an Apple identity token for a session.
    /// </summary>
    /// <remarks>
    /// Same two steps as Google, and the same failure: a valid identity with
    /// no account behind it is <c>REGISTRATION_REQUIRED</c>, not an error.
    /// </remarks>
    public async Task<AuthResponse> SignInWithAppleAsync(
        string identityToken,
        string? ip,
        CancellationToken ct)
    {
        var identity = await apple.ValidateAsync(identityToken, ct);
        var user = await users.FindByAppleSubjectAsync(identity.Subject, ct);

        if (user is null || user.IsDeleted)
        {
            throw AppException.NotFound(ErrorCodes.RegistrationRequired);
        }

        if (!user.CanSignIn)
        {
            throw AppException.Unauthorized(ErrorCodes.UserSuspended);
        }

        // No avatar refresh here, unlike Google: Apple has no photo to give.
        return await IssueSessionAsync(user, ip, ct);
    }

    /// <summary>Validates whichever token the caller brought.</summary>
    private Task<ExternalIdentity> ValidateAsync(
        string? provider,
        string idToken,
        CancellationToken ct) =>
        string.Equals(provider, "apple", StringComparison.OrdinalIgnoreCase)
            ? apple.ValidateAsync(idToken, ct)
            : google.ValidateAsync(idToken, ct);

    /// <summary>
    /// Exchanges a Google ID token for a session.
    /// </summary>
    /// <exception cref="AppException">
    /// <c>REGISTRATION_REQUIRED</c> when the identity is valid but has no
    /// account yet. The client then collects a phone number and calls
    /// <see cref="RegisterAsync"/>.
    /// </exception>
    public async Task<AuthResponse> SignInWithGoogleAsync(
        string idToken,
        string? ip,
        CancellationToken ct)
    {
        var identity = await google.ValidateAsync(idToken, ct);
        var user = await users.FindByGoogleSubjectAsync(identity.Subject, ct);

        if (user is null || user.IsDeleted)
        {
            throw AppException.NotFound(ErrorCodes.RegistrationRequired);
        }

        if (!user.CanSignIn)
        {
            throw AppException.Unauthorized(ErrorCodes.UserSuspended);
        }

        // Google rotates the photo URL, so a cached one goes stale and starts
        // 404ing. Refreshed only while the account is still showing it: once
        // the user has uploaded or removed a photo, that is their decision and
        // sign-in does not get to overrule it.
        if (user.AvatarMediaId is null &&
            !string.IsNullOrEmpty(user.AvatarUrl) &&
            !string.IsNullOrEmpty(identity.PictureUrl) &&
            user.AvatarUrl != identity.PictureUrl)
        {
            user.AvatarUrl = identity.PictureUrl;
            user.UpdatedAt = DateTimeOffset.UtcNow;
            await unitOfWork.SaveChangesAsync(ct);
        }

        return await IssueSessionAsync(user, ip, ct);
    }

    /// <summary>The only call that creates an account.</summary>
    public async Task<AuthResponse> RegisterAsync(
        RegisterRequest request,
        string? ip,
        CancellationToken ct)
    {
        var identity = await ValidateAsync(request.Provider, request.IdToken, ct);

        var existing = identity.Provider == IdentityProvider.Apple
            ? await users.FindByAppleSubjectAsync(identity.Subject, ct)
            : await users.FindByGoogleSubjectAsync(identity.Subject, ct);

        if (existing is not null && !existing.IsDeleted)
        {
            throw AppException.Conflict(ErrorCodes.AccountAlreadyExists);
        }

        var username = NormalizeUsername(request.Username);
        if (!IsValidUsername(username))
        {
            throw AppException.BadRequest(ErrorCodes.UsernameInvalid);
        }

        var displayName = request.DisplayName.Trim();
        if (displayName.Length is < 2 or > 60)
        {
            throw AppException.BadRequest(ErrorCodes.DisplayNameInvalid);
        }

        // Optional. An empty field is somebody declining to give a number,
        // which is their right and costs the app nothing — but a field filled
        // in badly is still a mistake worth naming.
        string? phone = null;
        if (!string.IsNullOrWhiteSpace(request.PhoneNumber))
        {
            phone = NormalizePhone(request.PhoneNumber!);
            if (!IsValidPhone(phone))
            {
                throw AppException.BadRequest(ErrorCodes.PhoneInvalid);
            }

            // One number, one account — checked here and enforced again by a
            // unique index, so a race loses at the database rather than
            // creating a duplicate. Accounts with no number are not in the
            // comparison at all: Postgres lets NULLs repeat.
            if (await users.PhoneExistsAsync(phone, ct))
            {
                throw AppException.Conflict(ErrorCodes.PhoneAlreadyRegistered);
            }
        }

        if (await users.UsernameExistsAsync(username, null, ct))
        {
            throw AppException.Conflict(ErrorCodes.UsernameTaken);
        }

        // Optional here and mandatory in the app, which is not a contradiction
        // but the difference between a rule and a hole. The registration
        // screen will not let anybody past without answering; the server
        // accepts a missing answer so that a build shipped before this
        // existed can still finish signing somebody up. They land in the
        // unanswered bucket and are asked once, on next launch, like every
        // account that predates the question.
        var gender = WireEnum.ParseOptional<Gender>(
            request.Gender,
            ErrorCodes.GenderInvalid);

        var birthDate = ParseBirthDate(request.BirthDate);

        // Checked before the account exists, so a mistyped code fails the
        // form field instead of half-creating a user. The field is optional;
        // present-but-wrong is refused rather than silently ignored, because
        // silently ignoring it cheats the newcomer of the bonus they were
        // promised and typed the code to get.
        if (!string.IsNullOrWhiteSpace(request.ReferralCode))
        {
            await referralService.ValidateCodeAsync(request.ReferralCode, ct);
        }

        var user = new User
        {
            // Exactly one of these is set, and which one is simply the door
            // the person walked through.
            GoogleSubject = identity.Provider == IdentityProvider.Google
                ? identity.Subject
                : null,
            AppleSubject = identity.Provider == IdentityProvider.Apple
                ? identity.Subject
                : null,
            Email = identity.Email,
            Username = username,
            DisplayName = displayName,
            PhoneNumber = phone,
            FriendCode = await GenerateFriendCodeAsync(username, ct),
            AvatarUrl = identity.PictureUrl,
            Gender = gender,
            BirthDate = birthDate
        };

        await users.AddAsync(user, ct);
        await unitOfWork.SaveChangesAsync(ct);

        // After the account exists, and never fatal: the person signed up,
        // and "we could not pay the bonus" is our incident, not their error.
        if (!string.IsNullOrWhiteSpace(request.ReferralCode))
        {
            await referralService.ApplyAsync(user.Id, request.ReferralCode, ct);
        }

        return await IssueSessionAsync(user, ip, ct);
    }

    /// <summary>
    /// Rotates a refresh token.
    /// </summary>
    /// <remarks>
    /// Presenting a token that was already exchanged means someone has a copy,
    /// so the entire chain for that user is revoked rather than just the one
    /// token.
    /// </remarks>
    public async Task<AuthResponse> RefreshAsync(
        string refreshToken,
        string? ip,
        CancellationToken ct)
    {
        var hash = jwt.Hash(refreshToken);
        var stored = await refreshTokens.FindByHashAsync(hash, ct);

        if (stored is null)
        {
            throw AppException.Unauthorized(ErrorCodes.InvalidRefreshToken);
        }

        if (stored.IsRevoked)
        {
            await refreshTokens.RevokeChainAsync(stored.UserId, ct);
            await unitOfWork.SaveChangesAsync(ct);
            throw AppException.Unauthorized(ErrorCodes.InvalidRefreshToken);
        }

        if (!stored.IsActive)
        {
            throw AppException.Unauthorized(ErrorCodes.InvalidRefreshToken);
        }

        var user = stored.User ?? await users.FindByIdAsync(stored.UserId, ct);
        if (user is null || !user.CanSignIn)
        {
            throw AppException.Unauthorized(ErrorCodes.Unauthorized);
        }

        var (token, newHash) = jwt.CreateRefreshToken();
        stored.RevokedAt = DateTimeOffset.UtcNow;
        stored.ReplacedByTokenHash = newHash;

        await refreshTokens.AddAsync(
            new RefreshToken
            {
                UserId = user.Id,
                TokenHash = newHash,
                ExpiresAt = DateTimeOffset.UtcNow.Add(jwt.RefreshTokenLifetime),
                CreatedByIp = ip
            },
            ct);
        await unitOfWork.SaveChangesAsync(ct);

        return BuildResponse(user, jwt.CreateAccessToken(user), token);
    }

    public async Task SignOutAsync(Guid userId, CancellationToken ct)
    {
        await refreshTokens.RevokeChainAsync(userId, ct);
        await unitOfWork.SaveChangesAsync(ct);
    }

    private async Task<AuthResponse> IssueSessionAsync(
        User user,
        string? ip,
        CancellationToken ct)
    {
        var (token, hash) = jwt.CreateRefreshToken();
        await refreshTokens.AddAsync(
            new RefreshToken
            {
                UserId = user.Id,
                TokenHash = hash,
                ExpiresAt = DateTimeOffset.UtcNow.Add(jwt.RefreshTokenLifetime),
                CreatedByIp = ip
            },
            ct);
        await unitOfWork.SaveChangesAsync(ct);

        return BuildResponse(user, jwt.CreateAccessToken(user), token);
    }

    private AuthResponse BuildResponse(User user, string access, string refresh) =>
        new(
            UserMapper.ToResponse(user),
            access,
            refresh,
            jwt.AccessTokenLifetimeSeconds);

    /// <summary>Public, easy to read aloud, and not the database id.</summary>
    private async Task<string> GenerateFriendCodeAsync(
        string username,
        CancellationToken ct)
    {
        // No I, O, 0 or 1: they are the characters people mistype.
        const string alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
        var prefix = new string(username
            .Where(char.IsLetterOrDigit)
            .Take(6)
            .ToArray())
            .ToUpperInvariant();
        if (prefix.Length < 3) prefix = prefix.PadRight(3, 'X');

        for (var attempt = 0; attempt < 12; attempt++)
        {
            var suffix = string.Concat(
                Enumerable.Range(0, 4)
                    .Select(_ => alphabet[RandomNumberGenerator.GetInt32(alphabet.Length)]));
            var code = $"{prefix}-{suffix}";
            if (!await users.FriendCodeExistsAsync(code, ct)) return code;
        }

        // Vanishingly unlikely; fall back to something certainly unique.
        return $"{prefix}-{Guid.NewGuid().ToString("N")[..6].ToUpperInvariant()}";
    }

    public static string NormalizeUsername(string value) =>
        value.Trim().ToLowerInvariant();

    public static bool IsValidUsername(string username) =>
        username.Length is >= 3 and <= 20 && UsernamePattern().IsMatch(username);

    /// <summary>
    /// Proves the person asking is the person the account belongs to.
    /// </summary>
    /// <remarks>
    /// A session token is not enough for deletion: it proves somebody holds
    /// the phone, not that they own the identity — a borrowed unlocked phone
    /// can press a red button. The delete screen's own label promises
    /// "continue and verify", and until this existed the verifying half was
    /// a lie: it deleted on the tap.
    /// <para>
    /// The proof is a fresh provider token whose subject matches the one
    /// stored at registration. Wrong provider, stale token, or somebody
    /// else's account all fail here and delete nothing.
    /// </para>
    /// </remarks>
    public async Task VerifyOwnershipAsync(
        Guid userId,
        string? idToken,
        CancellationToken ct)
    {
        if (string.IsNullOrWhiteSpace(idToken))
        {
            throw AppException.Forbidden(ErrorCodes.ReauthRequired);
        }

        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.NotFound(ErrorCodes.UserNotFound);

        // Validated against the provider the account actually uses; the
        // request's own claim about which provider it is carries no weight.
        // Anything the validator refuses — malformed, expired, wrong keys —
        // is one answer here: prove it again. A 500 for a bad token would be
        // reporting our surprise instead of their problem.
        ExternalIdentity identity;
        try
        {
            identity = user.GoogleSubject is not null
                ? await google.ValidateAsync(idToken, ct)
                : await apple.ValidateAsync(idToken, ct);
        }
        catch (AppException)
        {
            throw;
        }
        catch (Exception)
        {
            throw AppException.Forbidden(ErrorCodes.ReauthRequired);
        }

        var expected = user.GoogleSubject ?? user.AppleSubject;
        if (identity.Subject != expected)
        {
            throw AppException.Forbidden(ErrorCodes.ReauthMismatch);
        }
    }

    /// <summary>
    /// The birthday given at registration, checked against the age limit.
    /// </summary>
    /// <remarks>
    /// Optional for the same reason <c>Gender</c> is: a build shipped before
    /// the question existed can still finish signing somebody up, and those
    /// accounts are asked once on next launch rather than being locked out by
    /// an app update. What is not optional is the answer once it is given —
    /// an unreadable date or one under the limit is refused here, because the
    /// app drawing the same line only saves the person a screen. A client is
    /// a messenger, not a gate.
    /// </remarks>
    private static DateOnly? ParseBirthDate(string? value)
    {
        if (string.IsNullOrWhiteSpace(value)) return null;

        if (!DateOnly.TryParseExact(
                value.Trim(),
                "yyyy-MM-dd",
                CultureInfo.InvariantCulture,
                DateTimeStyles.None,
                out var birth))
        {
            throw AppException.BadRequest(ErrorCodes.BirthDateInvalid);
        }

        // Istanbul, the same clock every other derived day in this codebase is
        // stamped with. A birthday is a date, and which date it is today
        // depends on where you are standing.
        var today = Quotas.Today(DateTimeOffset.UtcNow);

        // A date after today is not a birthday, and 1899 is not one either.
        if (birth > today || birth.Year < 1900)
        {
            throw AppException.BadRequest(ErrorCodes.BirthDateInvalid);
        }

        if (AgeOn(birth, today) < MinimumAge)
        {
            throw AppException.BadRequest(ErrorCodes.BirthDateTooYoung);
        }

        return birth;
    }

    /// <summary>How old somebody has to be to have an account here.</summary>
    /// <remarks>
    /// Eighteen rather than the thirteen a social app could argue for.
    /// Discover deals strangers by the half of the map they are not in, and
    /// the messaging that follows is private; that is an adult product, and
    /// the rating has to match what the app does rather than what is cheapest
    /// to declare.
    /// </remarks>
    public const int MinimumAge = 18;

    /// <summary>Whole years, counting the birthday that has not arrived.</summary>
    public static int AgeOn(DateOnly birth, DateOnly today)
    {
        var age = today.Year - birth.Year;
        if (birth > today.AddYears(-age)) age--;
        return age;
    }

    public static string NormalizePhone(string value)
    {
        var digits = new string(value.Where(char.IsDigit).ToArray());
        return string.IsNullOrEmpty(digits) ? string.Empty : $"+{digits}";
    }

    public static bool IsValidPhone(string phone) =>
        PhonePattern().IsMatch(phone);

    [GeneratedRegex("^[a-z][a-z0-9_]*$")]
    private static partial Regex UsernamePattern();

    [GeneratedRegex(@"^\+[1-9]\d{6,14}$")]
    private static partial Regex PhonePattern();
}
