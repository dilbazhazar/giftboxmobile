using Giftbox.Application.Abstractions;
using Giftbox.Domain.Entities;
using Microsoft.EntityFrameworkCore;

namespace Giftbox.Infrastructure.Persistence;

/// <summary>
/// Giftbox reads and writes.
/// </summary>
/// <remarks>
/// Every distance and radius decision is made by PostGIS. Pulling rows out and
/// measuring them in application code would be both slower and, more
/// importantly, a rule the client could influence.
/// </remarks>
public sealed class GiftboxRepository(GiftboxDbContext db) : IGiftboxRepository
{
    /// <summary>
    /// Everything a given person is allowed to be shown, anywhere.
    /// </summary>
    /// <remarks>
    /// The map and Discover differ only in which side of a radius they take
    /// and in what order they hand it back. Everything before that — expiry,
    /// blocks, reports, already-opened — is the same list of rules, and two
    /// copies of that list is one place for a rule to be quietly dropped.
    /// Discover hands strangers to each other across a country, so it is the
    /// copy that could least afford to lose one.
    /// </remarks>
    private IQueryable<Domain.Entities.Giftbox> Available(Guid viewerId)
    {
        var now = DateTimeOffset.UtcNow;

        return db.Giftboxes
            .AsNoTracking()
            // The avatar too, not just the creator: the mapper reads
            // `user.Avatar` first and only falls back to the provider
            // photo URL. Without this the fallback is all there is, so
            // everyone who signed in with Google kept their picture and
            // everyone who uploaded one showed an initial instead.
            .Include(g => g.Creator).ThenInclude(c => c!.Avatar)
            .Include(g => g.Media).ThenInclude(m => m.Media)
            .Where(g => g.Status == GiftboxStatus.Active && g.ExpiresAt > now)
            // Not your own. The map is for finding what other people left;
            // your own drops are already on your profile, where their reach
            // is, and on the map they only crowd the pins you can actually
            // walk to.
            .Where(g => g.CreatorId != viewerId)
            // Nothing from someone either of them has blocked. Blocking that
            // left the other person's content on your map would not be
            // blocking.
            .Where(g => !db.UserBlocks.Any(b =>
                (b.BlockerId == viewerId && b.BlockedId == g.CreatorId) ||
                (b.BlockerId == g.CreatorId && b.BlockedId == viewerId)))
            // And nothing this viewer has already reported: having flagged
            // something, seeing it again is the one outcome they did not want.
            .Where(g => !db.Reports.Any(r =>
                r.ReporterId == viewerId &&
                r.TargetType == ReportTargetType.Giftbox &&
                r.TargetId == g.Id))
            // And nothing already opened. A Giftbox is a thing you find once;
            // leaving it on the map afterwards turns the map into a list of
            // places you have already been, and buries the ones you have not.
            // The creator's own boxes are unaffected — opening your own is
            // not recorded as a view.
            .Where(g => !db.GiftboxViews.Any(v =>
                v.GiftboxId == g.Id && v.ViewerId == viewerId));
    }

    public async Task<IReadOnlyList<NearbyGiftbox>> NearbyAsync(
        Guid viewerId,
        double latitude,
        double longitude,
        int radiusMeters,
        int limit,
        Gender? creatorGender,
        CancellationToken ct)
    {
        var origin = Geo.Point(latitude, longitude);

        var query = Available(viewerId);

        // Branched rather than folded into one predicate, so "no filter"
        // produces SQL with no filter in it rather than a tautology the
        // planner has to see through on every pan of the map.
        if (creatorGender is not null)
        {
            query = query.Where(g => g.CreatorGender == creatorGender);
        }

        // ST_DWithin on geography uses the spatial index and measures in
        // metres on the spheroid, so no projection juggling is needed.
        var rows = await query
            .Where(g => g.Location.IsWithinDistance(origin, radiusMeters))
            .Select(g => new
            {
                Giftbox = g,
                Distance = g.Location.Distance(origin),
                // Nothing here is the viewer's own, so nothing here shows a
                // reach. The profile's own read is where that number comes
                // from now.
                ViewCount = 0
            })
            .OrderBy(x => x.Distance)
            .Take(limit)
            .ToListAsync(ct);

        return rows
            .Select(x => new NearbyGiftbox(
                x.Giftbox,
                (int)Math.Round(x.Distance),
                x.ViewCount))
            .ToList();
    }

