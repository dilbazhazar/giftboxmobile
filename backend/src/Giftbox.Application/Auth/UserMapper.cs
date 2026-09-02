using Giftbox.Contracts;
using Giftbox.Domain.Entities;

namespace Giftbox.Application.Auth;

/// <summary>
/// Domain to wire.
/// </summary>
/// <remarks>
/// Contact details are only ever returned to their owner, so this mapper is
/// used for <c>/users/me</c>; other people's profiles get a narrower shape.
/// </remarks>
public static class UserMapper
{
    /// <summary>
    /// The caller's own profile.
    /// </summary>
    /// <remarks>
    /// The counts are passed in rather than looked up here: a mapper that
    /// queries is a mapper that runs three queries every time someone signs
    /// in, including on paths that never show a number.
    /// </remarks>
    public static UserResponse ToResponse(
        User user,
        int friendCount = 0,
        int giftboxCount = 0,
        int postCount = 0) => new(
        user.Id.ToString(),
        user.Username,
        user.DisplayName,
        user.FriendCode,
        user.Email,
        user.PhoneNumber,
        ToAvatar(user),
        user.Bio,
        user.IsPremium,
        postCount,
        friendCount,
        giftboxCount,
        user.SharesPresence,
        user.Gender?.ToString().ToUpperInvariant(),
        user.BirthDate?.ToString("yyyy-MM-dd"),
        // Which door the account came through, so the app knows which sheet
        // to reopen when something has to be proven again.
        user.GoogleSubject is not null ? "GOOGLE" : "APPLE");

    /// <summary>
    /// The stored image if the user picked one, otherwise the provider photo
    /// they arrived with. Both come back in the same media shape, so the
    /// client has exactly one thing to render.
    /// </summary>
    private static MediaResponse? ToAvatar(User user) =>
        MediaAssets.MediaMapper.ToResponse(user);
}
