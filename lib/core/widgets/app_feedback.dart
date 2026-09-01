import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../feedback/app_haptics.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'responsive.dart';

/// Re-exported so the many screens that already import this file for
/// [AppFeedback] keep reaching [AppHaptics] the same way. The two belong
/// together at the call site — something happened, and the app says so in
/// words and in the hand at the same moment.
export '../feedback/app_haptics.dart';
import '../../features/media/domain/media.dart';
import 'user_avatar.dart';

enum AppFeedbackVariant { success, error, warning, info, message }

@immutable
class AppFeedbackMessage {
  const AppFeedbackMessage({
    required this.id,
    required this.variant,
    required this.title,
    this.description,
    this.duration = const Duration(seconds: 3),
    this.avatar,
    this.badge,
    this.onTap,
  });

  final int id;
  final AppFeedbackVariant variant;
  final String title;
  final String? description;
  final Duration duration;

  /// Shown instead of the variant icon. An arriving message is from a person,
  /// and their face says who faster than their name does.
  final Media? avatar;

  /// A short qualifier beside the title — "message request" and the like.
  final String? badge;

  /// What tapping the card does. Without one, tapping only dismisses.
  final VoidCallback? onTap;
}

/// Queued feedback. One message is visible at a time; the rest wait their
/// turn, so a burst of results never stacks five cards over the content.
class AppFeedbackController extends StateNotifier<AppFeedbackMessage?> {
  AppFeedbackController() : super(null);

  final Queue<AppFeedbackMessage> _queue = Queue();
  Timer? _timer;
  int _nextId = 0;

  void show(
    AppFeedbackVariant variant,
    String title, {
    String? description,
    Duration? duration,
    Media? avatar,
    String? badge,
    VoidCallback? onTap,
  }) {
    final message = AppFeedbackMessage(
      id: _nextId++,
      variant: variant,
      title: title,
      description: description,
      duration: duration ?? const Duration(seconds: 3),
      avatar: avatar,
      badge: badge,
      onTap: onTap,
    );

    // Repeating the visible message would just flicker it. Two messages from
    // the same person are not a repeat, though, so incoming chat cards are
    // exempt — that is a second message arriving, not the same one twice.
    if (variant != AppFeedbackVariant.message &&
        state?.title == title &&
        state?.variant == variant) {
      return;
    }

    // The hand hears about it at the same moment the eye does. Doing this
    // here rather than at every call site is what makes it consistent: there
    // is no result in the app that is announced in words but not in feel.
    switch (variant) {
      case AppFeedbackVariant.success:
        AppHaptics.success();
      case AppFeedbackVariant.error:
        AppHaptics.error();
      case AppFeedbackVariant.warning:
        AppHaptics.warning();
      case AppFeedbackVariant.info:
      case AppFeedbackVariant.message:
        // An arriving message is not a result of anything the user just did,
        // and a buzz for someone else's action is an interruption.
        break;
    }

    _queue.add(message);
    if (state == null) _next();
  }

  void dismiss() {
    _timer?.cancel();
    _timer = null;
    state = null;
    // Let the exit animation finish before the next one slides in.
    Future<void>.delayed(const Duration(milliseconds: 220), () {
      if (mounted && state == null) _next();
    });
  }

