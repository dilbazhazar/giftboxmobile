import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/networking/dio_client.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/coin_pack.dart';
import '../domain/premium_plan.dart';
import 'visitors_repository.dart';

/// A price as the store quotes it, for one product.
///
/// [display] is Apple's already-localised string — currency symbol, grouping,
/// decimal comma, everything — and it is shown verbatim. Reformatting it
/// locally would be redoing, worse, work the store has already done for the
/// buyer's own region. [raw] exists only for arithmetic the store cannot do
/// for us: the savings percentages between plans.
@immutable
class StorePrice {
  const StorePrice({required this.display, required this.raw});

  final String display;
  final double raw;
}

/// What one verified purchase turned out to be worth, per the server.
@immutable
class PurchaseOutcome {
  const PurchaseOutcome({
    required this.premium,
    required this.coinsCredited,
    required this.balance,
  });

  final bool premium;

  /// Zero when this exact transaction had been credited before — a restore
  /// or a retry, which the ledger treats as the same event, not a new one.
  final int coinsCredited;

  final int balance;
}

/// Where this account's subscription stands, per the server.
@immutable
class SubscriptionStatus {
  const SubscriptionStatus({
    required this.isPremium,
    this.productId,
    this.expiresAt,
    this.autoRenews = false,
    this.environment,
  });

  final bool isPremium;
  final String? productId;
  final DateTime? expiresAt;
  final bool autoRenews;

  /// `Sandbox` on TestFlight, `Production` from the store. Shown on the
  /// manage screen in sandbox so a tester can tell which world they are in.
  final String? environment;

  factory SubscriptionStatus.fromJson(Map<String, dynamic> json) =>
      SubscriptionStatus(
        isPremium: json['isPremium'] as bool? ?? false,
        productId: json['productId'] as String?,
        expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? ''),
        autoRenews: json['autoRenews'] as bool? ?? false,
        environment: json['environment'] as String?,
      );
}

/// The bridge between StoreKit and our server.
///
/// The division of labour is strict. The store sheet, the payment, the family
/// of dialogs around it are Apple's. What comes back is a signed transaction,
/// and the only thing this class does with it is deliver it: the server
/// verifies Apple's signature and decides what was bought, because a client
/// that decides its own entitlements is a client that can be told to decide
/// differently.
///
/// One purchase in flight at a time, which is also what the store enforces.
/// Restores arrive as a burst of past transactions on the same stream; each is
/// delivered and the server credits or grants exactly once — resubmission is
/// the expected case there, not an error.
class StoreService {
  StoreService(this._dio, this._ref) {
    _subscription = InAppPurchase.instance.purchaseStream.listen(
      _onPurchases,
      onError: (Object error) => debugPrint('purchase stream: $error'),
    );
  }

  final Dio _dio;
  final Ref _ref;

  StreamSubscription<List<PurchaseDetails>>? _subscription;
  Completer<PurchaseOutcome?>? _pending;

  /// How many restored transactions the server accepted, while a restore is
  /// being waited on.
  int _restored = 0;
  Completer<int>? _pendingRestore;

  /// A refusal that no amount of retrying will fix, kept so the screen can
  /// say what actually happened.
  ///
  /// Apple returns `restored`, not `purchased`, when somebody buys a
  /// subscription their store account already owns — so a permanent refusal
  /// arrives down the restore path, where failures were being swallowed on
  /// the reasoning that Apple still has the transaction and the next restore
  /// will retry it. True for a dropped connection. Not true for this: the
  /// subscription belongs to another Giftbox account, and it will belong to
  /// it just as much tomorrow.
  AppException? _refusal;

  Future<bool> get available => InAppPurchase.instance.isAvailable();

  void dispose() {
    _subscription?.cancel();
  }

