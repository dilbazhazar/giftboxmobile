import 'dart:async';
import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_ids.dart';

/// Asking permission before asking for an advert.
///
/// Two questions in a fixed order, and the order is the whole point.
///
/// Google's User Messaging Platform asks the European one — whether ads may
/// use personal data at all — and it is what the GDPR and the Turkish KVKK
/// both want on record. Apple's App Tracking Transparency asks the second
/// one — whether this app may read the device's advertising identifier — and
/// the store rejects an app that reaches for that identifier without it.
///
/// UMP first, ATT second, because a person who has just told Google's form
/// they do not want personalised ads should not then be asked by iOS for the
/// identifier that would deliver them. Google's own guidance says the same.
///
/// Everything here degrades to "show a non-personalised ad": a form that
/// fails to load, a region with no form, a refused ATT prompt. The one thing
/// it never does is block the reward — the ad still plays, it is simply
/// chosen without knowing anything about the person watching.
class AdConsent {
  AdConsent._();

  static final AdConsent instance = AdConsent._();

  bool _started = false;
  bool _ready = false;

  /// Whether the SDK may request ads at all.
  ///
  /// False only where a person actively refused in the consent form. The ad
  /// button is hidden rather than shown-and-broken in that case.
  bool get canRequestAds => _ready;

  /// Runs both questions, once per launch.
  Future<void> ensure() async {
    if (_started) return;
    _started = true;

    try {
      await _requestConsent();

      // Apple's question, after Google's. Only iOS has one; on Android the
      // call does not exist and the identifier is governed by the UMP answer
      // alone.
      if (Platform.isIOS) await _requestTracking();

      await MobileAds.instance.initialize();

      // Test devices see the live unit without their taps counting as real
      // traffic. Debug builds already use Google's test unit; this is for the
      // developer's own handset on a release build, which is the only way to
      // see what a person will actually see.
      if (AdIds.testDevices.isNotEmpty) {
        await MobileAds.instance.updateRequestConfiguration(
          RequestConfiguration(testDeviceIds: AdIds.testDevices),
        );
      }

      _ready = await ConsentInformation.instance.canRequestAds();
    } catch (error) {
      // A consent form that will not load is not a reason to have no
      // rewarded ads; it is a reason to show ones that know nothing. The SDK
      // defaults to exactly that.
      debugPrint('ad consent: $error');
      _ready = true;
    }
  }

  Future<void> _requestConsent() async {
    final params = ConsentRequestParameters(
      // Under-18s cannot register, so this is always false — but it is stated
      // rather than left to the default, because the default is the thing
      // that changes silently in a library upgrade.
      tagForUnderAgeOfConsent: false,
    );

    await _wrap<void>((complete, fail) {
      ConsentInformation.instance.requestConsentInfoUpdate(
        params,
        () => complete(null),
        (error) => fail(error.message),
      );
    });

    // Shows the form only where one is required — the EEA, the UK, and
    // wherever else Google decides. Elsewhere it returns immediately.
    await _wrap<void>((complete, fail) {
      ConsentForm.loadAndShowConsentFormIfRequired((error) {
        if (error == null) {
          complete(null);
        } else {
          fail(error.message);
        }
      });
    });
  }

  Future<void> _requestTracking() async {
    final status =
        await AppTrackingTransparency.trackingAuthorizationStatus;

    // Asked once by the system, ever. Asking again when the answer is already
    // recorded does nothing, and the system dialogue only appears while the
    // app is in the foreground — which it is, because a person just tapped a
    // button to get here.
    if (status == TrackingStatus.notDetermined) {
      await AppTrackingTransparency.requestTrackingAuthorization();
    }
  }

  /// Turns the SDK's callback pairs into something that can be awaited.
  Future<T> _wrap<T>(
    void Function(void Function(T) complete, void Function(String) fail) run,
  ) {
    final completer = Completer<T>();
    run(
      (value) {
        if (!completer.isCompleted) completer.complete(value);
      },
      (message) {
        if (!completer.isCompleted) completer.completeError(message);
      },
    );
    return completer.future;
  }
}
