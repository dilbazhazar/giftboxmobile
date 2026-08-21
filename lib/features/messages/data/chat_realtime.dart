import 'dart:async';
import 'package:go_router/go_router.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/realtime/realtime_client.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/chat_models.dart';
import 'chat_repository.dart';
import '../../../core/app_lifecycle.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../media/domain/media.dart';
import '../../friends/data/friendship_repository.dart';
import '../../profile/presentation/public_profile_screen.dart';
import '../../notifications/data/notification_controller.dart';

/// Matches the chat route, so the open thread can be read off the router.
final _chatRoute = RegExp(r'^/chat/([^/]+)$');

/// The conversation a route path is showing, or null if it is showing anything
/// else.
///
/// Pulled out as a plain function so the one decision this whole mechanism
/// rests on can be tested without a router, a socket or a widget tree.
String? chatIdFromLocation(String location) =>
    _chatRoute.firstMatch(location)?.group(1);

/// The conversation the router currently has on top, if any.
///
/// Reads the deepest match rather than the match list's `uri`. Those are not
/// the same thing: `context.push` leaves the list's uri pointing at whatever
/// was underneath, so asking it reports the tab behind the chat and every
/// message arrives looking unread while the user is staring at it.
String? openChatIdOf(GoRouter router) {
  final match = router.routerDelegate.currentConfiguration.lastOrNull;
  return match == null ? null : chatIdFromLocation(match.matchedLocation);
}

/// Applies what the server pushes to the state the screens already read.
///
/// Nothing here is the source of truth. Every one of these events has a REST
/// equivalent that the app falls back to on the next load, so a missed event
/// costs a refresh and never a message.
class ChatRealtime {
  ChatRealtime(this._ref);

  final Ref _ref;

  StreamSubscription<RealtimeEvent>? _subscription;
  bool _started = false;

  Future<void> start() async {
    if (_started || !AppConfig.useLiveSocial) return;
    _started = true;

    final client = _ref.read(realtimeClientProvider);
    _subscription = client.events.listen(_onEvent);
    await client.start();
  }

  Future<void> stop() async {
    _started = false;
    await _subscription?.cancel();
    _subscription = null;
    await _ref.read(realtimeClientProvider).stop();
  }

  /// Which conversation is on screen, asked of the router.
  ///
  /// The router already knows what is being shown, so this is derived rather
  /// than tracked. A flag set on open and cleared on close is a flag that
  /// survives every way a screen can go away without running its own teardown
  /// — and a stale one here means every later message in that thread is
  /// silently marked read from whatever screen the user is actually on.
  String? get _openConversationId =>
      openChatIdOf(_ref.read(routerProvider));

  /// True when a thread is genuinely in front of the user.
  ///
  /// Both halves are needed: a chat can sit at the top of the navigator under
  /// a locked phone, and that is not reading either.
  bool _isReading(String conversationId) =>
      _openConversationId == conversationId &&
      _ref.read(appIsForegroundProvider);

  /// Marks the open thread read when the app comes back to the front.
  ///
  /// Lives here rather than on the chat screen so there is one answer to "is
  /// the user reading", instead of a screen and a service disagreeing.
  void _onForeground(bool foreground) {
    if (!foreground) return;
    final open = _openConversationId;
    if (open == null) return;
    _ref.read(conversationsProvider.notifier).markRead(open);
  }

  /// Tells the other side we are typing. Best effort by design.
  void typing(String conversationId, String peerId, {required bool isTyping}) {
    _ref.read(realtimeClientProvider).invoke('Typing', [
      conversationId,
      peerId,
      isTyping,
    ]);
  }

  void _onEvent(RealtimeEvent event) {
    switch (event.name) {
      case RealtimeEvent.message:
        _onMessage(event.payload);
      case RealtimeEvent.read:
        _onRead(event.payload);
      case RealtimeEvent.delivered:
        _onDelivered(event.payload);
      case RealtimeEvent.typing:
        _onTyping(event.payload);
      case RealtimeEvent.presence:
        _onPresence(event.payload);
      case RealtimeEvent.conversation:
        _onConversationChanged(event.payload);
      case RealtimeEvent.notification:
        // The socket says only that something arrived. The list itself is
        // read from the API, which is the only place that knows how several
        // events collapse into one line — a socket that carried the line
        // would have to duplicate that and would drift from it.
        _ref.read(notificationControllerProvider.notifier).onRealtimeEvent();
      case RealtimeEvent.friendship:
        _onFriendshipChanged();
    }
  }

  void _onMessage(Map<String, dynamic> payload) {
    // The server wraps the message so the client knows who it is from and
    // whether it is news at all. Older payloads were bare, so a bare one is
    // still read rather than dropped.
    final envelope = payload['message'] is Map<String, dynamic>
        ? payload
        : <String, dynamic>{'kind': 'MESSAGE', 'message': payload};

    final ChatMessage message;
    try {
      message = ChatMessage.fromJson(
        envelope['message'] as Map<String, dynamic>,
      );
    } catch (_) {
      // A payload we cannot read means the client is older than the server.
      // The thread still loads correctly over REST, so this is survivable.
      return;
    }

    final isUpdate = envelope['kind'] == 'UPDATE';

    final isReading = _isReading(message.conversationId);

    _ref
        .read(conversationsProvider.notifier)
        .applyIncoming(message, isOpen: isReading, isUpdate: isUpdate);

    // Only touches a thread that is already on screen; building one just to
    // receive into it would leak a controller per stranger who writes.
    _ref
        .read(messagesControllerProvider(message.conversationId).notifier)
        .applyIncoming(message);

    if (isReading) {
      _ref
          .read(conversationsProvider.notifier)
          .markRead(message.conversationId);
      return;
    }

    // A reaction is not an arrival. Announcing a thumbs-up the way a message
    // is announced would train people to ignore the notification that matters.
    if (isUpdate || message.isMine) return;

    _notify(envelope, message);
  }

