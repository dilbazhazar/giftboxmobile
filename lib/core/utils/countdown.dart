import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One clock for the whole app.
///
/// Every Giftbox shows a live remaining-time ring, but giving each marker its
/// own `Timer` would mean dozens of timers and dozens of independent rebuilds.
/// A single stream ticks, and only the widgets that watch it rebuild.
///
/// A Giftbox lives 24 hours, so its ring advances 0.07% per minute — a minute
/// of resolution is far finer than the eye can read on a 46dp marker, and it
/// keeps the map at full frame rate.
final countdownTickProvider = StreamProvider<DateTime>((ref) {
  final controller = StreamController<DateTime>();
  controller.add(DateTime.now());

  final timer = Timer.periodic(
    const Duration(seconds: 60),
    (_) => controller.add(DateTime.now()),
  );

  ref.onDispose(() {
    timer.cancel();
    controller.close();
  });

  return controller.stream;
});

/// Faster tick for a single focused screen (the open Giftbox), where the
/// minutes label is read directly and should not sit stale.
final detailTickProvider = StreamProvider.autoDispose<DateTime>((ref) {
  final controller = StreamController<DateTime>();
  controller.add(DateTime.now());

  final timer = Timer.periodic(
    const Duration(seconds: 10),
    (_) => controller.add(DateTime.now()),
  );

  ref.onDispose(() {
    timer.cancel();
    controller.close();
  });

  return controller.stream;
});

abstract final class Countdown {
  /// Share of the lifetime still to run, clamped to 0..1.
  ///
  /// 1.0 = just dropped, 0.0 = expired.
  static double progress({
    required DateTime createdAt,
    required DateTime expiresAt,
    DateTime? now,
  }) {
    final moment = now ?? DateTime.now();
    final total = expiresAt.difference(createdAt).inMilliseconds;
    if (total <= 0) return 0;
    final remaining = expiresAt.difference(moment).inMilliseconds;
    return (remaining / total).clamp(0.0, 1.0);
  }
}
