namespace Giftbox.Contracts;

public record CreateGiftboxRequest(
    double Latitude,
    double Longitude,
    string? Caption,
    List<string> MediaIds,
    string? IconId);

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

public record GiftboxViewerResponse(
    string Id,
    string Username,
    MediaResponse? Avatar,
    DateTimeOffset OpenedAt,
    bool IsPremium);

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
    List<GiftboxViewerResponse> Viewers);

public record GiftboxListResponse(List<GiftboxResponse> Items, string? NextCursor);

public record MediaUploadSessionResponse(
    string MediaId,
    string UploadUrl,
    DateTimeOffset ExpiresAt);

public record CompleteMediaRequest(string MediaId);
