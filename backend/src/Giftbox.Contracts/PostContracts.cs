namespace Giftbox.Contracts;

public record CreatePostRequest(List<string> MediaIds, string? Caption);

public record PostAuthorResponse(
    string Id,
    string Username,
    string? DisplayName,
    MediaResponse? Avatar,
    bool IsPremium);

/// <summary>
/// A Post as the caller sees it.
/// </summary>
/// <remarks>
/// <paramref name="LikedByMe"/> is answered by the server rather than
/// remembered by the client: a heart that stays filled only until the app is
/// reinstalled is not a record of anything.
/// </remarks>
public record PostResponse(
    string Id,
    PostAuthorResponse Author,
    string? Caption,
    DateTimeOffset CreatedAt,
    List<MediaResponse> Media,
    int LikeCount,
    bool LikedByMe,
    bool IsMine);

public record PostListResponse(List<PostResponse> Items, string? NextCursor);

/// <summary>The result of liking or unliking, so the client can settle on it.</summary>
public record PostLikeResponse(string Id, int LikeCount, bool LikedByMe);
