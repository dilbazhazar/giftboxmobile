using Giftbox.Application.Abstractions;
using Giftbox.Application.Common;
using Giftbox.Application.Errors;
using Giftbox.Application.Notifications;
using Giftbox.Application.MediaAssets;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;
using NetTopologySuite.Geometries;

namespace Giftbox.Application.Giftboxes;

/// <summary>
/// Access radius, in metres.
/// </summary>
/// <remarks>
/// This is the *viewer's* entitlement — what they may open — not a property of
/// the Giftbox. It is derived here, on the server, from the subscription. A
/// radius sent by a client is ignored.
/// </remarks>
public static class AccessRadius
{
    public const int Free = 1000;
    public const int Premium = 30_000;

    /// <summary>How far the map reaches, for everybody.</summary>
    /// <remarks>
    /// The same distance whether or not somebody pays, because what premium
    /// buys is the reach to open a Giftbox, not the ability to know one is
    /// there. A free map that stopped at the free radius showed an empty city
    /// and made the paid one look like a different product rather than the
    /// same one with the walls moved.
    /// <para>
    /// Set to <see cref="Premium"/> on purpose: a free reader sees exactly
    /// what a subscription would let them open, which is a far better argument
    /// for it than any sentence on the paywall.
    /// </para>
    /// </remarks>
    public const int Map = Premium;

    public static int For(User user) => user.IsPremium ? Premium : Free;
}

