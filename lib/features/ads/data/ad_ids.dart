import 'dart:io';

import 'package:flutter/foundation.dart';

/// The AdMob account, the one ad unit in it, and which of them a build asks.
///
/// The app id also lives in `AndroidManifest.xml` and `Info.plist` because the
/// SDK reads it from there before any Dart runs — a test in
/// `test/features/rewarded_ads_test.dart` holds the three copies together, so
/// a change made in one place fails rather than shipping a build that asks the
/// wrong account for adverts.
abstract final class AdIds {
  /// The app, as AdMob knows it.
  static const app = 'ca-app-pub-7461002640544663~9290206193';

  /// The rewarded unit — the only one. Nothing else in the app shows an ad.
  static const _rewardedLive = 'ca-app-pub-7461002640544663/8238295624';

  /// Google's own always-fills rewarded units.
  ///
  /// Two of them, because they are **not** the same on both platforms: asking
  /// iOS for the Android one is a request that goes out and never fills, which
  /// looks exactly like an account with no demand.
  static const _rewardedTestAndroid = 'ca-app-pub-3940256099942544/5224354917';
  static const _rewardedTestIos = 'ca-app-pub-3940256099942544/1712485313';

  /// Lets a **release** build ask for Google's test units.
  ///
  /// Without this there is no way to see a rewarded ad on a real device: a
  /// TestFlight build is a release build, a release build asks the live unit,
  /// and a live unit belonging to an account whose app is not published yet
  /// has almost nothing to serve. The advert never appears and nothing in the
  /// app is wrong.
  ///
  /// Never set for a store build. It is opt-in per build, off by default, and
  /// the diagnostics sheet says in plain words which unit is being asked.
  ///
  ///     flutter build ipa --release --dart-define=ADMOB_ALLOW_TEST_ADS=true
  static const _allowTestAdsInRelease = bool.fromEnvironment(
    'ADMOB_ALLOW_TEST_ADS',
  );

  /// Whether this build is asking for real adverts.
  static bool get isLive => kReleaseMode && !_allowTestAdsInRelease;

  /// The unit this build will actually request.
  static String get rewarded {
    if (isLive) return _rewardedLive;
    return Platform.isIOS ? _rewardedTestIos : _rewardedTestAndroid;
  }

  /// Devices allowed to see live ads without counting as real traffic.
  ///
  /// Given at build time rather than committed, because it identifies whichever
  /// handset a developer is holding this month:
  ///
  ///     --dart-define=ADMOB_TEST_DEVICE_IDS=33BE2250B43518CC,ABCD…
  ///
  /// The SDK prints the value to the device log the first time an ad is
  /// requested. Registering it matters: without it, hand-testing a build on
  /// real units produces real impressions on our own inventory, which is the
  /// most common reason AdMob closes an account.
  static const _testDevicesRaw = String.fromEnvironment(
    'ADMOB_TEST_DEVICE_IDS',
  );

  static List<String> get testDevices => _testDevicesRaw
      .split(',')
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toList(growable: false);

  /// Why a hand-tested build might be poisoning its own inventory.
  ///
  /// Null when there is nothing to say.
  static String? get invalidTrafficWarning {
    if (!isLive || testDevices.isNotEmpty) return null;
    return 'live unit, no test device registered — every impression here is '
        'real traffic on our own inventory';
  }

  /// The platform, for the one or two places that need to say it.
  static String get platform => Platform.isIOS ? 'ios' : 'android';
}
