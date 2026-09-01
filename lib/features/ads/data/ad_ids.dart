import 'dart:io';

import 'package:flutter/foundation.dart';

/// The AdMob account, and the one ad unit in it.
///
/// Written down once. The app id also lives in `AndroidManifest.xml` and
/// `Info.plist` because the SDK reads it from there before any Dart runs — a
/// test in `test/features/ads_test.dart` holds the three copies together, so
/// a change made in one place fails rather than shipping a build that asks
/// the wrong account for adverts.
abstract final class AdIds {
  /// The app, as AdMob knows it.
  static const app = 'ca-app-pub-7461002640544663~9290206193';

  /// The rewarded unit — the only one. Nothing else in the app shows an ad.
  static const _rewarded = 'ca-app-pub-7461002640544663/8238295624';

  /// Google's own always-fills rewarded unit.
  ///
  /// Used in debug builds because requesting live ads from a development
  /// device is what gets an AdMob account suspended for invalid traffic, and
  /// an account suspension is not a thing that gets appealed quickly. A real
  /// device can still be pointed at the live unit by being registered as a
  /// test device — that is what [testDevices] is for, and it is the honest
  /// way to see the real thing before release.
  static const _rewardedTest = 'ca-app-pub-3940256099942544/5224354917';

  /// Android and iOS share the unit; the constant is here so that the day
  /// they do not, exactly one file changes.
  static String get rewarded => kReleaseMode ? _rewarded : _rewardedTest;

  /// Whether this build is asking for real adverts.
  static bool get isLive => kReleaseMode;

  /// Devices allowed to see live ads without counting as real traffic.
  ///
  /// AdMob prints the identifier in the device log the first time an ad is
  /// requested — `Use RequestConfiguration.Builder().setTestDeviceIds(...)`
  /// — and that string goes here. It is a per-phone id, not a person: it
  /// identifies the handset the developer is holding.
  static const testDevices = <String>[
    // iOS test device — filled in from the console log on first run.
  ];

  /// The platform, for the one or two places that need to say it.
  static String get platform => Platform.isIOS ? 'ios' : 'android';
}