public sealed class GiftboxService(
    IGiftboxRepository giftboxes,
    IFriendshipRepository friendships,
    IUserRepository users,
    IMediaRepository media,
    IUnitOfWork unitOfWork)
{
    /// <summary>Giftboxes the viewer may see, nearest first.</summary>
    public async Task<GiftboxListResponse> NearbyAsync(
        Guid userId,
        double latitude,
        double longitude,
        string? creatorGender,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.Unauthorized(ErrorCodes.Unauthorized);

        ValidateCoordinates(latitude, longitude);

        var radius = AccessRadius.For(user);

        // Everything within the map's reach, not within the reader's. A locked
        // pin is the point: seeing one you cannot open yet is what makes people
        // walk, and on a free account it is also the only honest way to show
        // what the subscription is for.
        //
        // This used to be five times the reader's own radius, which meant a
        // free map stopped at five kilometres and a paid one at a hundred and
        // fifty. Two people standing together saw different cities.
        var results = await giftboxes.NearbyAsync(
            userId,
            latitude,
            longitude,
            AccessRadius.Map,
            100,
            // Free for everybody, and only ever the half of the map the reader
            // is not in — there is no "only people like me" here, because a
            // map that can be narrowed to one's own side is a map that can be
            // used to avoid somebody.
            WireEnum.ParseOptional<Gender>(creatorGender, ErrorCodes.GenderInvalid),
            ct);

        // One query for every creator on the map. Without it the finder's
        // "add friend" button offers to add people they are already friends
        // with, on every pin.
        var creatorIds = results
            .Select(r => r.Giftbox.CreatorId)
            .Distinct()
            .ToList();
        var relationships = await friendships.BetweenAsync(userId, creatorIds, ct);

        var items = results
            .Select(r => Map(
                r.Giftbox,
                r.DistanceMeters,
                radius,
                userId,
                relationships.GetValueOrDefault(r.Giftbox.CreatorId),
                r.ViewCount))
            .ToList();

        return new GiftboxListResponse(items, null);
    }

    /// <summary>The caller's own live Giftboxes, with their reach.</summary>
    public async Task<GiftboxListResponse> MineAsync(
        Guid userId,
        double? latitude,
        double? longitude,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.Unauthorized(ErrorCodes.Unauthorized);

        var rows = await giftboxes.ByCreatorAsync(userId, latitude, longitude, ct);

        return new GiftboxListResponse(
            rows
                .Select(r => Map(
                    r.Giftbox,
                    r.DistanceMeters,
                    AccessRadius.For(user),
                    userId,
                    null,
                    r.ViewCount))
                .ToList(),
            null);
    }

    public async Task<GiftboxResponse> GetAsync(
        Guid userId,
        Guid giftboxId,
        double? latitude,
        double? longitude,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.Unauthorized(ErrorCodes.Unauthorized);

        var giftbox = await giftboxes.FindAsync(giftboxId, ct)
            ?? throw AppException.NotFound(ErrorCodes.GiftboxNotFound);

        // A taken-down Giftbox stays visible to the person who dropped it, so
        // they can see it is gone rather than have it silently vanish. To
        // everyone else it does not exist.
        if (giftbox.Status is GiftboxStatus.Removed or GiftboxStatus.Hidden &&
            giftbox.CreatorId != userId)
        {
            throw AppException.NotFound(ErrorCodes.GiftboxNotFound);
        }

        var distance = latitude is not null && longitude is not null
            ? await giftboxes.DistanceMetersAsync(
                giftboxId, latitude.Value, longitude.Value, ct)
            : int.MaxValue;

        return Map(
            giftbox,
            distance,
            AccessRadius.For(user),
            userId,
            await friendships.FindAsync(userId, giftbox.CreatorId, ct));
    }

    /// <summary>
    /// Opens a Giftbox. This is the authoritative check — the client's
    /// <c>canOpen</c> is a hint for its own UI and is never trusted here.
    /// </summary>
    public async Task<GiftboxResponse> OpenAsync(
        Guid userId,
        Guid giftboxId,
        double latitude,
        double longitude,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.Unauthorized(ErrorCodes.Unauthorized);

        ValidateCoordinates(latitude, longitude);

        var giftbox = await giftboxes.FindAsync(giftboxId, ct)
            ?? throw AppException.NotFound(ErrorCodes.GiftboxNotFound);

        if (giftbox.Status is GiftboxStatus.Removed or GiftboxStatus.Hidden)
        {
            throw AppException.NotFound(ErrorCodes.GiftboxNotFound);
        }

        if (giftbox.IsExpired)
        {
            throw new AppException(ErrorCodes.GiftboxExpired, 410);
        }

        var radius = AccessRadius.For(user);
        var distance = await giftboxes.DistanceMetersAsync(
            giftboxId, latitude, longitude, ct);

        var isMine = giftbox.CreatorId == userId;
        if (!isMine && distance > radius)
        {
            throw new AppException(ErrorCodes.GiftboxOutOfRange, 403);
        }

        // Opening your own Giftbox is not a view; it would make the creator
        // their own first visitor.
        if (!isMine)
        {
            await giftboxes.RecordViewAsync(giftboxId, userId, ct);
            await unitOfWork.SaveChangesAsync(ct);
            giftbox = await giftboxes.FindAsync(giftboxId, ct)!;

            // No notification. This used to ring the creator's phone for every
            // person who walked to a Giftbox, which on a busy one is a phone
            // ringing all afternoon about the same event. Who opened it now
            // lives on the Giftbox itself, where it can be read once and in
            // full rather than arriving a line at a time.
        }

        return Map(
            giftbox!,
            distance,
            radius,
            userId,
            await friendships.FindAsync(userId, giftbox!.CreatorId, ct));
    }

    public async Task<GiftboxResponse> CreateAsync(
        Guid userId,
        CreateGiftboxRequest request,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.Unauthorized(ErrorCodes.Unauthorized);

        ValidateCoordinates(request.Latitude, request.Longitude);

        if (request.MediaIds.Count is < 1 or > 2)
        {
            throw AppException.BadRequest(ErrorCodes.GiftboxMediaCount);
        }

        var caption = request.Caption?.Trim();
        if (caption is { Length: > 280 })
        {
            throw AppException.BadRequest(ErrorCodes.CaptionTooLong);
        }

        var mediaIds = new List<Guid>();
        foreach (var raw in request.MediaIds)
        {
            if (!Guid.TryParse(raw, out var id))
            {
                throw AppException.BadRequest(ErrorCodes.MediaNotFound);
            }

            var item = await media.FindAsync(id, ct);
            // Media must exist, be confirmed, and belong to the caller —
            // otherwise anyone could attach anyone else's photo.
            if (item is null || !item.IsUsable || item.OwnerId != userId)
            {
                throw AppException.BadRequest(ErrorCodes.MediaNotFound);
            }
            mediaIds.Add(id);
        }

        var now = DateTimeOffset.UtcNow;
        var giftbox = new Domain.Entities.Giftbox
        {
            CreatorId = userId,
            // Taken from the request at publish time and never editable after.
            Location = new Point(request.Longitude, request.Latitude) { SRID = 4326 },
            Caption = string.IsNullOrWhiteSpace(caption) ? null : caption,
            IconId = string.IsNullOrWhiteSpace(request.IconId) ? "basic" : request.IconId!,
            // Copied off the account rather than read through it later. The
            // map filter runs over every box in a thirty-kilometre circle on
            // every pan, and a join to users for one enum is a join paid for
            // thousands of times a minute.
            CreatorGender = user.Gender,
            // Whatever the phone's own geocoder made of the coordinates. Only
            // ever shown by Discover, and only because Discover is not allowed
            // to show the pin.
            City = City(request.City),
            CreatedAt = now,
            // Always 24 hours. The client cannot ask for longer.
            ExpiresAt = now.AddHours(Domain.Entities.Giftbox.LifetimeHours)
        };

        for (var i = 0; i < mediaIds.Count; i++)
        {
            giftbox.Media.Add(new GiftboxMedia
            {
                MediaId = mediaIds[i],
                Position = i
            });
        }

        await giftboxes.AddAsync(giftbox, ct);
        await unitOfWork.SaveChangesAsync(ct);

        var created = await giftboxes.FindAsync(giftbox.Id, ct)!;
        return Map(created!, 0, AccessRadius.For(user), userId);
    }

    public async Task DeleteAsync(Guid userId, Guid giftboxId, CancellationToken ct)
    {
        var giftbox = await giftboxes.FindAsync(giftboxId, ct)
            ?? throw AppException.NotFound(ErrorCodes.GiftboxNotFound);

        if (giftbox.CreatorId != userId)
        {
            throw AppException.Unauthorized(ErrorCodes.Unauthorized);
        }

        giftbox.Status = GiftboxStatus.Removed;
        await unitOfWork.SaveChangesAsync(ct);
    }

    /// <summary>
    /// Where the viewer stands with a creator, on the wire.
    /// </summary>
    internal static string FriendState(Friendship? friendship, Guid viewerId) =>
        friendship switch
        {
            null => "NONE",
            { Status: FriendshipStatus.Accepted } => "ACCEPTED",
            { Status: FriendshipStatus.Pending } f when
                f.InitiatedById == viewerId => "OUTGOING_PENDING",
            { Status: FriendshipStatus.Pending } => "INCOMING_PENDING",
            _ => "NONE"
        };

    private static GiftboxResponse Map(
        Domain.Entities.Giftbox giftbox,
        int distanceMeters,
        int radiusMeters,
        Guid viewerId,
        Friendship? friendship = null,
        int? viewCount = null)
    {
        var isMine = giftbox.CreatorId == viewerId;
        var canOpen = isMine || distanceMeters <= radiusMeters;

        // Only ever consulted when the viewer is the creator, so this is the
        // reader's own subscription rather than somebody else's.
        var ownerHasPremium = giftbox.Creator?.IsPremium ?? false;

        return new GiftboxResponse(
            giftbox.Id.ToString(),
            new GiftboxCreatorResponse(
                giftbox.CreatorId.ToString(),
                giftbox.Creator?.Username ?? "unknown",
                giftbox.Creator?.DisplayName,
                MediaMapper.ToResponse(giftbox.Creator),
                friendship is { Status: FriendshipStatus.Accepted },
                FriendState(friendship, viewerId)),
            giftbox.Location.Y,
            giftbox.Location.X,
            giftbox.CreatedAt,
            giftbox.ExpiresAt,
            distanceMeters,
            canOpen,
            isMine,
            giftbox.Caption,
            giftbox.IconId,
            giftbox.Creator?.IsPremium ?? false,
            // Content is only returned for a box the viewer may actually open.
            canOpen
                ? giftbox.Media
                    .OrderBy(m => m.Position)
                    .Select(m => MediaMapper.ToResponse(m.Media!))
                    // A row whose bytes never landed maps to null; it is not
                    // a photo yet, so it is not part of the Giftbox.
                    .Where(m => m is not null)
                    .Select(m => m!)
                    .ToList()
                : [],
            // Reach belongs to the creator alone.
            // The count comes from whoever loaded the Giftbox: the map counts
            // it in SQL, a single read has the rows themselves.
            isMine ? viewCount ?? giftbox.Views.Count : 0,
            // Everyone sees how many. Only a paid owner is told which.
            isMine
                ? giftbox.Views
                    .OrderByDescending(v => v.OpenedAt)
                    .Take(20)
                    .Select(v => ownerHasPremium
                        ? new GiftboxViewerResponse(
                            v.ViewerId.ToString(),
                            v.Viewer?.Username ?? "unknown",
                            v.Viewer?.DisplayName,
                            MediaMapper.ToResponse(v.Viewer),
                            v.OpenedAt,
                            IsPremium: v.Viewer?.IsPremium ?? false,
                            Hidden: false)
                        : new GiftboxViewerResponse(
                            null,
                            null,
                            null,
                            null,
                            v.OpenedAt,
                            IsPremium: false,
                            Hidden: true))
                    .ToList()
                : [],
            ViewersLocked: isMine && !ownerHasPremium);
    }

    /// <summary>The town, trimmed, or nothing.</summary>
    /// <remarks>
    /// Not validated beyond a length, because there is nothing to validate it
    /// against: it is whatever the device's geocoder returned, in whatever
    /// language that device is set to. A wrong one is cosmetic — the distance
    /// beside it is measured, and that is the number that matters.
    /// </remarks>
    private static string? City(string? value)
    {
        var city = value?.Trim();
        if (string.IsNullOrEmpty(city)) return null;
        return city.Length > 80 ? city[..80] : city;
    }

    internal static void ValidateCoordinates(double latitude, double longitude)
    {
        if (latitude is < -90 or > 90 || longitude is < -180 or > 180 ||
            double.IsNaN(latitude) || double.IsNaN(longitude))
        {
            throw AppException.BadRequest(ErrorCodes.InvalidCoordinates);
        }
    }
}
