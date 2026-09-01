import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_consent.dart';
import 'ad_ids.dart';

/// How a rewarded view ended.
enum RewardedAdOutcome {
  /// Watched through. The only outcome that is paid for.
  earned,

  /// Closed early, or the ad never reported a reward.
  abandoned,

  /// Nothing to show — no fill, no network, consent refused.
  unavailable,
}

/// Loading a rewarded advert and playing it.
///
/// The format is what makes the rules the app promises true: a rewarded ad
/// cannot be skipped, and the SDK reports a reward only after it has been
/// watched through. Nothing here decides whether somebody earned something —
/// it reports what Google said, and the server decides.
///
/// One ad is kept loaded ahead of time, because the alternative is a button
/// that spins for four seconds after it is tapped. If the preloaded one has
/// been used, [show] loads on demand rather than refusing.
class RewardedAdService {
  RewardedAdService();

  RewardedAd? _loaded;
  bool _loading = false;

  /// What the last load said when it did not produce an ad.
  ///
  /// Kept because "no ad available" is four different situations wearing the
  /// same sentence — no fill, no network, a misconfigured unit, a publisher
  /// account that is not serving yet — and only the error code tells them
  /// apart. It is printed on a device where no debugger is attached.
  String? lastError;

  /// Whether an ad is sitting ready.
  bool get isReady => _loaded != null;

  /// Fetches one ahead of the tap. Safe to call repeatedly.
  Future<void> preload() async {
    if (_loaded != null || _loading) return;

    await AdConsent.instance.ensure();
    if (!AdConsent.instance.canRequestAds) return;

    _loading = true;
    try {
      _loaded = await _load();
    } finally {
      _loading = false;
    }
  }

  /// Plays one, and says how it ended.
  ///
  /// The reward flag comes from `onUserEarnedReward`, and the future settles
  /// on dismissal rather than on the reward — so the answer is given when the
  /// person is looking at the app again, which is when the coins should land.
  ///
  /// [viewId] is carried into Google's server-to-server callback as
  /// `custom_data`, which is what lets the confirmation that arrives at our
  /// backend name the view it is about. Without it the callback would be a
  /// signed message saying an advert was watched by somebody, somewhere.
  Future<RewardedAdOutcome> show({
    required String viewId,
    required String userId,
  }) async {
    await AdConsent.instance.ensure();
    if (!AdConsent.instance.canRequestAds) return RewardedAdOutcome.unavailable;

    final ad = _loaded ?? await _load();
    _loaded = null;
    if (ad == null) return RewardedAdOutcome.unavailable;

    // Set before showing, because it travels with the impression. Google
    // signs both values into the callback, so neither can be changed on the
    // way — which is the whole reason the reward can be trusted at all.
    ad.setServerSideOptions(
      ServerSideVerificationOptions(userId: userId, customData: viewId),
    );

    final done = Completer<RewardedAdOutcome>();
    var earned = false;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!done.isCompleted) {
          done.complete(
            earned ? RewardedAdOutcome.earned : RewardedAdOutcome.abandoned,
          );
        }
        // The next one starts loading while the reward animation plays, so
        // the second tap is as quick as the first.
        unawaited(preload());
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('rewarded ad failed to show: $error');
        ad.dispose();
        if (!done.isCompleted) done.complete(RewardedAdOutcome.unavailable);
      },
    );

    // Full screen, no system chrome. The format is already unskippable; this
    // only stops a navigation gesture from ending it by accident.
    ad.setImmersiveMode(true);

    await ad.show(onUserEarnedReward: (_, __) => earned = true);
    return done.future;
  }

  Future<RewardedAd?> _load() {
    final loaded = Completer<RewardedAd?>();

    RewardedAd.load(
      adUnitId: AdIds.rewarded,
      // Said out loud rather than left to the SDK to infer. Somebody who
      // refused tracking still gets an advert and still gets paid for it —
      // it is simply chosen knowing nothing about them, which is the only
      // kind we are allowed to ask for.
      request: AdRequest(
        nonPersonalizedAds: !AdConsent.instance.personalised,
      ),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          lastError = null;
          if (!loaded.isCompleted) loaded.complete(ad);
        },
        onAdFailedToLoad: (error) {
          // No fill is ordinary — an advertiser's budget ran out, or the
          // network is slow. The button says "not now" rather than "error".
          lastError = '${error.code} ${error.domain}: ${error.message}';
          debugPrint('rewarded ad failed to load: $error');
          if (!loaded.isCompleted) loaded.complete(null);
        },
      ),
    );

    return loaded.future;
  }

  void dispose() {
    _loaded?.dispose();
    _loaded = null;
  }
}
