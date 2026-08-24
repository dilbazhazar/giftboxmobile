using Giftbox.Application.Abstractions;
using Giftbox.Application.Common;
using Giftbox.Application.Errors;
using Giftbox.Application.MediaAssets;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;

namespace Giftbox.Application.Giftboxes;

/// <summary>
/// Giftboxes from other cities, one at a time, paid for one at a time.
/// </summary>
/// <remarks>
/// The map is about walking somewhere. This is the opposite product: the only
/// Giftboxes here are the ones nobody could walk to, and the price is what
/// stands in for the walk.
/// <para>
/// It begins where the paid map ends, at <see cref="AccessRadius.Premium"/>,
/// and that boundary is load-bearing rather than tidy. If coins could open
/// something inside the circle they would be a way around the subscription,
/// and the two things we sell would be competing to sell the same metre.
/// </para>
/// </remarks>
public sealed class DiscoverService(
    IGiftboxRepository giftboxes,
    IUserRepository users,
    IFriendshipRepository friendships,
    IGiftCoinRepository coins,
    IUnitOfWork unitOfWork)
{
    /// <summary>Where the map stops and this starts.</summary>
    public const int BeyondMeters = AccessRadius.Premium;

    /// <summary>How many cards to hand the app to build its pager from.</summary>
    /// <remarks>
    /// Small. Every card here is a Giftbox nobody has paid for, and a deck of
    /// two hundred is two hundred rows read so that four can be swiped.
    /// </remarks>
    private const int DeckSize = 12;

    /// <summary>
    /// The cards, with no photographs in them.
    /// </summary>
    /// <remarks>
    /// Free, because it has to be: charging to find out whether there is
    /// anything to charge for is how a feature gets uninstalled. What it hands
    /// over is a name, a town and a distance — enough to draw the card and to
    /// know what the next fifteen coins would be spent on, and not enough to
    /// be worth anything on its own.
    /// </remarks>
    public async Task<DiscoverDeckResponse> DeckAsync(
        Guid userId,
        double latitude,
        double longitude,
        string? gender,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.Unauthorized(ErrorCodes.Unauthorized);

        GiftboxService.ValidateCoordinates(latitude, longitude);

        var filter = WireEnum.ParseOptional<Gender>(gender, ErrorCodes.GenderInvalid);

        var rows = await giftboxes.DiscoverAsync(
            userId, latitude, longitude, BeyondMeters, filter, DeckSize, ct);

        // One query for the whole deck rather than one per card. It exists
        // because the card carries an add-friend button, and a button that
        // says "add" to somebody you are already waiting on an answer from
        // will be pressed — and then refused, which reads as the app being
        // broken rather than as the request already being sent.
        var known = await friendships.BetweenAsync(
            userId,
            rows.Select(r => r.Giftbox.CreatorId).Distinct().ToList(),
            ct);

        return new DiscoverDeckResponse(
            rows.Select(r => new DiscoverCardResponse(
                r.Giftbox.Id.ToString(),
                Creator(r.Giftbox, Known(known, r.Giftbox.CreatorId), userId),
                r.Giftbox.City,
                Approximate(r.DistanceMeters),
                r.Giftbox.IconId,
                r.Giftbox.Media.Count,
                r.Giftbox.Creator?.IsPremium ?? false,
                r.Giftbox.CreatedAt)).ToList(),
            user.GiftCoins,
            GiftCoinPrices.DiscoverOpen);
    }

    /// <summary>
    /// Charges for one Giftbox and hands back its contents.
    /// </summary>
    /// <remarks>
    /// The charge and the opening are one transaction, in that order, and that
    /// order is the point. The claim on the ledger goes in first; if the
    /// balance cannot cover it the charge throws and the claim unwinds with
    /// the transaction. Anything that fails after the money moved — a dropped
    /// connection, the app dying between the response and the screen — is a
    /// retry that lands on the unique index and costs nothing the second time.
    /// <para>
    /// What comes back has no coordinates in it. This is the one place in the
    /// app where somebody is handed a stranger four hundred kilometres away,
    /// chosen for them by which half of the map they are not in; a pin here
    /// would be an address given to a person who was never asked for.
    /// </para>
    /// </remarks>
    public async Task<DiscoverOpenResponse> OpenAsync(
        Guid userId,
        Guid giftboxId,
        double latitude,
        double longitude,
        CancellationToken ct)
    {
        var user = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.Unauthorized(ErrorCodes.Unauthorized);

        GiftboxService.ValidateCoordinates(latitude, longitude);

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

        if (giftbox.CreatorId == userId)
        {
            throw AppException.NotFound(ErrorCodes.GiftboxNotFound);
        }

        var distance = await giftboxes.DistanceMetersAsync(
            giftboxId, latitude, longitude, ct);

        // Inside the circle it is the map's to sell, not this feed's. Letting
        // coins reach in here would price the subscription against itself.
        if (distance <= BeyondMeters)
        {
            throw new AppException(ErrorCodes.DiscoverTooClose, 409);
        }

        var charged = 0;
        var balance = user.GiftCoins;

        await unitOfWork.ExecuteInTransactionAsync(async () =>
        {
            var claim = await coins.TryClaimAsync(
                userId,
                GiftCoinReason.DiscoverOpen,
                giftboxId,
                -GiftCoinPrices.DiscoverOpen,
                ct);

            if (claim is null)
            {
                // Paid for already. Not an error — the retry after a dropped
                // connection is the ordinary case, and charging for it would
                // make a bad network expensive.
                balance = await coins.BalanceAsync(userId, ct);
            }
            else
            {
                var applied = await coins.ApplyAsync(
                    userId, -GiftCoinPrices.DiscoverOpen, ct);

                if (applied is null)
                {
                    // Rolls the claim back with it, so an empty balance leaves
                    // no trace of a charge that never happened.
                    throw new AppException(ErrorCodes.GiftCoinsInsufficient, 402);
                }

                await coins.StampBalanceAsync(claim.Value, applied.Value, ct);
                balance = applied.Value;
                charged = GiftCoinPrices.DiscoverOpen;
            }

            await giftboxes.RecordViewAsync(giftboxId, userId, ct);
            await unitOfWork.SaveChangesAsync(ct);
        }, ct);

        var opened = await giftboxes.FindAsync(giftboxId, ct)
            ?? throw AppException.NotFound(ErrorCodes.GiftboxNotFound);

        var friendship = await friendships.FindAsync(
            userId, opened.CreatorId, ct);

        return new DiscoverOpenResponse(
            new DiscoverGiftboxResponse(
                opened.Id.ToString(),
                Creator(opened, friendship, userId),
                opened.City,
                Approximate(distance),
                opened.Caption,
                opened.IconId,
                opened.Creator?.IsPremium ?? false,
                opened.CreatedAt,
                opened.Media
                    .OrderBy(m => m.Position)
                    .Select(m => MediaMapper.ToResponse(m.Media!))
                    .Where(m => m is not null)
                    .Select(m => m!)
                    .ToList()),
            balance,
            charged);
    }

    private static Friendship? Known(
        IReadOnlyDictionary<Guid, Friendship> all,
        Guid creatorId) =>
        all.TryGetValue(creatorId, out var found) ? found : null;

    private static GiftboxCreatorResponse Creator(
        Domain.Entities.Giftbox giftbox,
        Friendship? friendship,
        Guid viewerId) =>
        new(
            giftbox.CreatorId.ToString(),
            giftbox.Creator?.Username ?? "unknown",
            giftbox.Creator?.DisplayName,
            MediaMapper.ToResponse(giftbox.Creator),
            friendship is { Status: FriendshipStatus.Accepted },
            GiftboxService.FriendState(friendship, viewerId));

    /// <summary>Distance, to the nearest ten kilometres.</summary>
    /// <remarks>
    /// Vague on purpose. An exact distance from a known standpoint is a circle
    /// drawn on a map, and two or three of them from a person who moves during
    /// the day is a point. Ten-kilometre bands say what somebody actually
    /// wants to know — another city, roughly that far — and say nothing a
    /// stranger could work backwards from.
    /// </remarks>
    private static int Approximate(int meters) =>
        (int)Math.Round(meters / 10_000.0) * 10_000;
}