    public async Task<IReadOnlyList<NearbyGiftbox>> DiscoverAsync(
        Guid viewerId,
        double latitude,
        double longitude,
        int beyondMeters,
        Gender? creatorGender,
        int limit,
        CancellationToken ct)
    {
        var origin = Geo.Point(latitude, longitude);

        var query = Available(viewerId)
            // The far side of the same circle the map draws.
            .Where(g => !g.Location.IsWithinDistance(origin, beyondMeters));

        if (creatorGender is not null)
        {
            query = query.Where(g => g.CreatorGender == creatorGender);
        }

        var rows = await query
            // Ordered by nothing at all. Sorting by distance would deal the
            // country out in rings from wherever the reader happens to be
            // standing, so the first hundred swipes never leave the next
            // province — which is the one thing a feed called Discover must
            // not do.
            .OrderBy(g => EF.Functions.Random())
            .Select(g => new
            {
                Giftbox = g,
                Distance = g.Location.Distance(origin)
            })
            .Take(limit)
            .ToListAsync(ct);

        return rows
            .Select(x => new NearbyGiftbox(
                x.Giftbox,
                (int)Math.Round(x.Distance),
                0))
            .ToList();
    }

    /// <remarks>
    /// Only the unstamped ones. A moderator correcting somebody is the other
    /// caller of this, and overwriting a stamp that is already there would
    /// undo a correction the next time it ran.
    /// </remarks>
    public Task<int> StampCreatorGenderAsync(
        Guid creatorId,
        Gender gender,
        CancellationToken ct) =>
        db.Giftboxes
            .Where(g => g.CreatorId == creatorId && g.CreatorGender == null)
            .ExecuteUpdateAsync(
                s => s.SetProperty(g => g.CreatorGender, gender),
                ct);

    public Task<int> CountActiveByCreatorAsync(Guid creatorId, CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;
        return db.Giftboxes.CountAsync(
            g => g.CreatorId == creatorId &&
                 g.Status == GiftboxStatus.Active &&
                 g.ExpiresAt > now,
            ct);
    }

    public Task<int> RemoveByCreatorAsync(Guid creatorId, CancellationToken ct) =>
        db.Giftboxes
            .Where(g => g.CreatorId == creatorId && g.Status == GiftboxStatus.Active)
            .ExecuteUpdateAsync(
                s => s.SetProperty(g => g.Status, GiftboxStatus.Removed),
                ct);

    public Task<int> ExpireDueAsync(CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;
        // A set-based update: loading a thousand rows to change one column on
        // each would be a thousand round trips for no reason.
        return db.Giftboxes
            .Where(g => g.Status == GiftboxStatus.Active && g.ExpiresAt <= now)
            .ExecuteUpdateAsync(
                setters => setters.SetProperty(
                    g => g.Status,
                    GiftboxStatus.Expired),
                ct);
    }

    public async Task<IReadOnlyList<NearbyGiftbox>> ByCreatorAsync(
        Guid creatorId,
        double? latitude,
        double? longitude,
        CancellationToken ct)
    {
        var now = DateTimeOffset.UtcNow;
        var origin = latitude is not null && longitude is not null
            ? Geo.Point(latitude.Value, longitude.Value)
            : null;

        var rows = await db.Giftboxes
            .AsNoTracking()
            .Include(g => g.Creator).ThenInclude(c => c!.Avatar)
            .Include(g => g.Media).ThenInclude(m => m.Media)
            .Where(g => g.CreatorId == creatorId)
            .Where(g => g.Status == GiftboxStatus.Active && g.ExpiresAt > now)
            .Select(g => new
            {
                Giftbox = g,
                // No radius here on purpose: these are yours, and a Giftbox
                // you left across town is still yours to see.
                Distance = origin == null ? 0d : g.Location.Distance(origin),
                ViewCount = g.Views.Count()
            })
            .OrderByDescending(x => x.Giftbox.CreatedAt)
            .ToListAsync(ct);

        return rows
            .Select(x => new NearbyGiftbox(
                x.Giftbox,
                (int)Math.Round(x.Distance),
                x.ViewCount))
            .ToList();
    }