  /// Puts an arriving message on screen when the user is somewhere else.
  ///
  /// Only while the app is in front of them: a card that appears the instant
  /// they unlock the phone, for something that arrived an hour ago, is noise.
  /// That case belongs to push notifications, which this app does not have yet.
  void _notify(Map<String, dynamic> envelope, ChatMessage message) {
    if (!_ref.read(appIsForegroundProvider)) return;

    final sender = envelope['sender'];
    if (sender is! Map<String, dynamic>) return;

    final name = (sender['displayName'] as String?)?.trim();
    final username = sender['username'] as String?;
    final title = (name == null || name.isEmpty) ? (username ?? '') : name;
    if (title.isEmpty) return;

    final body = message.text?.trim();
    if (body == null || body.isEmpty) return;

    final l10n = _localizations;
    AppFeedback.message(
      _ref,
      title: title,
      body: body,
      avatar: sender['avatar'] == null
          ? null
          : Media.fromJson(sender['avatar'] as Map<String, dynamic>),
      // A stranger's first message is worth seeing, but worth labelling: it
      // arrived because they typed your code, not because you know them.
      badge: envelope['conversationKind'] == 'REQUEST'
          ? l10n?.messageRequestBadge
          : null,
      onTap: () =>
          _ref.read(routerProvider).push(AppRoutes.chat(message.conversationId)),
    );
  }

  /// The strings, read through the router's own navigator.
  ///
  /// The realtime layer sits outside the widget tree and has no context of its
  /// own; the one word it needs is worth borrowing rather than hardcoding in
  /// two languages.
  AppLocalizations? get _localizations {
    final context = _ref
        .read(routerProvider)
        .routerDelegate
        .navigatorKey
        .currentContext;
    return context == null ? null : AppLocalizations.of(context);
  }

  void _onDelivered(Map<String, dynamic> payload) {
    final conversationId = payload['conversationId'] as String?;
    final until = payload['until'] as String?;
    if (conversationId == null || until == null) return;

    _ref
        .read(messagesControllerProvider(conversationId).notifier)
        .applyDelivered(DateTime.parse(until).toLocal());
  }

  void _onRead(Map<String, dynamic> payload) {
    final conversationId = payload['conversationId'] as String?;
    final until = payload['until'] as String?;
    if (conversationId == null || until == null) return;

    _ref
        .read(messagesControllerProvider(conversationId).notifier)
        .applyRead(DateTime.parse(until).toLocal());
  }

  void _onTyping(Map<String, dynamic> payload) {
    final conversationId = payload['conversationId'] as String?;
    if (conversationId == null) return;

    final isTyping = payload['isTyping'] as bool? ?? false;
    _ref.read(peerTypingProvider(conversationId).notifier).state = isTyping;

    if (!isTyping) return;
    // The other end may go quiet without ever sending "stopped" — a killed app
    // sends nothing. Without this the indicator would stay up for good.
    Timer(const Duration(seconds: 6), () {
      final notifier = _ref.read(peerTypingProvider(conversationId).notifier);
      notifier.state = false;
    });
  }

  /// A thread changed shape — usually who may write in it.
  ///
  /// The event carries only the id; the truth is re-read over REST. This is
  /// what closes the composer the moment the other person unfriends you, even
  /// with the chat open on screen.
  void _onConversationChanged(Map<String, dynamic> payload) {
    final conversationId = payload['conversationId'] as String?;
    if (conversationId == null) return;
    _ref.read(conversationsProvider.notifier).refreshOne(conversationId);
  }

  /// The social graph moved: a request arrived or was answered, a friendship
  /// ended. Everything that renders a relationship re-reads.
  void _onFriendshipChanged() {
    _ref.invalidate(friendsProvider);
    _ref.invalidate(friendRequestsProvider);
    _ref.invalidate(publicProfileProvider);
  }

  void _onPresence(Map<String, dynamic> payload) {
    // Someone who has switched their own indicator off does not get to watch
    // everyone else's. The server already stops sending, and this makes sure
    // an event queued before the switch was flipped changes nothing.
    if (_ref.read(currentUserProvider)?.sharesPresence == false) return;

    final userId = payload['userId'] as String?;
    if (userId == null) return;
    _ref
        .read(conversationsProvider.notifier)
        .applyPresence(userId, payload['isOnline'] as bool? ?? false);
  }
}

final chatRealtimeProvider = Provider<ChatRealtime>((ref) {
  final realtime = ChatRealtime(ref);

  // Tied to the session, not to a screen: the socket exists so a message can
  // arrive while the user is looking at the map.
  ref.listen<bool>(
    authControllerProvider.select((auth) => auth.isAuthenticated),
    (_, signedIn) => signedIn ? realtime.start() : realtime.stop(),
    fireImmediately: true,
  );

  ref.listen<bool>(
    appIsForegroundProvider,
    (_, foreground) => realtime._onForeground(foreground),
  );

  ref.onDispose(realtime.stop);
  return realtime;
});
