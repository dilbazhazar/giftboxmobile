namespace Giftbox.Contracts;

/// <summary>
/// Wire shapes shared with the Flutter client. Changing a property name here
/// is a breaking API change; add rather than rename.
/// </summary>
public record GoogleSignInRequest(string IdToken);

public record RegisterRequest(
    string IdToken,
    string DisplayName,
    string Username,
    string PhoneNumber,
    string? AvatarBase64);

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
    bool SharesPresence);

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

public record UpdateProfileRequest(string DisplayName, string Username);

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
