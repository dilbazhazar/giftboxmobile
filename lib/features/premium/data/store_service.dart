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
import 'visitors_repository.dart';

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
  Future<int> restore() async {
    _restored = 0;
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
          _pending?.complete(null);
        case PurchaseStatus.canceled:
          _pending?.complete(null);
        case PurchaseStatus.pending:
          // Ask-to-buy, or a card being verified. The sheet is still up;
          // nothing to do until the stream speaks again.
          break;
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
      if (purchase.status == PurchaseStatus.purchased) {
        _pending?.completeError(e is AppException
            ? e
            : const AppException(code: 'PURCHASE_DELIVERY', statusCode: 502));
      }
      // A failed restore delivery is retried by the next restore; the
      // transaction is not lost, Apple still has it.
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
final storeAvailableProvider = FutureProvider<bool>((ref) async {
  if (!AppConfig.useLiveGiftboxes) return false;
  if (!(Platform.isIOS || Platform.isAndroid)) return false;
  return ref.watch(storeServiceProvider).available;
});

/// The server's answer about the subscription, for the manage screen.
final subscriptionStatusProvider =
    FutureProvider.autoDispose<SubscriptionStatus>(
  (ref) => ref.watch(storeServiceProvider).status(),
);
