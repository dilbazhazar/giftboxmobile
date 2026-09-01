import 'dart:async';
import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_ids.dart';

/// Asking permission before asking for an advert.
///
/// Three steps, and each one stands on its own.
///
/// Google's User Messaging Platform asks the European question — whether ads
/// may use personal data at all — and it is what the GDPR wants on record.
/// Apple's App Tracking Transparency asks the second one — whether this app
/// may read the device's advertising identifier — and the store rejects an
/// app that reaches for that identifier without it. Then the SDK is started.
///
/// UMP first, ATT second, because a person who has just told Google's form
/// they do not want personalised ads should not then be asked by iOS for the
/// identifier that would deliver them. Google's own guidance says the same.
///
/// What each step must **not** do is take the others down with it. They were
/// once in a single `try`, and a consent update that failed — which is what a
/// publisher account with no published message does — skipped the tracking
/// prompt and skipped starting the SDK, leaving an app that never asks for
/// permission and never has an ad to show. Two symptoms, one missing brace.
class AdConsent {
  AdConsent._();

  static final AdConsent instance = AdConsent._();

  bool _started = false;
  bool _ready = false;
  bool _initialised = false;
  bool _tracking = false;

  String _consentState = 'not started';
  String _trackingState = Platform.isIOS ? 'not asked' : 'n/a (android)';
  String _initState = 'not started';

  /// Whether the SDK may request ads at all.
  bool get canRequestAds => _ready && _initialised;

  /// Whether an advert may be chosen using anything about this person.
  ///
  /// On iOS that is the App Tracking Transparency answer and nothing else:
  /// without it there is no advertising identifier to personalise against, and
  /// asking for a personalised ad anyway would be asking for one we are not
  /// allowed to serve. Refusing does not mean no ad — it means an ad chosen
  /// knowing nothing, which is the request we then make explicitly.
  ///
  /// On Android the UMP answer governs and the SDK applies it itself.
  bool get personalised => Platform.isIOS ? _tracking : true;

  /// What happened, in the order it happened, for the diagnostics sheet.
  ///
  /// Every one of these has been the answer to "why is there no ad" at least
  /// once, and none of them is visible from the outside.
  Map<String, String> get report => {
    'consent': _consentState,
    'tracking': _trackingState,
    'sdk': _initState,
    'can request ads': '$canRequestAds',
    'personalised': '$personalised',
    'unit': AdIds.isLive ? 'live' : 'google test unit',
    'test devices': AdIds.testDevices.isEmpty
        ? 'none registered in code'
        : AdIds.testDevices.join(', '),
  };

  /// Runs all three, once per launch.
  Future<void> ensure() async {
    if (_started) return;
    _started = true;

    await _step(
      'consent',
      _requestConsent,
      (value) => _consentState = value,
    );

    if (Platform.isIOS) {
      await _step('tracking', _requestTracking, (v) => _trackingState = v);
    }

    // Always, whatever the two questions did. A consent form that would not
    // load is a reason to show adverts that know nothing about the person
    // watching — not a reason to show none.
    await _step('sdk', _startSdk, (value) => _initState = value);

    try {
      _ready = await ConsentInformation.instance.canRequestAds();
    } catch (error) {
      // Outside the EEA there is usually nothing to ask, and a publisher who
      // has answered nothing has refused nothing.
      debugPrint('ads: canRequestAds failed: $error');
      _ready = true;
    }
  }

  /// Runs one step, records what it said, and never lets it stop the next.
  Future<void> _step(
    String name,
    Future<String> Function() run,
    void Function(String) record,
  ) async {
    try {
      record(await run());
    } catch (error) {
      debugPrint('ads: $name failed: $error');
      record('failed: $error');
    }
  }

  Future<String> _requestConsent() async {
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
        (error) => fail('${error.errorCode}: ${error.message}'),
      );
    });

    // Shows the form only where one is required — the EEA, the UK, and
    // wherever else Google decides. Elsewhere it returns immediately, which
    // is not a failure and must not read like one.
    await _wrap<void>((complete, fail) {
      ConsentForm.loadAndShowConsentFormIfRequired((error) {
        if (error == null) {
          complete(null);
        } else {
          fail('${error.errorCode}: ${error.message}');
        }
      });
    });

    final status = await ConsentInformation.instance.getConsentStatus();
    return status.name;
  }

  Future<String> _requestTracking() async {
    final before = await AppTrackingTransparency.trackingAuthorizationStatus;

    // Asked once by the system, ever. If the device's global "Allow Apps to
    // Request to Track" is off, the status is already denied and no prompt
    // will ever appear — which looks exactly like an app that forgot to ask.
    if (before != TrackingStatus.notDetermined) {
      _tracking = before == TrackingStatus.authorized;
      return '${before.name} (already answered)';
    }

    final after = await AppTrackingTransparency.requestTrackingAuthorization();
    _tracking = after == TrackingStatus.authorized;
    return after.name;
  }

  Future<String> _startSdk() async {
    // Before initialize, which is where Google's documentation puts it: a
    // configuration applied afterwards does not reach the first request.
    if (AdIds.testDevices.isNotEmpty) {
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(testDeviceIds: AdIds.testDevices),
      );
    }

    final status = await MobileAds.instance.initialize();
    _initialised = true;

    // Every mediation adapter reports separately; when nothing has an advert
    // to give, this is the only place that says why.
    final adapters = status.adapterStatuses.entries
        .map((e) => '${e.key}=${e.value.state.name}')
        .join(', ');

    return adapters.isEmpty ? 'ready' : 'ready ($adapters)';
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
