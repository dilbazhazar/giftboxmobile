import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/features/premium/domain/coin_pack.dart';
import 'package:giftbox/features/premium/domain/premium_plan.dart';

String _read(String path) => File(path).readAsStringSync();

String _code(String path) => const LineSplitter()
    .convert(_read(path))
    .where((line) => !line.trimLeft().startsWith('//'))
    .join(String.fromCharCode(10));

/// Money, and the three places that have to say the same words about it.
void main() {
  group('product ids agree across every layer', () {
    // A mismatch here is not an error anyone sees. It is a purchase that
    // verifies perfectly and then grants nothing, because the server reads a
    // product id it has never heard of. The store is the third copy of these
    // strings and cannot be tested from here — which is exactly why the two
    // copies that can be are.
    test('the subscription plans', () {
      final server = _read(
        'backend/src/Giftbox.Domain/Entities/Subscription.cs',
      );

      for (final plan in PremiumPlan.values) {
        expect(
          server,
          contains('"${plan.productId}"'),
          reason:
              '${plan.name} would verify at the server and grant nothing',
        );
      }
    });

    test('the coin packs, amounts included', () {
      final server = _read(
        'backend/src/Giftbox.Domain/Entities/Subscription.cs',
      );

      for (final pack in CoinPack.values) {
        expect(
          server,
          contains('["${pack.productId}"] = ${pack.coins}'),
          reason:
              '${pack.productId} must credit exactly ${pack.coins} coins',
        );
      }
    });

    test('the bundle id is the app\'s', () {
      final server = _read(
        'backend/src/Giftbox.Domain/Entities/Subscription.cs',
      );
      final ios = _read('ios/Runner.xcodeproj/project.pbxproj');

      expect(server, contains('"com.dropgiftbox"'));
      expect(ios, contains('PRODUCT_BUNDLE_IDENTIFIER = com.dropgiftbox;'));
    });
  });

  group('what the server refuses to take on faith', () {
    test('the request carries a signature and nothing else', () {
      // The app never says what it bought — the JWS does, under Apple's
      // signature. A request with a product id in it would be a request with
      // two answers, one of them unsigned.
      final contract = _read(
        'backend/src/Giftbox.Contracts/PurchaseContracts.cs',
      );
      final request = contract.substring(
        contract.indexOf('record ApplePurchaseRequest'),
        contract.indexOf(';', contract.indexOf('record ApplePurchaseRequest')),
      );
      expect(request, contains('SignedTransaction'));
      expect(request, isNot(contains('ProductId')));
      expect(request, isNot(contains('Amount')));
    });

    test('the root is pinned, not fetched or trusted from the machine', () {
      final verifier = _code(
        'backend/src/Giftbox.Infrastructure/Apple/AppleJwsVerifier.cs',
      );
      expect(verifier, contains('X509ChainTrustMode.CustomRootTrust'));
      expect(verifier, contains('AppleRootB64'));
      // The marker that separates a receipt-signing certificate from any
      // other certificate Apple has ever issued.
      expect(verifier, contains('1.2.840.113635.100.6.11.1'));
    });

    test('a coin transaction pays once, however often it is submitted', () {
      final service = _read(
        'backend/src/Giftbox.Application/Purchases/PurchaseService.cs',
      );
      // The subject is derived from Apple's transaction id, so a restore
      // lands on the same ledger row as the original purchase.
      expect(service, contains('GiftCoinReason.Purchase'));
      expect(service, contains('SubjectFor(transactionId)'));
      expect(service, contains('MD5.HashData'));
    });

    test('sandbox is a first-class citizen', () {
      // TestFlight runs against sandbox, and a tester who cannot test the
      // paid half is not testing the app that ships. Nothing anywhere may
      // refuse an environment.
      final service = _code(
        'backend/src/Giftbox.Application/Purchases/PurchaseService.cs',
      );
      expect(service, isNot(contains('== "Production"')));
      expect(service, isNot(contains('!= "Sandbox"')));
    });
  });

  group('what the first live purchase taught', () {
    test('a coin notification never mints a subscription row', () {
      // Found in production logs: the ONE_TIME_CHARGE notification for the
      // first sandbox coin purchase created a "subscription" for a bag of
      // coins, expiring at the dawn of time. Coin notifications settle
      // through the ledger — same deterministic subject as the app's own
      // submission, so whichever arrives first pays and the other finds the
      // row already there.
      final service = _read(
        'backend/src/Giftbox.Application/Purchases/PurchaseService.cs',
      );
      final guard = service.indexOf(
        'StoreProducts.CoinPacks.TryGetValue(notifiedProduct',
      );
      final upsert = service.indexOf(
        'subscriptions.FindByOriginalTransactionIdAsync(originalId',
      );
      expect(guard, greaterThan(0));
      expect(
        guard,
        lessThan(upsert),
        reason: 'consumables must be routed away before any subscription row',
      );
    });

    test('an interrupted purchase is picked up at launch', () {
      // The purchase stream replays unfinished transactions at startup, but
      // only to a listener that exists. Waking the store service with the
      // shell instead of with the first shop screen is what makes an
      // ask-to-buy approved overnight actually deliver.
      final shell = _read('lib/core/routing/app_shell.dart');
      expect(shell, contains('ref.watch(storeServiceProvider)'));
    });

    test('pending releases the button instead of holding it hostage', () {
      // Ask-to-buy and 3-D Secure can complete hours later, in another
      // session. The waiter is released; the stream listener delivers the
      // transaction whenever it lands.
      final store = _code('lib/features/premium/data/store_service.dart');
      final pending = store.substring(
        store.indexOf('case PurchaseStatus.pending:'),
      );
      expect(pending, contains('_pending?.complete(null)'));
    });
  });

  group('what the store is allowed to say about money', () {
    test('the store price wins wherever one exists', () {
      // Only the store knows the buyer's region, currency and tax. The
      // constants stay as the fallback for the desktop and the emulator.
      final cards = _read(
        'lib/features/premium/presentation/premium_plan_cards.dart',
      );
      expect(cards, contains('price?.display ?? money.format(plan.price)'));

      final shop = _read(
        'lib/features/premium/presentation/buy_giftcoins_screen.dart',
      );
      expect(
        shop,
        contains('storePrice?.display ?? money.format(pack.price)'),
      );
    });

    test('savings are computed inside one price world', () {
      // A saving computed from our constants against the store's prices
      // would compare two different worlds; with store prices present the
      // percentages come from the store's own raw numbers.
      final cards = _read(
        'lib/features/premium/presentation/premium_plan_cards.dart',
      );
      expect(cards, contains('weeklyPrice!.raw * plan.weeks'));
    });
  });

  group('a subscriber on the paywall', () {
    test('sees their plan named and cannot buy it again', () {
      final screen = _read(
        'lib/features/premium/presentation/premium_screen.dart',
      );
      expect(screen, contains('currentPlan: currentPlan'));
      expect(screen, contains('samePlan'));
      // The buy button sells the change, or says why it cannot.
      expect(screen, contains('l10n.premiumSwitchPlan'));
      expect(screen, contains('l10n.premiumYourPlan'));
      expect(screen, isNot(contains('onPressed: owned ? null : _buy')));
    });

    test('the current plan outranks the popular ribbon', () {
      final cards = _read(
        'lib/features/premium/presentation/premium_plan_cards.dart',
      );
      final current = cards.indexOf('if (isCurrent)');
      final popular = cards.indexOf('else if (plan == PremiumPlan.popular)');
      expect(current, greaterThan(0));
      expect(
        popular,
        greaterThan(current),
        reason: 'a card cannot advertise itself to its own owner',
      );
    });
  });

  group('the manage screen', () {
    test('exists, is routed, and reachable from the paywall', () {
      final routes = _read('lib/core/routing/app_routes.dart');
      expect(routes, contains("manageSubscription = '/premium/manage'"));

      final paywall = _read(
        'lib/features/premium/presentation/premium_screen.dart',
      );
      expect(paywall, contains('AppRoutes.manageSubscription'));
    });

    test('shows and the store manages', () {
      // Apple ties the subscription to the Apple ID, not to the Giftbox
      // account. An in-app cancel button would be a button we cannot honour,
      // so the one action hands over to the page that can act.
      final screen = _read(
        'lib/features/premium/presentation/manage_subscription_screen.dart',
      );
      expect(
        screen,
        contains('https://apps.apple.com/account/subscriptions'),
      );
      expect(screen, isNot(contains('cancelSubscription')));
    });

    test('a sandbox subscription says so', () {
      final screen = _read(
        'lib/features/premium/presentation/manage_subscription_screen.dart',
      );
      expect(screen, contains("environment == 'Sandbox'"));
    });
  });

  group('the client is a messenger, never a witness', () {
    test('purchases go to the server before anything is granted', () {
      final store = _read('lib/features/premium/data/store_service.dart');
      expect(store, contains("'/purchases/apple'"));
      expect(store, contains('serverVerificationData'));
      // And what comes back drives a re-read of the server's truth, not a
      // local flag.
      expect(store, contains('refreshUser()'));
    });

    test('the coin shop cannot credit a balance locally', () {
      final shop = _code(
        'lib/features/premium/presentation/buy_giftcoins_screen.dart',
      );
      expect(shop, isNot(contains('balance +')));
      expect(shop, contains('storeServiceProvider'));
    });
  });
}