  /// Buys one product and waits for the whole round trip: sheet, payment,
  /// signed transaction, server verification.
  ///
  /// Null means the person backed out of the sheet — not an error, and not
  /// worth a banner.
  Future<PurchaseOutcome?> buy(
    String productId, {
    required bool consumable,
  }) async {
    if (_pending != null) return null;

    final response = await InAppPurchase.instance.queryProductDetails({
      productId,
    });
    if (response.productDetails.isEmpty) {
      // The product exists in the app and not in the store — a gap in App
      // Store Connect, not something a retry fixes.
      throw const AppException(
        code: AppErrorCodes.purchaseUnknownProduct,
        statusCode: 400,
      );
    }

    final userId = _ref.read(currentUserProvider)?.id;

    final param = PurchaseParam(
      productDetails: response.productDetails.first,
      // Rides into the transaction as Apple's appAccountToken, which is how a
      // server notification about a renewal months from now still knows whose
      // subscription it is describing.
      applicationUserName: userId,
    );

    _pending = Completer<PurchaseOutcome?>();

    final started = consumable
        ? await InAppPurchase.instance.buyConsumable(purchaseParam: param)
        : await InAppPurchase.instance.buyNonConsumable(purchaseParam: param);

    if (!started) {
      _pending = null;
      return null;
    }

    try {
      return await _pending!.future;
    } finally {
      _pending = null;
    }
  }

  /// Replays past purchases through the same pipeline.
  ///
  /// Returns how many the server accepted. Zero is a real answer: a new
  /// account with nothing to restore, or purchases that already counted.
  /// Why the last restore found nothing, when the reason was not "nothing".
  AppException? takeRefusal() {
    final refusal = _refusal;
    _refusal = null;
    return refusal;
  }

  Future<int> restore() async {
    _restored = 0;
    _refusal = null;
    _pendingRestore = Completer<int>();

    await InAppPurchase.instance.restorePurchases(
      applicationUserName: _ref.read(currentUserProvider)?.id,
    );

    // The stream delivers restores as a burst with no end marker, so the end
    // is a quiet moment: wait, then take what arrived.
    try {
      return await _pendingRestore!.future.timeout(
        const Duration(seconds: 8),
        onTimeout: () => _restored,
      );
    } finally {
      _pendingRestore = null;
    }
  }

  Map<String, StorePrice>? _priceCache;

  /// Every product's price, as the store quotes it right now.
  ///
  /// Cached for the life of the service: prices change on App Store Connect's
  /// timescale, not mid-session, and the query is a network round trip the
  /// paywall should not pay on every open.
  Future<Map<String, StorePrice>> prices() async {
    final cached = _priceCache;
    if (cached != null) return cached;

    final ids = <String>{
      for (final plan in PremiumPlan.values) plan.productId,
      for (final pack in CoinPack.values) pack.productId,
    };

    final response = await InAppPurchase.instance.queryProductDetails(ids);
    final found = <String, StorePrice>{
      for (final product in response.productDetails)
        product.id: StorePrice(display: product.price, raw: product.rawPrice),
    };

    // Only a complete answer is worth caching: a partial one usually means
    // the store was mid-hiccup, and freezing that for the session would show
    // half the tiles with store prices and half with the fallback.
    if (found.length == ids.length) _priceCache = found;
    return found;
  }

