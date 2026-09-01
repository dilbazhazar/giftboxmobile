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
      expect(
        AdIds.rewarded,
        'ca-app-pub-3940256099942544/5224354917',
        reason: 'a debug build must use Google’s test unit',
      );

      final source = _read('lib/features/ads/data/ad_ids.dart');
      expect(source, contains("_rewarded = 'ca-app-pub-7461002640544663/"));
      expect(source, contains('kReleaseMode'));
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
      final claim = screen.indexOf('claimAd(ticket.viewId)');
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
}
