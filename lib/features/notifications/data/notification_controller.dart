import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/feedback/app_sounds.dart';
import '../../auth/presentation/auth_controller.dart';
import '../domain/app_notification.dart';
import 'notification_repository.dart';

/// The list behind the bell.
///
/// Fed by the socket, which says only that something arrived — the list itself
/// is always read from the API, because the API is the only place that knows
/// how several events collapse into one line. A socket that carried the line
/// would have to duplicate that logic and would drift from it.
class NotificationController extends StateNotifier<AsyncValue<NotificationPage>> {
  NotificationController(this._ref) : super(const AsyncValue.loading()) {
    load();
  }

  final Ref _ref;
  bool _loadingMore = false;

  NotificationRepository get _repository =>
      _ref.read(notificationRepositoryProvider);

  Future<void> load() async {
    state = await AsyncValue.guard(_repository.list);
  }

  /// Pull to refresh. Keeps what is on screen while the answer is in flight,
  /// so the list does not blink back to a spinner under the finger.
  Future<void> refresh() async {
    final next = await AsyncValue.guard(_repository.list);
    if (!mounted) return;
    if (next.hasValue || !state.hasValue) state = next;
  }

  /// Something arrived while the app was open.
  Future<void> onRealtimeEvent() async {
    final before = state.valueOrNull?.unreadCount ?? 0;
    await refresh();
    if (!mounted) return;

    // Only when the number actually went up. A refresh that happens to run
    // while nothing new arrived must not make a sound, or the app chirps at
    // itself.
    final after = state.valueOrNull?.unreadCount ?? 0;
    if (after > before) AppSounds.notification();
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (_loadingMore || current == null || !current.hasMore) return;

    _loadingMore = true;
    try {
      final next = await _repository.list(cursor: current.nextCursor);
      if (!mounted) return;
      state = AsyncValue.data(
        NotificationPage(
          items: [...current.items, ...next.items],
          nextCursor: next.nextCursor,
          unreadCount: current.unreadCount,
        ),
      );
    } catch (_) {
      // A page that failed to arrive is not a reason to throw away the ones
      // that did. The next scroll to the end tries again.
    } finally {
      _loadingMore = false;
    }
  }

  /// Opening the list is reading it.
  Future<void> markAllRead() async {
    final current = state.valueOrNull;
    if (current == null || current.unreadCount == 0) return;

    // Optimistic: the badge clears as the screen opens, not a round trip
    // later. Nothing is lost if the call fails — the next read shows the true
    // number again.
    state = AsyncValue.data(
      NotificationPage(
        items: current.items,
        nextCursor: current.nextCursor,
        unreadCount: 0,
      ),
    );

    try {
      await _repository.markAllRead();
    } catch (_) {
      // Left alone deliberately: a badge that reappears is better than one
      // that argues with the server.
    }
  }
}

final notificationControllerProvider =
    StateNotifierProvider<NotificationController, AsyncValue<NotificationPage>>(
      NotificationController.new,
    );

/// What the bell shows. Zero draws nothing at all.
final unreadNotificationCountProvider = Provider<int>((ref) {
  // Signed out, there is nobody to have notifications.
  if (ref.watch(currentUserProvider) == null) return 0;
  return ref.watch(notificationControllerProvider).valueOrNull?.unreadCount ?? 0;
});