  /// The server's view of the subscription, for the manage screen.
  Future<SubscriptionStatus> status() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/users/me/subscription',
      );
      return SubscriptionStatus.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _deliver(purchase);
        case PurchaseStatus.error:
          // Surfaced, not swallowed: closing the sheet is a decision and
          // arrives as canceled; this is the payment going wrong, and a
          // person whose card was refused deserves a different sentence than
          // silence.
          _pending?.completeError(
            const AppException(code: 'PURCHASE_FAILED', statusCode: 502),
          );
          _pending = null;
        case PurchaseStatus.canceled:
          _pending?.complete(null);
          _pending = null;
        case PurchaseStatus.pending:
          // Ask-to-buy waiting on a parent, or a bank doing 3-D Secure. The
          // transaction may complete hours from now, in another session — so
          // the waiter is released instead of held hostage. When the
          // purchased event finally arrives, this same listener delivers it
          // to the server whether or not anybody is still watching.
          _pending?.complete(null);
          _pending = null;
      }

      if (purchase.pendingCompletePurchase) {
        await InAppPurchase.instance.completePurchase(purchase);
      }
    }
  }

  Future<void> _deliver(PurchaseDetails purchase) async {
    try {
      // On StoreKit 2 this is the transaction's JWS — the signed word of
      // Apple, which is the only thing the server listens to.
      final signed = purchase.verificationData.serverVerificationData;

      final response = await _dio.post<Map<String, dynamic>>(
        '/purchases/apple',
        data: {'signedTransaction': signed},
      );

      final body = response.data!;
      final outcome = PurchaseOutcome(
        premium: (body['subscription']
                as Map<String, dynamic>?)?['isPremium'] as bool? ??
            false,
        coinsCredited: body['coinsCredited'] as int? ?? 0,
        balance: body['balance'] as int? ?? 0,
      );

      // The server is the source of truth for both entitlements; pull them.
      await _ref.read(authControllerProvider.notifier).refreshUser();
      _ref.invalidate(dailyRewardsProvider);

      if (purchase.status == PurchaseStatus.restored) {
        _restored++;
        // Keep the window open; more may be coming in the same burst.
      } else {
        _pending?.complete(outcome);
      }
    } catch (e) {
      debugPrint('purchase delivery failed: $e');

      final permanent =
          e is AppException && e.code == AppErrorCodes.purchaseOwnedElsewhere;

      // Remembered either way, because this is the one refusal that has an
      // explanation worth reading and no retry that helps.
      if (permanent) _refusal = e;

      // Anybody waiting is told — including through the restore path, which
      // is where a re-purchase of something the store account already owns
      // actually arrives.
      if (purchase.status == PurchaseStatus.purchased || permanent) {
        _pending?.completeError(e is AppException
            ? e
            : const AppException(code: 'PURCHASE_DELIVERY', statusCode: 502));
        _pending = null;
      }

      // Anything else on a restore is left alone: the transaction is not
      // lost, Apple still has it, and the next restore retries it.
    }
  }
}

final storeServiceProvider = Provider<StoreService>((ref) {
  final service = StoreService(ref.watch(dioClientProvider).dio, ref);
  ref.onDispose(service.dispose);
  return service;
});

/// Whether real purchases are even possible here.
///
/// False on the desktop, on an emulator with no store account, and anywhere
/// the plugin cannot reach a store. The screens fall back to saying the shop
/// is not open rather than showing a sheet that cannot appear.
/// iOS only, deliberately, until the Play half exists.
///
/// Every purchase this app makes is delivered to `/purchases/apple`, which
/// verifies an Apple-signed transaction. A Google Play purchase sent there
/// cannot verify — so on Android the money would leave the account and the
/// entitlement would not arrive. That is the worst failure a shop can have,
/// and both a refund queue and a Play "purchase does not deliver" rejection.
///
/// Saying the shop is closed on Android is honest and costs nothing: the
/// store listing is iOS-first. The day `/purchases/google` exists, this line
/// is where Android comes back.
final storeAvailableProvider = FutureProvider<bool>((ref) async {
  if (!AppConfig.useLiveGiftboxes) return false;
  if (!Platform.isIOS) return false;
  return ref.watch(storeServiceProvider).available;
});

/// The store's price list, or null where no store can answer.
///
/// Null and empty are different answers: null paints the fallback prices from
/// the code (desktop, emulator), empty-but-live would mean products missing in
/// App Store Connect. keepAlive because a price list does not change
/// mid-session and every paywall open should not be a network round trip.
final storePricesProvider = FutureProvider<Map<String, StorePrice>?>((
  ref,
) async {
  final available = await ref.watch(storeAvailableProvider.future);
  if (!available) return null;
  final prices = await ref.watch(storeServiceProvider).prices();
  return prices.isEmpty ? null : prices;
});

/// The server's answer about the subscription, for the manage screen.
final subscriptionStatusProvider =
    FutureProvider.autoDispose<SubscriptionStatus>(
  (ref) => ref.watch(storeServiceProvider).status(),
);