  void _next() {
    if (_queue.isEmpty) return;
    final message = _queue.removeFirst();
    state = message;
    _timer?.cancel();
    _timer = Timer(message.duration, dismiss);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final appFeedbackProvider =
    StateNotifierProvider<AppFeedbackController, AppFeedbackMessage?>(
      (ref) => AppFeedbackController(),
    );

/// Entry point used everywhere instead of `ScaffoldMessenger`.
///
/// ```dart
/// AppFeedback.success(context, 'Arkadaşlık isteği gönderildi');
/// ```
abstract final class AppFeedback {
  static void success(
    BuildContext context,
    String title, {
    String? description,
  }) => _show(context, AppFeedbackVariant.success, title, description);

  static void error(
    BuildContext context,
    String title, {
    String? description,
  }) => _show(context, AppFeedbackVariant.error, title, description);

  static void warning(
    BuildContext context,
    String title, {
    String? description,
  }) => _show(context, AppFeedbackVariant.warning, title, description);

  static void info(BuildContext context, String title, {String? description}) =>
      _show(context, AppFeedbackVariant.info, title, description);

  /// An arriving chat message.
  ///
  /// Takes a [Ref] rather than a [BuildContext] because the caller is the
  /// realtime layer, which has no widget tree to stand in. It stays on screen
  /// longer than a result toast: there is something here to read, not just
  /// something to acknowledge.
  static void message(
    Ref ref, {
    required String title,
    required String body,
    Media? avatar,
    String? badge,
    VoidCallback? onTap,
  }) => ref.read(appFeedbackProvider.notifier).show(
    AppFeedbackVariant.message,
    title,
    description: body,
    duration: const Duration(milliseconds: 4500),
    avatar: avatar,
    badge: badge,
    onTap: onTap,
  );

  static void _show(
    BuildContext context,
    AppFeedbackVariant variant,
    String title,
    String? description,
  ) {
    ProviderScope.containerOf(context, listen: false)
        .read(appFeedbackProvider.notifier)
        .show(variant, title, description: description);
  }
}

/// Mounted once, above every route, from `MaterialApp.builder`.
class AppFeedbackHost extends ConsumerWidget {
  const AppFeedbackHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final message = ref.watch(appFeedbackProvider);

    return Stack(
      children: [
        child,
        // Anchored to the top: the bottom belongs to the navigation bar and
        // the create button, and covering those hides what the user just did.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: PageWidth(
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, -0.35),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: message == null
                      ? const SizedBox.shrink(key: ValueKey('none'))
                      : _FeedbackCard(
                          key: ValueKey(message.id),
                          message: message,
                          onDismiss: () =>
                              ref.read(appFeedbackProvider.notifier).dismiss(),
                        ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({
    super.key,
    required this.message,
    required this.onDismiss,
  });

  final AppFeedbackMessage message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final (icon, accent) = switch (message.variant) {
      AppFeedbackVariant.success => (Icons.check_circle, palette.success),
      AppFeedbackVariant.error => (Icons.error_outline, palette.error),
      AppFeedbackVariant.warning => (
        Icons.warning_amber_rounded,
        palette.primary,
      ),
      AppFeedbackVariant.info => (Icons.info_outline, palette.mutedText),
      AppFeedbackVariant.message => (
        Icons.chat_bubble_outline,
        palette.primary,
      ),
    };

    return Semantics(
      liveRegion: true,
      label: message.description == null
          ? message.title
          : '${message.title}. ${message.description}',
      child: Dismissible(
        key: ValueKey('feedback-${message.id}'),
        direction: DismissDirection.up,
        onDismissed: (_) => onDismiss(),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              // Acting on it also gets it out of the way; leaving the card up
              // over the screen it just opened would be the app talking over
              // itself.
              message.onTap?.call();
              onDismiss();
            },
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: palette.border),
                boxShadow: [
                  BoxShadow(
                    color: palette.shadow,
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.variant == AppFeedbackVariant.message)
                    UserAvatar(
                      media: message.avatar,
                      fallbackLabel: message.title,
                      size: 36,
                    )
                  else
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Icon(icon, size: 18, color: accent),
                    ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  message.title,
                                  // Two lines when the title is the whole
                                  // message. One when something is written
                                  // under it — there the title is a name or a
                                  // heading, and a name that wraps is a name
                                  // that looks broken.
                                  maxLines: message.description == null
                                      ? 2
                                      : 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleSmall,
                                ),
                              ),
                              if (message.badge != null) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.surface2,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.pill,
                                    ),
                                    border: Border.all(color: palette.border),
                                  ),
                                  child: Text(
                                    message.badge!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(color: palette.mutedText),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (message.description != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            message.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: palette.mutedText),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}


