import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/settings/settings_controller.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/app_notification.dart';
import 'notification_controller.dart';
import 'notification_repository.dart';

/// Everything push needs on the device.
///
/// Three jobs, and they are separate on purpose:
///
/// * Ask Firebase for this device's address and hand it to our server.
/// * Keep the list fresh when a push lands while the app is open.
/// * Take the reader where the notification points when they tap it.
///
/// The banner itself is drawn by the operating system, from text the server
/// wrote in the language this device registered with. Nothing here draws it —
/// see `docs/PUSH.md` for why the payload carries words at all when the rest
/// of the system carries only ids.
class PushService {
  PushService(this._ref);

  final Ref _ref;

  StreamSubscription<RemoteMessage>? _onMessage;
  StreamSubscription<String>? _onTokenRefresh;
  String? _registeredToken;
  bool _started = false;
  bool _available = false;

  /// Where a tapped notification should take the reader.
  ///
  /// Handed in by the app once the router exists, because a push can arrive
  /// before any screen has been built.
  void Function(String route)? navigate;

  Future<void> start() async {
    if (_started) return;
    _started = true;

    try {
      await Firebase.initializeApp();
      _available = true;
    } catch (e) {
      // No Firebase configuration in this build. In-app notifications are
      // unaffected, so this is a missing extra rather than a broken app.
      debugPrint('Push: Firebase unavailable — $e');
      return;
    }

    final messaging = FirebaseMessaging.instance;

    // Asked once. A permission prompt on first launch, before the person
    // knows what the app is, is the one most reliably refused — so this runs
    // after sign-in rather than at startup.
    final permission = await messaging.requestPermission();

    // No banner over an app that is already showing the same thing. The
    // socket has refreshed the list and made its own sound by then.
    await messaging.setForegroundNotificationPresentationOptions(
      alert: false,
      badge: true,
      sound: false,
    );

    _onMessage = FirebaseMessaging.onMessage.listen((_) {
      _ref.read(notificationControllerProvider.notifier).refresh();
    });
    FirebaseMessaging.onMessageOpenedApp.listen(_openFrom);

    // The app may have been started *by* a notification, in which case there
    // is no event to listen for — it already happened.
    final initial = await messaging.getInitialMessage();
    if (initial != null) _openFrom(initial);

    _onTokenRefresh = messaging.onTokenRefresh.listen(_register);

    if (permission.authorizationStatus == AuthorizationStatus.denied) {
      // Nothing to register against: iOS issues no APNs token to an app that
      // was refused, so asking for one would only stall. If they change their
      // mind in Settings, the next launch picks it up.
      debugPrint('Push: notifications were refused');
      return;
    }

    try {
      await _register(await _readToken(messaging));
    } catch (e) {
      // Push stays off until the next launch or the next token rotation.
      // Nothing else about the app depends on it, so this is not fatal.
      debugPrint('Push: could not read the token — $e');
    }
  }

  /// This device's address, once it has one.
  ///
  /// On iOS the FCM token is derived from an APNs token, and iOS delivers that
  /// asynchronously some time after the permission prompt is answered. Asking
  /// too early does not return null — `firebase_messaging` throws
  /// `apns-token-not-set`, and it throws on the one launch where the person has
  /// just said yes, which is the launch that matters. So the APNs token is
  /// waited for first, briefly and with a limit: a device that has not produced
  /// one within a few seconds is not going to.
  Future<String?> _readToken(FirebaseMessaging messaging) async {
    final needsApns = defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;

    if (needsApns) {
      var apns = await messaging.getAPNSToken();
      for (var attempt = 0; apns == null && attempt < _apnsAttempts; attempt++) {
        await Future<void>.delayed(_apnsInterval);
        apns = await messaging.getAPNSToken();
      }
      if (apns == null) {
        debugPrint('Push: iOS produced no APNs token — nothing to register');
        return null;
      }
    }

    return messaging.getToken();
  }

  static const _apnsAttempts = 10;
  static const _apnsInterval = Duration(milliseconds: 500);