    public Task<Domain.Entities.Giftbox?> FindAsync(Guid id, CancellationToken ct) =>
        db.Giftboxes
            .Include(g => g.Creator).ThenInclude(c => c!.Avatar)
            .Include(g => g.Media).ThenInclude(m => m.Media)
            // The viewer's avatar as well, for the same reason the
            // creator's is loaded: the mapper reads the navigation property
            // first and falls back to the provider photo URL, so without
            // this only people who signed in with Google have a face.
            .Include(g => g.Views)
            .ThenInclude(v => v.Viewer)
            .ThenInclude(u => u!.Avatar)
            .FirstOrDefaultAsync(g => g.Id == id, ct);

    public async Task<int> DistanceMetersAsync(
        Guid id,
        double latitude,
        double longitude,
        CancellationToken ct)
    {
        var origin = Geo.Point(latitude, longitude);
        var distance = await db.Giftboxes
            .AsNoTracking()
            .Where(g => g.Id == id)
            .Select(g => (double?)g.Location.Distance(origin))
            .FirstOrDefaultAsync(ct);

        return distance is null ? int.MaxValue : (int)Math.Round(distance.Value);
    }

    public async Task AddAsync(Domain.Entities.Giftbox giftbox, CancellationToken ct) =>
        await db.Giftboxes.AddAsync(giftbox, ct);

    /// <summary>
    /// Records an open at most once per viewer. The unique index is the real
    /// guarantee; this check just avoids the round trip in the common case.
    /// </summary>
    public async Task RecordViewAsync(Guid giftboxId, Guid viewerId, CancellationToken ct)
    {
        var exists = await db.GiftboxViews
            .AnyAsync(v => v.GiftboxId == giftboxId && v.ViewerId == viewerId, ct);
        if (exists) return;

        await db.GiftboxViews.AddAsync(
            new GiftboxView { GiftboxId = giftboxId, ViewerId = viewerId },
            ct);
    }
}

public sealed class MediaRepository(GiftboxDbContext db) : IMediaRepository
{
    public Task<Media?> FindAsync(Guid id, CancellationToken ct) =>
        db.Media.FirstOrDefaultAsync(m => m.Id == id, ct);

    public async Task AddAsync(Media media, CancellationToken ct) =>
        await db.Media.AddAsync(media, ct);

    public async Task<IReadOnlyList<Media>> ReclaimableAsync(
        DateTimeOffset unconfirmedBefore,
        DateTimeOffset deletedBefore,
        int limit,
        CancellationToken ct) =>
        await db.Media
            .Where(m =>
                (m.ConfirmedAt == null && m.CreatedAt < unconfirmedBefore) ||
                (m.DeletedAt != null && m.DeletedAt < deletedBefore))
            // Nothing may still point at it. A Giftbox photo outlives the
            // Giftbox's visibility, so this checks the link table rather than
            // the Giftbox's status.
            .Where(m => !db.GiftboxMedia.Any(gm => gm.MediaId == m.Id))
            .Where(m => !db.Messages.Any(x => x.MediaId == m.Id))
            .Where(m => !db.Users.Any(u => u.AvatarMediaId == m.Id))
            .OrderBy(m => m.CreatedAt)
            .Take(limit)
            .ToListAsync(ct);

    public void Remove(Media media) => db.Media.Remove(media);
}
