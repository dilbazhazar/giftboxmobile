namespace Giftbox.Contracts;

public record CreateGiftboxRequest(
    double Latitude,
    double Longitude,
    string? Caption,
    List<string> MediaIds,
    string? IconId,
    string? City = null);

public record OpenGiftboxRequest(double Latitude, double Longitude);

/// <summary>
/// Who left a Giftbox, and where the finder stands with them.
/// </summary>
/// <remarks>
/// <paramref name="State"/> carries the whole relationship rather than a
/// boolean: the finder's button has four possible faces — add, waiting,
/// accept, already friends — and a bool can only draw two of them.
/// </remarks>
public record GiftboxCreatorResponse(
    string Id,
    string Username,
    string? DisplayName,
    MediaResponse? Avatar,
    bool IsFriend,
    string State);

/// <summary>Somebody who opened a Giftbox.</summary>
/// <remarks>
/// The identity fields are nullable and absent together, the same way profile
/// visitors are: a free owner is told that somebody opened it and when, and is
/// not told who. Withholding it here rather than blurring it in the app is what
/// makes the paywall real — a name in the response body is a name anybody can
/// read, whatever is drawn over it.
/// </remarks>
public record GiftboxViewerResponse(
    string? Id,
    string? Username,
    string? DisplayName,
    MediaResponse? Avatar,
    DateTimeOffset OpenedAt,
    bool IsPremium,
    bool Hidden);

public record GiftboxResponse(
    string Id,
    GiftboxCreatorResponse Creator,
    double Latitude,
    double Longitude,
    DateTimeOffset CreatedAt,
    DateTimeOffset ExpiresAt,
    int DistanceMeters,
    bool CanOpen,
    bool IsMine,
    string? Caption,
    string IconId,
    bool IsPremiumCreator,
    List<MediaResponse> Media,
    int ViewCount,
    List<GiftboxViewerResponse> Viewers,
    bool ViewersLocked);

public record GiftboxListResponse(List<GiftboxResponse> Items, string? NextCursor);

public record MediaUploadSessionResponse(
    string MediaId,
    string UploadUrl,
    DateTimeOffset ExpiresAt);

public record CompleteMediaRequest(string MediaId);