  void _openFrom(RemoteMessage message) {
    final route = routeFor(
      message.data,
      selfId: _ref.read(currentUserProvider)?.id,
    );
    if (route != null) navigate?.call(route);
  }

  /// Where a push points.
  ///
  /// Built from the type and the ids that travel beside the banner text, so a
  /// tap lands on the thing it is about rather than on a generic list.
  /// <param name="selfId">The reader's own id. A liked post is theirs, and
  /// its route needs the author — without it the banner can only land on the
  /// list.</param>
  @visibleForTesting
  static String? routeFor(Map<String, dynamic> data, {String? selfId}) {
    final type = data['type'] as String?;
    final actorId = data['actorId'] as String?;
    final targetId = data['targetId'] as String?;

    bool has(String? value) => value != null && value.isNotEmpty;

    // A message is not one of the notification kinds and never will be — it
    // earns no row in the list, only a banner — so it is answered before the
    // enum is consulted rather than being forced into it.
    if (type == messageType) {
      return has(targetId) ? AppRoutes.chat(targetId!) : AppRoutes.messages;
    }

    return switch (NotificationKind.fromWire(type)) {
      // The tab that can answer it. Landing on the list of people who already
      // said yes leaves the reader to find what they were told about.
      NotificationKind.friendRequest => AppRoutes.friendRequests,
      NotificationKind.messageRequest => AppRoutes.messages,
      NotificationKind.friendAccepted =>
        has(actorId) ? AppRoutes.person(actorId!) : AppRoutes.notifications,
      NotificationKind.giftboxOpened =>
        has(targetId) ? AppRoutes.giftbox(targetId!) : AppRoutes.notifications,
      // The liked post is the reader's own, so they are its author. Never
      // the profile tab: this route is pushed, and pushing a shell branch
      // over the shell leaves the bottom tabs dead.
      NotificationKind.postLiked => has(targetId) && has(selfId)
          ? AppRoutes.post(selfId!, targetId!)
          : AppRoutes.notifications,
      // The slot that just filled, with the newcomer standing in it.
      NotificationKind.referralJoined => AppRoutes.referral,
      NotificationKind.unknown => AppRoutes.notifications,
    };
  }

  /// What the server calls a message push. Matches FirebasePushSender.cs.
  @visibleForTesting
  static const messageType = 'MESSAGE';

  Future<void> _register(String? token) async {
    if (!_available || token == null || token.isEmpty) return;
    if (token == _registeredToken) return;

    // Nobody to register it against yet. It is sent as soon as somebody
    // signs in.
    if (_ref.read(currentUserProvider) == null) return;

    try {
      await _ref.read(notificationRepositoryProvider).registerDevice(
        token,
        // What language to write the banner in. The device is the only thing
        // that knows, and this is the moment it can say so.
        language: _ref.read(settingsControllerProvider).locale?.languageCode ??
            WidgetsBinding.instance.platformDispatcher.locale.languageCode,
      );
      _registeredToken = token;
    } catch (e) {
      debugPrint('Push: could not register the device — $e');
    }
  }

  /// Called when the signed-in person changes.
  Future<void> onIdentityChanged() async {
    final previous = _registeredToken;
    _registeredToken = null;

    if (_ref.read(currentUserProvider) == null) {
      // Signed out. The device is forgotten so the next person to hold this
      // phone does not receive the last person's notifications.
      if (previous != null) {
        try {
          await _ref.read(notificationRepositoryProvider).forgetDevice(previous);
        } catch (_) {
          // Best effort. The server also moves a token to whoever registers
          // it next, so a missed deregistration corrects itself at the next
          // sign-in rather than leaving it pointed at the wrong account.
        }
      }
      return;
    }

    if (!_started) {
      await start();
      return;
    }

    if (!_available) return;
    try {
      await _register(await _readToken(FirebaseMessaging.instance));
    } catch (e) {
      debugPrint('Push: could not read the token — $e');
    }
  }

  void dispose() {
    _onMessage?.cancel();
    _onTokenRefresh?.cancel();
  }
}

final pushServiceProvider = Provider<PushService>((ref) {
  final service = PushService(ref);
  ref.onDispose(service.dispose);
  return service;
});
