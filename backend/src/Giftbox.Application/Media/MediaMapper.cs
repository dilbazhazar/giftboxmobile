using Giftbox.Contracts;
using Giftbox.Domain.Entities;

namespace Giftbox.Application.MediaAssets;

public static class MediaMapper
{
    public static MediaResponse? ToResponse(Media? media)
    {
        if (media is null || !media.IsUsable) return null;
        return new MediaResponse(
            media.Id.ToString(),
            media.Type.ToString().ToUpperInvariant(),
            media.Visibility.ToString().ToUpperInvariant(),
            media.CloudflareImageId,
            // Storage that is not Cloudflare is served from our own origin.
            media.CloudflareImageId is null && media.StorageKey is not null
                ? $"/media/{media.StorageKey}"
                : null,
            media.Width,
            media.Height);
    }

    /// <summary>A user's avatar, in the same media shape.</summary>
    public static MediaResponse? ToResponse(User? user)
    {
        if (user is null) return null;
        if (user.Avatar is not null) return ToResponse(user.Avatar);

        return string.IsNullOrEmpty(user.AvatarUrl)
            ? null
            : new MediaResponse(
                user.AvatarUrl,
                "AVATAR",
                "PUBLIC",
                CloudflareImageId: null,
                user.AvatarUrl,
                Width: null,
                Height: null);
    }
}
