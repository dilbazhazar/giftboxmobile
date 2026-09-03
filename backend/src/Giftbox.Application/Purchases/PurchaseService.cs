using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using Giftbox.Application.Abstractions;
using Giftbox.Application.Errors;
using Giftbox.Contracts;
using Giftbox.Domain.Entities;
using Microsoft.Extensions.Logging;

namespace Giftbox.Application.Purchases;

/// <summary>
/// Turns Apple's word for a purchase into this app's entitlements.
/// </summary>
/// <remarks>
/// The one rule everything here follows: the app is a messenger, never a
/// witness. What was bought, for how long, whether it was refunded — all of it
/// is read out of payloads Apple signed, and the request that carried them is
/// trusted for nothing but delivery. The same payload arriving twice is the
/// expected case, not an attack: restores, retries and both of a person's
/// devices all resubmit, and every path in here is written to pay or grant
/// exactly once however often it is walked.
/// </remarks>
public sealed class PurchaseService(
    IAppleTransactionVerifier verifier,
    ISubscriptionRepository subscriptions,
    IUserRepository users,
    IGiftCoinRepository coins,
    IUnitOfWork unitOfWork,
    ILogger<PurchaseService> logger)
{
    /// <summary>
    /// How long past its expiry a subscription keeps premium on.
    /// </summary>
    /// <remarks>
    /// Apple retries failed renewals for days, and the notification that a
    /// retry succeeded can land hours after the nominal expiry. Cutting access
    /// off at the stroke of the hour would punish a flaky card faster than
    /// Apple itself does. Sixteen hours covers every renewal that is going to
    /// happen; the worker takes it from there.
    /// </remarks>
    public static readonly TimeSpan Grace = TimeSpan.FromHours(16);

    /// <summary>A signed transaction, from the app.</summary>
    public async Task<PurchaseResultResponse> ValidateAsync(
        Guid userId,
        string signedTransaction,
        CancellationToken ct)
    {
        using var payload = verifier.Verify(signedTransaction)
            ?? throw AppException.BadRequest(ErrorCodes.PurchaseInvalid);

        var root = payload.RootElement;

        // The wrong bundle id is not a malformed request — it is a perfectly
        // good receipt for some other app, which is exactly what a replay
        // from another product would look like.
        if (Read(root, "bundleId") != StoreProducts.BundleId)
        {
            throw AppException.BadRequest(ErrorCodes.PurchaseInvalid);
        }

        var productId = Read(root, "productId")
            ?? throw AppException.BadRequest(ErrorCodes.PurchaseInvalid);

        if (StoreProducts.Subscriptions.Contains(productId))
        {
            return await ApplySubscriptionAsync(userId, root, productId, ct);
        }

        if (StoreProducts.CoinPacks.TryGetValue(productId, out var coinAmount))
        {
            return await ApplyCoinsAsync(userId, root, coinAmount, ct);
        }

        throw AppException.BadRequest(ErrorCodes.PurchaseUnknownProduct);
    }

    /// <summary>Where this account's subscription stands.</summary>
    public async Task<SubscriptionResponse> StatusAsync(
        Guid userId,
        CancellationToken ct)
    {
        var me = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.Unauthorized(ErrorCodes.Unauthorized);

        var sub = await subscriptions.LatestForUserAsync(userId, ct);

        return new SubscriptionResponse(
            me.IsPremium,
            sub?.ProductId,
            sub?.ExpiresAt,
            sub?.AutoRenews ?? false,
            sub?.Environment);
    }

    /// <summary>
    /// A server notification from Apple: a renewal, a cancellation, a refund.
    /// </summary>
    /// <returns>False when the payload does not verify.</returns>
    /// <remarks>
    /// This is how the server hears about everything that happens while the
    /// app is closed — which for a subscription is almost everything. The
    /// device only talks to us when somebody opens the app; Apple talks to us
    /// every time money moves.
    /// </remarks>
    public async Task<bool> HandleNotificationAsync(
        string signedPayload,
        CancellationToken ct)
    {
        using var payload = verifier.Verify(signedPayload);
        if (payload is null) return false;

        var root = payload.RootElement;
        var type = Read(root, "notificationType") ?? "?";

        if (!root.TryGetProperty("data", out var data))
        {
            // TEST notifications from App Store Connect's "send test" button
            // arrive with no transaction. Verified is all they claim to be.
            logger.LogInformation("App Store notification {Type} (no data)", type);
            return true;
        }

        if (!data.TryGetProperty("signedTransactionInfo", out var signedInfo))
        {
            logger.LogInformation("App Store notification {Type} (no transaction)", type);
            return true;
        }

        // The inner transaction is its own JWS with its own signature; the
        // envelope having verified says nothing about the letter.
        using var transaction = verifier.Verify(signedInfo.GetString() ?? "");
        if (transaction is null) return false;

        var info = transaction.RootElement;
        if (Read(info, "bundleId") != StoreProducts.BundleId) return false;

        var notifiedProduct = Read(info, "productId");

        // A consumable is not a subscription, and the first live sandbox
        // purchase proved the difference the hard way: its ONE_TIME_CHARGE
        // notification landed here and minted a "subscription" row for a bag
        // of coins, expiring at the dawn of time. Coin notifications credit
        // through the ledger instead — the same deterministic subject the
        // app's own submission uses, so whichever of the two arrives first
        // pays and the other finds the row already there. That also quietly
        // covers the app dying between the sheet and the submission: Apple's
        // notification becomes the delivery.
        if (notifiedProduct is not null &&
            StoreProducts.CoinPacks.TryGetValue(notifiedProduct, out var packCoins))
        {
            if (Read(info, "revocationDate") is not null)
            {
                // Refunded. Nothing to credit, nothing clawed back — a
                // balance driven negative by a refund is a person who can
                // never open anything again.
                logger.LogInformation(
                    "App Store notification {Type}: coin purchase revoked", type);
                return true;
            }

            var buyer = ReadGuid(info, "appAccountToken");
            var txId = Read(info, "transactionId");
            if (buyer is null || txId is null) return true;

            await unitOfWork.ExecuteInTransactionAsync(async () =>
            {
                var claim = await coins.TryClaimAsync(
                    buyer.Value, GiftCoinReason.Purchase,
                    SubjectFor(txId), packCoins, ct);
                if (claim is not null)
                {
                    var balance = await coins.ApplyAsync(buyer.Value, packCoins, ct);
                    if (balance is not null)
                    {
                        await coins.StampBalanceAsync(claim.Value, balance.Value, ct);
                    }
                }
                await unitOfWork.SaveChangesAsync(ct);
            }, ct);

            logger.LogInformation(
                "App Store notification {Type}: {Coins} coins settled", type, packCoins);
            return true;
        }

        // Anything else that is not one of our subscriptions is Apple talking
        // about a product this build has never heard of — log it and answer
        // 200, because a retry will not teach us its name.
        if (notifiedProduct is not null &&
            !StoreProducts.Subscriptions.Contains(notifiedProduct))
        {
            logger.LogWarning(
                "App Store notification {Type} for unknown product {Product}",
                type,
                notifiedProduct);
            return true;
        }

        var originalId = Read(info, "originalTransactionId");
        if (originalId is null) return true;

        var sub = await subscriptions.FindByOriginalTransactionIdAsync(originalId, ct);
        if (sub is null)
        {
            // A subscription we have never been told about by any device.
            // The appAccountToken the app stamps on every purchase names the
            // account, so most first notifications can still land.
            var owner = ReadGuid(info, "appAccountToken");
            if (owner is null)
            {
                logger.LogWarning(
                    "App Store notification {Type} for unknown subscription {Id}",
                    type,
                    originalId);
                return true;
            }

            sub = new Subscription
            {
                UserId = owner.Value,
                OriginalTransactionId = originalId,
                ProductId = Read(info, "productId") ?? "?",
                Environment = Read(info, "environment") ?? "Production"
            };
            await subscriptions.AddAsync(sub, ct);
        }

        UpdateFromTransaction(sub, info);

        // Renewal preference rides in its own signed blob when present.
        if (data.TryGetProperty("signedRenewalInfo", out var signedRenewal))
        {
            using var renewal = verifier.Verify(signedRenewal.GetString() ?? "");
            if (renewal is not null &&
                renewal.RootElement.TryGetProperty("autoRenewStatus", out var status))
            {
                sub.AutoRenews = status.GetInt32() == 1;
            }
        }

        var owner2 = await users.FindByIdAsync(sub.UserId, ct);
        if (owner2 is not null)
        {
            owner2.IsPremium = sub.IsLive;
            owner2.UpdatedAt = DateTimeOffset.UtcNow;
        }

        await unitOfWork.SaveChangesAsync(ct);

        logger.LogInformation(
            "App Store notification {Type}: subscription {Id} premium={Live}",
            type,
            originalId,
            sub.IsLive);
        return true;
    }

    private async Task<PurchaseResultResponse> ApplySubscriptionAsync(
        Guid userId,
        JsonElement info,
        string productId,
        CancellationToken ct)
    {
        var originalId = Read(info, "originalTransactionId")
            ?? throw AppException.BadRequest(ErrorCodes.PurchaseInvalid);

        var me = await users.FindByIdAsync(userId, ct)
            ?? throw AppException.Unauthorized(ErrorCodes.Unauthorized);

        // Who paid, according to Apple's own copy of the stamp the app puts on
        // every purchase. This is the question that matters, and it is not the
        // same question as "whose Apple ID is signed into this phone": one
        // person may hold several Giftbox accounts behind one Apple ID, and
        // restoring on the second must not hand it what the first bought.
        //
        // Unless the buyer is gone. Then there is nobody left to take it from,
        // and refusing would mean somebody who deleted their account and
        // signed up again has paid for something they can never have.
        var buyer = ReadGuid(info, "appAccountToken");
        if (buyer is not null && buyer.Value != userId)
        {
            var payer = await users.FindByIdAsync(buyer.Value, ct);
            if (payer is not null && payer.DeletedAt is null)
            {
                throw AppException.Conflict(ErrorCodes.PurchaseOwnedElsewhere);
            }
        }

        var sub = await subscriptions.FindByOriginalTransactionIdAsync(originalId, ct);

        if (sub is not null && sub.UserId != userId)
        {
            // Second line, and the only one for receipts old enough to carry
            // no stamp: whoever claimed it first keeps it while they exist.
            throw AppException.Conflict(ErrorCodes.PurchaseOwnedElsewhere);
        }

        if (sub is null)
        {
            sub = new Subscription
            {
                UserId = userId,
                OriginalTransactionId = originalId,
                ProductId = productId,
                Environment = Read(info, "environment") ?? "Production"
            };
            await subscriptions.AddAsync(sub, ct);
        }

        sub.ProductId = productId;
        UpdateFromTransaction(sub, info);

        me.IsPremium = sub.IsLive;
        me.UpdatedAt = DateTimeOffset.UtcNow;

        await unitOfWork.SaveChangesAsync(ct);

        return new PurchaseResultResponse(
            new SubscriptionResponse(
                me.IsPremium,
                sub.ProductId,
                sub.ExpiresAt,
                sub.AutoRenews,
                sub.Environment),
            CoinsCredited: 0,
            Balance: me.GiftCoins);
    }

    private async Task<PurchaseResultResponse> ApplyCoinsAsync(
        Guid userId,
        JsonElement info,
        int amount,
        CancellationToken ct)
    {
        var transactionId = Read(info, "transactionId")
            ?? throw AppException.BadRequest(ErrorCodes.PurchaseInvalid);

        // A refunded consumable credits nothing. The coins already spent are
        // not clawed back — Apple refunded the money, and a balance driven
        // negative by a refund is a person who can never open anything again.
        if (Read(info, "revocationDate") is not null &&
            info.TryGetProperty("revocationDate", out _))
        {
            var current = await coins.BalanceAsync(userId, ct);
            return new PurchaseResultResponse(null, 0, current);
        }

        var subject = SubjectFor(transactionId);
        var credited = 0;
        var balance = 0;

        await unitOfWork.ExecuteInTransactionAsync(async () =>
        {
            var claim = await coins.TryClaimAsync(
                userId, GiftCoinReason.Purchase, subject, amount, ct);

            if (claim is null)
            {
                // This exact transaction has paid out before — a restore or a
                // retry. The right amount to add the second time is nothing.
                balance = await coins.BalanceAsync(userId, ct);
            }
            else
            {
                balance = await coins.ApplyAsync(userId, amount, ct)
                    ?? await coins.BalanceAsync(userId, ct);
                await coins.StampBalanceAsync(claim.Value, balance, ct);
                credited = amount;
            }

            await unitOfWork.SaveChangesAsync(ct);
        }, ct);

        return new PurchaseResultResponse(null, credited, balance);
    }

    private static void UpdateFromTransaction(Subscription sub, JsonElement info)
    {
        if (info.TryGetProperty("expiresDate", out var expires))
        {
            sub.ExpiresAt = DateTimeOffset.FromUnixTimeMilliseconds(
                expires.GetInt64());
        }

        sub.RevokedAt = info.TryGetProperty("revocationDate", out var revoked)
            ? DateTimeOffset.FromUnixTimeMilliseconds(revoked.GetInt64())
            : null;

        if (Read(info, "environment") is { } env)
        {
            sub.Environment = env;
        }

        sub.UpdatedAt = DateTimeOffset.UtcNow;
    }

    /// <summary>
    /// The ledger subject for an Apple transaction id, deterministically.
    /// </summary>
    /// <remarks>
    /// The id is a decimal string and the ledger keys on Guids, so it is
    /// hashed into one. Deterministic is the entire point: the same
    /// transaction always lands on the same subject, and the unique index
    /// does the rest. MD5 is fine here — this is a name, not a defence, and
    /// the input is already unforgeable.
    /// </remarks>
    private static Guid SubjectFor(string transactionId) =>
        new(MD5.HashData(Encoding.UTF8.GetBytes("apple:" + transactionId)));

    private static string? Read(JsonElement element, string name) =>
        element.TryGetProperty(name, out var value) &&
        value.ValueKind == JsonValueKind.String
            ? value.GetString()
            : null;

    private static Guid? ReadGuid(JsonElement element, string name) =>
        Guid.TryParse(Read(element, name), out var parsed) ? parsed : null;
}
