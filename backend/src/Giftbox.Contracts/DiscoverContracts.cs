namespace Giftbox.Contracts;

/// <summary>
/// A Giftbox in another city, before it has been paid for.
/// </summary>
/// <remarks>
/// Deliberately not a <see cref="GiftboxResponse"/>. Two things are missing
/// and both are missing on purpose.
/// <para>
/// There is no media, because the deck is free and the photographs are what
/// the coins buy. Withholding them here rather than covering them in the app
/// is what makes the charge real — anything in the response body is readable
/// whatever is drawn over it.
/// </para>
/// <para>
/// There are no coordinates. Discover hands strangers hundreds of kilometres
/// away to each other, sorted by the half of the map they are not in, and an
/// exact pin in that context is an address. The card says which city and
/// roughly how far, which is what a person wants to know, and stops there.
/// </para>
/// </remarks>
public record DiscoverCardResponse(
    string Id,
    GiftboxCreatorResponse Creator,
    string? City,
    int ApproximateDistanceMeters,
    string IconId,
    int MediaCount,
    bool IsPremiumCreator,
    DateTimeOffset CreatedAt);

public record DiscoverDeckResponse(
    List<DiscoverCardResponse> Items,
    int Balance,
    int Cost);

/// <summary>The same card, paid for, with the photographs.</summary>
public record DiscoverGiftboxResponse(
    string Id,
    GiftboxCreatorResponse Creator,
    string? City,
    int ApproximateDistanceMeters,
    string? Caption,
    string IconId,
    bool IsPremiumCreator,
    DateTimeOffset CreatedAt,
    List<MediaResponse> Media);

/// <summary>
/// What one swipe cost.
/// </summary>
/// <remarks>
/// <paramref name="Charged"/> is zero when this Giftbox had already been paid
/// for — a retry after a dropped connection, or the same card reached twice.
/// The app animates the deduction from this number rather than from its own
/// arithmetic, so the falling "-15" is never shown for money that did not
/// move.
/// </remarks>
public record DiscoverOpenResponse(
    DiscoverGiftboxResponse Giftbox,
    int Balance,
    int Charged);
