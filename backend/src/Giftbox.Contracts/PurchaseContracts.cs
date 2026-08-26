namespace Giftbox.Contracts;

/// <summary>
/// A StoreKit 2 signed transaction, exactly as the device handed it over.
/// </summary>
/// <remarks>
/// The app never says what it bought — the JWS does, under Apple's signature.
/// A request that also carried a product id would be a request with two
/// answers in it, one of them unsigned.
/// </remarks>
public record ApplePurchaseRequest(string SignedTransaction);

/// <summary>Where this account's subscription stands, per the server.</summary>
/// <remarks>
/// Everything nullable is absent together when there has never been one.
/// <paramref name="IsPremium"/> is the flag the rest of the app runs on and is
/// included so the manage screen has one call to make, not two.
/// </remarks>
public record SubscriptionResponse(
    bool IsPremium,
    string? ProductId,
    DateTimeOffset? ExpiresAt,
    bool AutoRenews,
    string? Environment);

/// <summary>What a verified transaction turned out to be worth.</summary>
/// <remarks>
/// One of the two halves is set. A subscription fills
/// <paramref name="Subscription"/>; a coin pack fills
/// <paramref name="CoinsCredited"/> — zero when this exact transaction had
/// been credited before, which a restore makes routine rather than
/// exceptional.
/// </remarks>
public record PurchaseResultResponse(
    SubscriptionResponse? Subscription,
    int CoinsCredited,
    int Balance);
