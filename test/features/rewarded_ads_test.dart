import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/features/ads/data/ad_ids.dart';
import 'package:giftbox/features/premium/domain/daily_reward.dart';

String _read(String path) => File(path).readAsStringSync();

/// Five ads a day, paid only for being watched.
///
/// The rules live on the server; what these hold is that the app and the two
/// platform manifests agree with it and with each other. Nothing else runs
/// the three against one another, and the failure mode of drift is either an
/// app that crashes on launch or one that asks the wrong AdMob account for
/// adverts — both of which look like everything is fine until a device is in
/// somebody's hand.
void main() {
  group('the account is written down once', () {
    test('the app id is the same in Dart, the manifest and the plist', () {
      // The SDK reads it from the platform files before any Dart runs, so
      // there are necessarily three copies. Three copies that must be equal
      // is a test, not a comment.
      final manifest = _read('android/app/src/main/AndroidManifest.xml');
      final plist = _read('ios/Runner/Info.plist');

      expect(AdIds.app, startsWith('ca-app-pub-'));
      expect(manifest, contains(AdIds.app));
      expect(plist, contains(AdIds.app));

      expect(
        manifest,
        contains('com.google.android.gms.ads.APPLICATION_ID'),
        reason: 'the SDK crashes at launch without this key',
      );
      expect(plist, contains('GADApplicationIdentifier'));
    });

    test('a release build asks for the live unit, a debug build does not', () {
      // Requesting live ads from a development device is what gets an AdMob
      // account suspended for invalid traffic. The switch is on kReleaseMode,
      // which is false under the test runner.
      expect(AdIds.isLive, isFalse);
      expect(AdIds.rewarded, startsWith('ca-app-pub-3940256099942544/'));

      final source = _read('lib/features/ads/data/ad_ids.dart');
      expect(source, contains("_rewardedLive = 'ca-app-pub-7461002640544663/"));
      expect(source, contains('kReleaseMode'));
    });

    test('the test units are the right ones for each platform', () {
      // They are not the same on both. Asking iOS for the Android rewarded
      // test unit is a request that goes out and never fills — which looks
      // exactly like an account with no demand, and sends you looking in the
      // wrong place for a week.
      final source = _read('lib/features/ads/data/ad_ids.dart');
      expect(
        source,
        contains("_rewardedTestAndroid = 'ca-app-pub-3940256099942544/5224354917'"),
      );
      expect(
        source,
        contains("_rewardedTestIos = 'ca-app-pub-3940256099942544/1712485313'"),
      );
      expect(source, contains('Platform.isIOS ? _rewardedTestIos'));
    });

    test('a release build can be told to show test ads, on purpose', () {
      // Without this there is no way to see a rewarded ad on a real device
      // before the app is published: TestFlight is a release build, a release
      // build asks the live unit, and a live unit on an unlisted app has
      // almost nothing to serve. The advert never appears and nothing is
      // wrong. Off by default, opt-in per build, and shouted about in CI.
      final source = _read('lib/features/ads/data/ad_ids.dart');
      expect(source, contains("'ADMOB_ALLOW_TEST_ADS'"));
      expect(source, contains('bool.fromEnvironment('));
      expect(source, contains('kReleaseMode && !_allowTestAdsInRelease'));

      final ci = _read('codemagic.yaml');
      expect(ci, contains('--dart-define=ADMOB_ALLOW_TEST_ADS='));
      expect(ci, contains('--dart-define=ADMOB_TEST_DEVICE_IDS='));
      expect(ci, contains('NOT for a store submission'));
    });
  });

  group('what the stores will ask about', () {
    test('iOS explains tracking before it asks for the identifier', () {
      final plist = _read('ios/Runner/Info.plist');

      // Apple rejects an app that reaches for the advertising identifier
      // without this string, and rejects the string itself if it does not say
      // what the permission is for.
      expect(plist, contains('NSUserTrackingUsageDescription'));

      final purpose = RegExp(
        r'<key>NSUserTrackingUsageDescription</key>\s*<string>([^<]*)</string>',
      ).firstMatch(plist)!.group(1)!;

      expect(purpose.length, greaterThan(40));
      expect(purpose.toLowerCase(), contains('reklam'));
    });

    test('consent is asked in the order Google requires', () {
      // UMP first, ATT second. A person who has just refused personalised ads
      // in Google's form should not then be asked by iOS for the identifier
      // that would deliver them.
      final source = _read('lib/features/ads/data/ad_consent.dart');

      final ump = source.indexOf('_requestConsent()');
      final att = source.indexOf('_requestTracking()');
      expect(ump, greaterThan(-1));
      expect(att, greaterThan(ump));

      // And the ad still plays when the form fails: a broken consent fetch is
      // a reason to show an ad that knows nothing, not to show none.
      expect(source, contains('_ready = true;'));
    });

    test('one question failing does not take the others down', () {
      // They were in a single try. A consent update that failed — which is
      // what an account with no published message does — skipped the tracking
      // prompt and skipped starting the SDK, so the app never asked for
      // permission and never had an ad to show. Two symptoms, one brace.
      final source = _read('lib/features/ads/data/ad_consent.dart');

      // Each step is run through the same wrapper, which records what it said
      // and returns rather than propagating.
      expect('await _step('.allMatches(source).length, 3);
      expect(source, contains("'consent',"));
      expect(source, contains("_step('tracking'"));
      expect(source, contains("_step('sdk'"));
      expect(source, contains('record(await run());'));

      // And the SDK is started whatever the two questions did.
      final tracking = source.indexOf("_step('tracking'");
      final sdk = source.indexOf("_step('sdk'");
      expect(sdk, greaterThan(tracking));

      // Test devices are configured before initialize, where Google's
      // documentation puts it: applied afterwards it misses the first
      // request, which is the only one anybody is watching.
      final configure = source.indexOf('updateRequestConfiguration');
      final initialize = source.indexOf('MobileAds.instance.initialize()');
      expect(configure, greaterThan(-1));
      expect(initialize, greaterThan(configure));
    });

    test('a device can say what happened without a debugger', () {
      // Held, not tapped. "There is no ad right now" is four situations
      // wearing one sentence, and on a TestFlight build from Windows there is
      // no other way to tell them apart.
      final button = _read(
        'lib/features/premium/presentation/watch_ad_button.dart',
      );
      expect(button, contains('onLongPress'));

      final diagnostics = _read(
        'lib/features/ads/presentation/ad_diagnostics.dart',
      );
      expect(diagnostics, contains('getAdvertisingIdentifier'));
      expect(diagnostics, contains('matches no test device'));

      // The load error is kept rather than only printed, because printing is
      // exactly what cannot be read here.
      final service = _read('lib/features/ads/data/rewarded_ad_service.dart');
      expect(service, contains('lastError = '));
    });

    test('the ad networks that buy here can be told it worked', () {
      // SKAdNetwork is attribution without identifying anybody: iOS sends the
      // network a receipt saying an install came from its ad. It sends it
      // only to networks listed in the plist. A missing one gets no receipt,
      // its advertisers cannot see that their money worked, and they bid less
      // for space here — which is revenue lost, not privacy gained.
      final plist = _read('ios/Runner/Info.plist');

      expect(plist, contains('SKAdNetworkItems'));

      final ids = RegExp(r'<string>([a-z0-9]+)\.skadnetwork</string>')
          .allMatches(plist)
          .map((m) => m.group(1)!)
          .toList();

      expect(ids.length, greaterThanOrEqualTo(50));
      expect(ids.toSet().length, ids.length, reason: 'no duplicates');

      // Google's own is the one that must never be missing: it is the network
      // this app actually sells through.
      expect(ids, contains('cstr6suwn9'));
    });

    test('the ad is declared in the app, not only in the console', () {
      final pubspec = _read('pubspec.yaml');
      expect(pubspec, contains('google_mobile_ads:'));
      expect(pubspec, contains('app_tracking_transparency:'));
    });
  });

  group('the reward is the server’s to give', () {
    test('the app claims a view id and never an amount', () {
      final repository = _read(
        'lib/features/premium/data/visitors_repository.dart',
      );

      // The claim carries the view and nothing else. An amount sent from here
      // would be an amount the client got to choose.
      expect(repository, contains("'/rewards/ad/\$viewId/claim'"));
      expect(repository, contains("post<Map<String, dynamic>>('/rewards/ad')"));
    });

    test('an abandoned ad is not claimed', () {
      final screen = _read(
        'lib/features/premium/presentation/daily_rewards_screen.dart',
      );

      // The claim is reached only through the earned branch; anything else
      // returns before it. This is the rule the whole feature rests on — a
      // right that is spent on an ad somebody closed is a punishment for a
      // phone call arriving at the wrong moment.
      final guard = screen.indexOf('outcome != RewardedAdOutcome.earned');
      final claim = screen.indexOf('_settle(repository, ticket.viewId)');
      expect(guard, greaterThan(-1));
      expect(claim, greaterThan(guard));
      expect(screen.substring(guard, claim), contains('return;'));
    });

    test('the server counts the day, and the app only draws it', () {
      final service = _read(
        'backend/src/Giftbox.Application/Premium/RewardedAdService.cs',
      );
      final limits = _read(
        'backend/src/Giftbox.Domain/Entities/RewardedAdView.cs',
      );

      expect(limits, contains('DailyLimit = 5'));
      expect(limits, contains('Amount = GiftCoinPrices.DiscoverOpen'));

      // Spent at the claim, not at the start: an ad that failed to fill takes
      // nothing away from somebody who never saw one.
      final start = service.indexOf('StartAsync');
      final claim = service.indexOf('ClaimAsync');
      expect(service.indexOf('TrySpendAsync'), greaterThan(claim));
      expect(service.substring(start, claim), isNot(contains('TrySpendAsync')));
    });

    test('the amount and the allowance arrive together', () {
      // One fetch, so the screen cannot show a balance from one moment beside
      // a right from another.
      const json = {
        'balance': 90,
        'streak': 3,
        'claimedToday': false,
        'isPremium': false,
        'days': <Map<String, dynamic>>[],
        'resetsAt': '2026-09-02T00:00:00+03:00',
        'adsRemaining': 2,
        'adAmount': 15,
      };

      final rewards = DailyRewards.fromJson(json);
      expect(rewards.adsRemaining, 2);
      expect(rewards.adAmount, 15);
    });

    test('an older server that says nothing about ads hides the button', () {
      // The field is optional on the wire, and zero remaining with zero
      // amount is what a build talking to a server without this feature sees.
      final rewards = DailyRewards.fromJson({
        'balance': 0,
        'streak': 1,
        'claimedToday': false,
        'isPremium': false,
        'days': <Map<String, dynamic>>[],
        'resetsAt': '2026-09-02T00:00:00+03:00',
      });

      expect(rewards.adsRemaining, 0);
      expect(rewards.adAmount, 0);
    });
  });

  group('one way of installing an iOS plugin, on every machine', () {
    test('Swift Package Manager is pinned off in the pubspec', () {
      // Plugins are installed by SPM or by CocoaPods, chosen per plugin: one
      // that ships a Package.swift is handled by SPM and left out of the
      // Podfile entirely. That is fine until a plugin which is not SPM-ready
      // depends on one that is *by pod name* — then it asks CocoaPods for a
      // pod nobody declared, and the iOS build dies at `pod install` with
      //
      //   Unable to find a specification for `webview_flutter_wkwebview`
      //   depended upon by `google_mobile_ads`
      //
      // which is exactly what happened. A Windows machine turns SPM off by
      // itself because it cannot build for iOS, so this could only ever fail
      // on a macOS runner — the pin is what makes the two agree.
      final pubspec = _read('pubspec.yaml');
      expect(
        pubspec,
        contains('enable-swift-package-manager: false'),
        reason: 'CI and the developer machine must install plugins the same '
            'way, or the difference is only found by a failed build',
      );

      // Under `flutter: config:`, which is the key FlutterFeaturesConfig
      // reads. The older top-level spelling is refused by the manifest.
      final flutterSection = pubspec.substring(pubspec.indexOf('\nflutter:'));
      expect(flutterSection, contains('  config:'));
      expect(
        pubspec,
        isNot(contains('disable-swift-package-manager')),
        reason: 'that spelling has moved and is now a manifest error',
      );
    });

    test('the Podfile lets the ad SDK read its own private header', () {
      // google_mobile_ads imports <GoogleMobileAds/GoogleMobileAds_Beta.h>,
      // which the SDK ships under PrivateHeaders and leaves out of its module
      // map. This project uses use_frameworks! — Google Maps and Sign in with
      // Apple both need it — and inside a framework module Clang refuses a
      // non-modular include, so the archive fails after compiling for two
      // minutes:
      //
      //   Include of non-modular header inside framework module
      //   'google_mobile_ads.FLTAd_Internal'
      //
      // Two files in the plugin do it and no others; the flag is what lets
      // them through.
      final podfile = _read('ios/Podfile');
      expect(
        podfile,
        contains(
          "config.build_settings['CLANG_ALLOW_NON_MODULAR_INCLUDES_IN_"
          "FRAMEWORK_MODULES'] = 'YES'",
        ),
        reason: 'without it the iOS archive does not build',
      );

      final relax = podfile.indexOf('CLANG_ALLOW_NON_MODULAR');
      final pods = podfile.indexOf('installer.pods_project.targets');
      expect(pods, greaterThan(-1));
      expect(relax, greaterThan(pods));

      // And on Runner as well, which is the part that actually fixed it. A
      // module is built in the context of whoever imports it, and what
      // imports google_mobile_ads is GeneratedPluginRegistrant.m in Runner —
      // a target in a different project, which the Podfile cannot reach.
      // Setting it on the pods alone changed nothing, twice.
      final project = _read('ios/Runner.xcodeproj/project.pbxproj');
      expect(
        'CLANG_ALLOW_NON_MODULAR_INCLUDES_IN_FRAMEWORK_MODULES = YES;'
            .allMatches(project)
            .length,
        3,
        reason: 'Debug, Release and Profile all archive, so all three need it',
      );
    });

    test('the ad plugin is new enough to ship both integrations', () {
      // 5.x had no Package.swift at all, which is the half of the mismatch
      // that could not be fixed by configuration. 9.x ships both a podspec
      // and a Package.swift, so it works whichever way the pin is set — and
      // it carries Google Mobile Ads SDK 13, where 11 is being retired.
      final pubspec = _read('pubspec.yaml');
      final version = RegExp(r'google_mobile_ads:\s*\^(\d+)\.')
          .firstMatch(pubspec)!
          .group(1)!;
      expect(int.parse(version), greaterThanOrEqualTo(9));
    });
  });

  group('the phone is not the witness', () {
    test('the view id rides into Google’s callback', () {
      // custom_data is what lets a signed confirmation name the view it is
      // about. Without it the callback would be a signed message saying an
      // advert was watched by somebody, somewhere.
      final service = _read('lib/features/ads/data/rewarded_ad_service.dart');
      expect(service, contains('ServerSideVerificationOptions'));
      expect(service, contains('customData: viewId'));

      // Set before the ad is shown, because it travels with the impression.
      final set = service.indexOf('setServerSideOptions');
      final show = service.indexOf('ad.show(');
      expect(set, greaterThan(-1));
      expect(show, greaterThan(set));
    });

    test('the callback is signed, not authenticated', () {
      final controller = _read(
        'backend/src/Giftbox.Api/Controllers/PremiumController.cs',
      );

      // Google holds no session, so the endpoint is anonymous and the proof
      // is the signature over the query.
      expect(controller, contains('[AllowAnonymous]'));
      expect(controller, contains('rewards/ad/ssv'));

      // The raw query, cut at &signature=. Reading the parameters and
      // reassembling them would re-encode a character somewhere and nothing
      // would ever verify again.
      expect(controller, contains('Request.QueryString.Value'));
      expect(controller, contains(r'const string marker = "&signature=";'));
      expect(
        controller,
        isNot(contains('QueryHelpers.AddQueryString')),
        reason: 'the signed bytes must be the query exactly as it arrived',
      );
    });

    test('the signature is DER over SHA-256, and base64url', () {
      final verifier = _read(
        'backend/src/Giftbox.Infrastructure/Ads/AdSsvVerifier.cs',
      );

      // The obvious VerifyData overload expects a raw r||s pair and fails
      // silently on Google's DER encoding — a wrong answer that looks like a
      // forged callback.
      expect(verifier, contains('DSASignatureFormat.Rfc3279DerSequence'));
      expect(verifier, contains('HashAlgorithmName.SHA256'));
      expect(verifier, contains("Replace('-', '+')"));

      // An unknown key id refetches, but not more often than the floor: a
      // flood of forgeries must not become a flood of key fetches.
      expect(verifier, contains('MinimumRefetchGap'));
    });

    test('requiring verification is a setting that starts off', () {
      // Turning it on before the callback URL is live in the AdMob console
      // would mean no reward is ever paid, and the only symptom would be a
      // button that appears to do nothing.
      final compose = _read('backend/docker-compose.yml');
      expect(compose, contains('ADS_REQUIRE_VERIFICATION:-false'));
      expect(compose, contains('Ads__KeysUrl'));

      final service = _read(
        'backend/src/Giftbox.Application/Premium/RewardedAdService.cs',
      );
      expect(service, contains('settings.RequireVerification'));
      expect(service, contains('ErrorCodes.AdNotVerified'));
    });

    test('the app waits for the callback rather than insisting', () {
      final screen = _read(
        'lib/features/premium/presentation/daily_rewards_screen.dart',
      );

      // AD_NOT_VERIFIED is "not yet", not "no". Anything else is rethrown,
      // so a real error still surfaces instead of being retried nine times.
      expect(screen, contains("e.code != 'AD_NOT_VERIFIED'"));
      expect(screen, contains('rethrow'));

      // And when it never arrives, the app says the reward is coming —
      // because it is. Google pays the server, not the phone.
      expect(screen, contains('l10n.watchAdPending'));
    });

    test('a payment happens once, however many callbacks arrive', () {
      final service = _read(
        'backend/src/Giftbox.Application/Premium/RewardedAdService.cs',
      );
      final repository = _read(
        'backend/src/Giftbox.Infrastructure/Persistence/RewardedAdRepository.cs',
      );

      // Google retries a callback whose response it did not like. Three
      // guards, any one of which is enough: the stamp on the view, the day's
      // counter, and the ledger's unique index.
      expect(service, contains('if (earned is null) return;'));
      expect(repository, contains('"EarnedAt" IS NULL'));
      expect(repository, contains('"VerifiedAt" IS NULL'));
      expect(service, contains('GiftCoinReason.RewardedAd'));
    });
  });

  group('the countdown', () {
    test('reads as hours, minutes and seconds', () {
      String format(Duration d) {
        String two(int v) => v.toString().padLeft(2, '0');
        return '${two(d.inHours)}:${two(d.inMinutes % 60)}:'
            '${two(d.inSeconds % 60)}';
      }

      expect(
        format(const Duration(hours: 6, minutes: 4, seconds: 38)),
        '06:04:38',
      );
      expect(format(const Duration(seconds: 9)), '00:00:09');
      expect(format(const Duration(hours: 23, minutes: 59, seconds: 59)),
          '23:59:59');
    });

    test('never counts below zero', () {
      // A clock that reads -00:00:01 is a clock somebody screenshots.
      final source = _read(
        'lib/features/premium/presentation/watch_ad_button.dart',
      );
      expect(source, contains('left.isNegative ? Duration.zero : left'));
    });
  });

  group('the header holds still', () {
    test('the caption does not share the row', () {
      // It did, and there was no wording short enough to survive it: between
      // a balance, two round buttons and a close button, a 393-point phone
      // left about ninety points for a sentence. Now the row holds only
      // fixed-width controls and the caption has a line of its own.
      //
      // That it actually fits is not checked by reading the file — it is
      // built at every screen width in reward_header_layout_test.dart.
      final header = _read(
        'lib/features/premium/presentation/daily_rewards_header.dart',
      );

      expect(header, contains('WatchAdCircle('));
      expect(header, contains('WatchAdCaption('));

      final row = header.substring(
        header.indexOf('Row('),
        header.indexOf('WatchAdCaption('),
      );
      expect(
        row,
        isNot(contains('WatchAdCaption')),
        reason: 'the words belong on their own line, not in the row',
      );

      // The one thing in that row whose width nobody controls is the number,
      // so the number is what gives when space runs out.
      expect(_read('lib/core/widgets/giftcoin.dart'), contains('Flexible('));
    });

    test('the ad caption and the map countdown are the same widget', () {
      // Not "look alike" — are. Two pills on adjacent screens that were
      // written twice are two pills that drift.
      for (final screen in [
        'lib/features/premium/presentation/watch_ad_button.dart',
        'lib/features/premium/presentation/reward_dock.dart',
      ]) {
        final source = _read(screen);
        expect(source, contains('SlidingLabel('));
        expect(
          source,
          isNot(contains('class _SlidingLabel')),
          reason: 'the shared widget is the only copy',
        );
      }

      // And the style lives in one file, so changing it changes both.
      final label = _read('lib/core/widgets/sliding_label.dart');
      expect(label, contains('Colors.black.withValues(alpha: 0.68)'));
      expect(label, contains('fontSize: 11.5'));
      expect(label, contains('TextOverflow.ellipsis'));
    });

    test('a sentence with nothing under it gets two lines', () {
      // "Şu anda gösterilecek reklam yok, birazda…" — cut mid-word on one
      // line. A title that is the whole message may wrap; a title that is
      // somebody's name, with a message under it, may not.
      final feedback = _read('lib/core/widgets/app_feedback.dart');
      expect(
        feedback,
        contains('maxLines: message.description == null'),
      );
    });
  });
}
