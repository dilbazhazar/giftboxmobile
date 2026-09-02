namespace Giftbox.Contracts;

/// <summary>
/// Wire shapes shared with the Flutter client. Changing a property name here
/// is a breaking API change; add rather than rename.
/// </summary>
public record GoogleSignInRequest(string IdToken);

/// <summary>The identity token Apple handed the device.</summary>
public record AppleSignInRequest(string IdToken);

/// <summary>
/// Everything needed to create an account, whichever door the person came
/// through.
/// </summary>
/// <remarks>
/// <paramref name="Provider"/> defaults to Google so that an older client,
/// which does not know the field exists, keeps working unchanged.
/// </remarks>
public record RegisterRequest(
    string IdToken,
    string DisplayName,
    string Username,
    string? PhoneNumber,
    string? AvatarBase64,
    string? Provider = null,
    string? Gender = null,
    string? BirthDate = null,
    string? ReferralCode = null);

/// <summary>The campaign as it stands. Anonymous: registration shows it.</summary>
public record ReferralConfigResponse(
    int ReferrerReward,
    int InviteeReward,
    int MaxUses);

/// <summary>One person who came in on the caller's code.</summary>
public record ReferralInviteeResponse(
    string Id,
    string DisplayName,
    MediaResponse? Avatar,
    DateTimeOffset JoinedAt);

/// <summary>The caller's own referral page.</summary>
public record ReferralMineResponse(
    string Code,
    int Used,
    int MaxUses,
    int ReferrerReward,
    int InviteeReward,
    List<ReferralInviteeResponse> Invitees);

/// <summary>
/// Proof, again, before the one action that cannot be undone.
/// </summary>
public record DeleteAccountRequest(string IdToken, string? Provider = null);

public record RefreshRequest(string RefreshToken);

public record AuthResponse(
    UserResponse User,
    string AccessToken,
    string RefreshToken,
    int ExpiresInSeconds);

public record UserResponse(
    string Id,
    string Username,
    string DisplayName,
    string FriendCode,
    string? Email,
    string? PhoneNumber,
    MediaResponse? Avatar,
    string? Bio,
    bool IsPremium,
    int PostCount,
    int FriendCount,
    int GiftboxCount,
    bool SharesPresence,
    string? Gender = null,
    string? BirthDate = null,
    string? Provider = null);

/// <summary>The one and only time an account answers this.</summary>
public record SetGenderRequest(string Gender);

/// <summary>
/// Media as the client models it. Only <c>cloudflareImageId</c> is persisted;
/// <c>directUrl</c> carries a provider photo we did not upload ourselves.
/// </summary>
public record MediaResponse(
    string Id,
    string Type,
    string Visibility,
    string? CloudflareImageId,
    string? DirectUrl,
    int? Width,
    int? Height);

public record UpdateProfileRequest(
    string DisplayName,
    string Username,
    string? Bio = null);

public record UsernameAvailabilityResponse(string Username, bool Available);

/// <summary>
/// RFC 7807 Problem Details plus a stable <c>code</c>. The client maps the
/// code to a localized message; the human-readable fields are for logs and
/// developers, never for the UI.
/// </summary>
public record ApiProblem(
    string Type,
    string Title,
    int Status,
    string Code,
    string? Detail,
    string? TraceId);
