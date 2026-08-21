import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/app_config.dart';
import '../../features/auth/data/auth_repository.dart';
import '../storage/secure_token_store.dart';

/// A SignalR connection, spoken directly rather than through a package.
///
/// The JSON protocol is a handshake frame and then newline-delimited — record
/// separator delimited, strictly — JSON objects. That is small enough to
/// implement here, and doing so keeps the app's realtime behaviour readable
/// and free of a third-party reconnect policy nobody on this project chose.
///
/// The connection is *not* load-bearing. Every write goes over REST and every
/// screen can rebuild itself from REST alone; the socket only saves a refresh.
/// That is deliberate — a chat that stops working when a socket drops is worse
/// than one that is a second late.
class RealtimeClient {
  RealtimeClient(this._tokenStore);

  final SecureTokenStore _tokenStore;

  /// SignalR delimits frames with the ASCII record separator.
  /// SignalR delimits frames with the ASCII record separator.
  static const _recordSeparator = '\u001e';

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnect;

  /// Grows with each failed attempt so a backend that is down is not hammered
  /// by every installed copy of the app at once.
  int _attempt = 0;
  bool _disposed = false;
  bool _connecting = false;

  final _events = StreamController<RealtimeEvent>.broadcast();

  /// Everything the server pushes. Never closed while the client lives, so a
  /// listener does not have to care whether the socket is currently up.
  Stream<RealtimeEvent> get events => _events.stream;

  final ValueNotifier<bool> connected = ValueNotifier(false);

  Future<void> start() async {
    if (_disposed || _connecting || _channel != null) return;
    _connecting = true;

    try {
      final token = await _tokenStore.readAccessToken();
      if (token == null || token.isEmpty) {
        _connecting = false;
        return;
      }

      // The handshake cannot carry an Authorization header, which is why the
      // server accepts a query token on this path and nowhere else.
      final uri = Uri.parse(
        '${AppConfig.realtimeBaseUrl.replaceFirst('https://', 'wss://')}'
        '/hubs/chat?access_token=$token',
      );

      final channel = WebSocketChannel.connect(uri);
      await channel.ready;

      channel.sink.add('{"protocol":"json","version":1}$_recordSeparator');

      _channel = channel;
      _subscription = channel.stream.listen(
        _onFrame,
        onDone: _onClosed,
        onError: (Object _) => _onClosed(),
        cancelOnError: true,
      );

      _attempt = 0;
      connected.value = true;
    } catch (_) {
      _scheduleReconnect();
    } finally {
      _connecting = false;
    }
  }

  void _onFrame(dynamic raw) {
    if (raw is! String) return;

    for (final part in raw.split(_recordSeparator)) {
      if (part.isEmpty) continue;

      final Map<String, dynamic> frame;
      try {
        frame = jsonDecode(part) as Map<String, dynamic>;
      } catch (_) {
        continue;
      }

      switch (frame['type']) {
        case 6:
          // Keep-alive. Answered in kind so the server does not drop us for
          // looking idle.
          _channel?.sink.add('{"type":6}$_recordSeparator');
        case 1:
          final args = frame['arguments'] as List<dynamic>?;
          if (args == null || args.isEmpty) continue;
          _events.add(
            RealtimeEvent(
              frame['target'] as String? ?? '',
              args.first as Map<String, dynamic>,
            ),
          );
        case 7:
          // The server is closing on purpose; reconnecting immediately would
          // fight it.
          _onClosed();
      }
    }
  }

  /// Fire-and-forget call to the hub. Silently dropped when offline.
  void invoke(String target, List<Object?> arguments) {
    final channel = _channel;
    if (channel == null) return;
    channel.sink.add(
      '${jsonEncode({'type': 1, 'target': target, 'arguments': arguments})}'
      '$_recordSeparator',
    );
  }

  void _onClosed() {
    connected.value = false;
    _subscription?.cancel();
    _subscription = null;
    _channel = null;
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    _reconnect?.cancel();

    // 1s, 2s, 4s… capped at half a minute. Long enough to ride out a tunnel,
    // short enough that coming back from one feels immediate.
    final seconds = (1 << _attempt.clamp(0, 5)).clamp(1, 30);
    _attempt++;
    _reconnect = Timer(Duration(seconds: seconds), start);
  }

  /// Drops the socket without scheduling a reconnect — used on sign-out, where
  /// the token that opened it is about to stop being valid.
  Future<void> stop() async {
    _reconnect?.cancel();
    _reconnect = null;
    _attempt = 0;
    await _subscription?.cancel();
    _subscription = null;
    await _channel?.sink.close();
    _channel = null;
    connected.value = false;
  }

  Future<void> dispose() async {
    _disposed = true;
    await stop();
    await _events.close();
    connected.dispose();
  }
}

@immutable
class RealtimeEvent {
  const RealtimeEvent(this.name, this.payload);

  final String name;
  final Map<String, dynamic> payload;

  static const message = 'message';
  static const read = 'read';
  static const delivered = 'delivered';
  static const conversation = 'conversation';
  static const friendship = 'friendship';
  static const typing = 'typing';
  static const presence = 'presence';

  /// Something arrived for the bell. Carries no payload on purpose —
  /// the list is read from the API, which is the only place that knows
  /// how several events collapse into one line.
  static const notification = 'notification';
}

final realtimeClientProvider = Provider<RealtimeClient>((ref) {
  final client = RealtimeClient(ref.watch(secureTokenStoreProvider));
  ref.onDispose(client.dispose);
  return client;
});
