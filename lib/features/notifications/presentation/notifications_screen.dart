import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_refresh.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../friends/data/friendship_repository.dart';
import '../../messages/presentation/messages_screen.dart';
import '../data/notification_controller.dart';
import '../domain/app_notification.dart';
import 'notification_row.dart';

/// Everything that happened to you, newest first.
///
/// Pending friend requests sit above the list rather than in it: they are a
/// decision waiting on you, not a record of something that already happened,
/// and burying them among the likes is how they go unanswered for a week.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);

    // Opening the list is reading it. Done after the first frame so the badge
    // clears as the screen appears rather than while it is still animating in.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(notificationControllerProvider.notifier)
        ..refresh()
        ..markAllRead();
      ref.invalidate(friendRequestsProvider);
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onScroll);
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    if (position.pixels >= position.maxScrollExtent - 400) {
      ref.read(notificationControllerProvider.notifier).loadMore();
    }
  }

  /// Where a line leads.
  ///
  /// Each kind goes where the thing it is about lives — a like to the post, a
  /// request to the tab that answers it. A notification that opens a generic
  /// screen makes the reader do the finding.
  void _open(AppNotification notification) {
    switch (notification.kind) {
      case NotificationKind.friendRequest:
        context.push(AppRoutes.friendRequests);
      case NotificationKind.messageRequest:
        // The inbox, on its requests tab. Requests are a tab there rather
        // than a screen, so the intent is handed over rather than addressed.
        ref.read(openMessageRequestsProvider.notifier).state = true;
        context.go(AppRoutes.messages);
      case NotificationKind.friendAccepted:
        final actor = notification.actor;
        if (actor != null) context.push(AppRoutes.person(actor.id));
      case NotificationKind.postLiked:
        // The post that was liked, opened directly. This used to push the
        // profile tab, which did two wrong things at once: it left the reader
        // to find the post themselves, and pushing a shell branch on top of
        // the shell left the bottom tabs dead until the app was restarted.
        final postId = notification.targetId;
        final me = ref.read(currentUserProvider)?.id;
        if (postId != null && me != null) {
          // The liked post is the reader's own — they are the author.
          context.push(AppRoutes.post(me, postId));
        }
      case NotificationKind.giftboxOpened:
        final id = notification.targetId;
        if (id != null) context.push(AppRoutes.giftbox(id));
      case NotificationKind.referralJoined:
        // To the page that shows the slot filling up — the news is the
        // progress, and the person who caused it is standing in it.
        context.push(AppRoutes.referral);
      case NotificationKind.unknown:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final page = ref.watch(notificationControllerProvider);
    final requests = ref.watch(friendRequestsProvider).valueOrNull ?? const [];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.notificationsTitle)),
      body: AppRefresh(
        onRefresh: () async {
          ref.invalidate(friendRequestsProvider);
          await ref.read(notificationControllerProvider.notifier).refresh();
        },
        child: page.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: AppSpacing.xxxl),
            children: [
              EmptyState(icon: Icons.wifi_off, title: l10n.errorGeneric),
            ],
          ),
          data: (data) {
            final rows = _rows(data.items, requests.length);

            if (rows.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(top: AppSpacing.xxxl),
                children: [
                  EmptyState(
                    icon: Icons.notifications_none,
                    title: l10n.noNotifications,
                    body: l10n.noNotificationsBody,
                  ),
                ],
              );
            }

            return ListView.builder(
              controller: _controller,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 110),
              itemCount: rows.length,
              itemBuilder: (context, i) => switch (rows[i]) {
                _RequestsRow() => _PendingRequests(
                  requests: requests,
                  onTap: () => context.push(AppRoutes.friendRequests),
                ),
                _HeadingRow(:final day) => _Heading(day: day),
                _NotificationEntry(:final notification) => NotificationRow(
                  notification: notification,
                  onTap: () => _open(notification),
                  onActorTap: (actor) =>
                      context.push(AppRoutes.person(actor.id)),
                ),
              },
            );
          },
        ),
      ),
    );
  }

  /// Flattens the list into rows, inserting a heading whenever the day turns.
  List<_Row> _rows(List<AppNotification> items, int pendingCount) {
    final now = DateTime.now();
    final rows = <_Row>[];

    if (pendingCount > 0) rows.add(const _RequestsRow());

    NotificationDay? day;
    for (final item in items) {
      final itemDay = item.dayRelativeTo(now);
      if (itemDay != day) {
        day = itemDay;
        rows.add(_HeadingRow(itemDay));
      }
      rows.add(_NotificationEntry(item));
    }

    return rows;
  }
}

sealed class _Row {
  const _Row();
}

final class _RequestsRow extends _Row {
  const _RequestsRow();
}

final class _HeadingRow extends _Row {
  const _HeadingRow(this.day);
  final NotificationDay day;
}

final class _NotificationEntry extends _Row {
  const _NotificationEntry(this.notification);
  final AppNotification notification;
}

class _Heading extends StatelessWidget {
  const _Heading({required this.day});

  final NotificationDay day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xl,
        AppSpacing.page,
        AppSpacing.sm,
      ),
      child: Text(
        switch (day) {
          NotificationDay.today => l10n.today,
          NotificationDay.yesterday => l10n.yesterday,
          NotificationDay.thisWeek => l10n.lastSevenDays,
          NotificationDay.earlier => l10n.earlier,
        },
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// The row at the top: who is waiting to be answered.
///
/// Shows the two most recent faces stacked and counts the rest, so a queue of
/// eighty-six is one line rather than eighty-six.
class _PendingRequests extends StatelessWidget {
  const _PendingRequests({required this.requests, required this.onTap});

  final List<dynamic> requests;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    final faces = requests.take(2).toList();
    final first = requests.isEmpty ? '' : '${requests.first.username}';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.page,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 46 + (faces.length > 1 ? 14 : 0),
              height: 46,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (var i = faces.length - 1; i >= 0; i--)
                    Positioned(
                      left: i * 14.0,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: palette.background,
                            width: 2,
                          ),
                        ),
                        child: UserAvatar(
                          media: faces[i].avatar,
                          fallbackLabel: '${faces[i].displayName}',
                          size: faces.length > 1 ? 38 : 46,
                          isPremium: faces[i].isPremium,
                          showPremiumTick: faces.length == 1,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.pendingFriendRequests,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    requests.length == 1
                        ? first
                        : l10n.pendingFriendRequestsBody(
                            first,
                            requests.length - 1,
                          ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: palette.mutedText),
                  ),
                ],
              ),
            ),
            // A filled dot, the way an unanswered thing is marked everywhere
            // else in the app.
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: palette.primary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(Icons.chevron_right, color: palette.mutedText),
          ],
        ),
      ),
    );
  }
}
