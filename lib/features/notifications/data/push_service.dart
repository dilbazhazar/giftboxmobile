import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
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
    await messaging.requestPermission();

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
    await _register(await messaging.getToken());
  }

  void _openFrom(RemoteMessage message) {
    final route = routeFor(message.data);
    if (route != null) navigate?.call(route);
  }

  /// Where a push points.
  ///
  /// Built from the type and the ids that travel beside the banner text, so a
  /// tap lands on the thing it is about rather than on a generic list.
  @visibleForTesting
  static String? routeFor(Map<String, dynamic> data) {
    final kind = NotificationKind.fromWire(data['type'] as String?);
    final actorId = data['actorId'] as String?;
    final targetId = data['targetId'] as String?;

    bool has(String? value) => value != null && value.isNotEmpty;

    return switch (kind) {
      NotificationKind.friendRequest => AppRoutes.friends,
      NotificationKind.messageRequest => AppRoutes.messages,
      NotificationKind.friendAccepted =>
        has(actorId) ? AppRoutes.person(actorId!) : AppRoutes.notifications,
      NotificationKind.giftboxOpened =>
        has(targetId) ? AppRoutes.giftbox(targetId!) : AppRoutes.notifications,
      // The liked post is the reader's own, so their profile is where it is.
      NotificationKind.postLiked => AppRoutes.profile,
      NotificationKind.unknown => AppRoutes.notifications,
    };
  }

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
      await _register(await FirebaseMessaging.instance.getToken());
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
