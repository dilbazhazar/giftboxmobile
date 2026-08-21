import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_refresh.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../friends/data/friendship_repository.dart';
import '../../friends/domain/friend_models.dart';
import '../../messages/data/chat_repository.dart';
import '../../messages/domain/chat_models.dart';
import '../../profile/presentation/avatar_viewer.dart';

/// The people this user has shut out, and the way back.
///
/// Blocking and unmatching are easy to do in a moment of annoyance and, until
/// now, impossible to undo — the person simply vanished. A decision you cannot
/// reverse is a decision the app made for you, so both lists live here with
/// the button that reverses them.
class PrivacyScreen extends ConsumerStatefulWidget {
  const PrivacyScreen({super.key});

  @override
  ConsumerState<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends ConsumerState<PrivacyScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  final _search = TextEditingController();

  String _query = '';

  @override
  void initState() {
    super.initState();
    // Re-read on entry: these lists change from the chat screen and the
    // profile, and a cached one would offer to unblock somebody who is not
    // blocked any more.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref
      ..invalidate(blockedUsersProvider)
      ..invalidate(refusedConversationsProvider);
    await Future.wait([
      ref.read(blockedUsersProvider.future),
      ref.read(refusedConversationsProvider.future),
    ]);
  }

  bool _matches(String displayName, String username) {
    if (_query.isEmpty) return true;
    final needle = _query.toLowerCase();
    return displayName.toLowerCase().contains(needle) ||
        username.toLowerCase().contains(needle);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.privacy),
        centerTitle: false,
        titleSpacing: 0,
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: l10n.blockedPeople),
            Tab(text: l10n.removedMatches),
          ],
        ),
      ),
      body: PageWidth(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                AppSpacing.md,
              ),
              child: TextField(
                controller: _search,
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.search,
                  prefixIcon: Icon(
                    Icons.search,
                    size: 20,
                    color: palette.mutedText,
                  ),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: Icon(
                            Icons.close,
                            size: 18,
                            color: palette.mutedText,
                          ),
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                        ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  fillColor: palette.surface2,
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  AppRefresh(onRefresh: _refresh, child: _BlockedList(
                    query: _matches,
                  )),
                  AppRefresh(onRefresh: _refresh, child: _RefusedList(
                    query: _matches,
                  )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// People this user blocked, each with the way to unblock them.
class _BlockedList extends ConsumerWidget {
  const _BlockedList({required this.query});

  final bool Function(String displayName, String username) query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return _AsyncList(
      value: ref.watch(blockedUsersProvider),
      onRetry: () => ref.invalidate(blockedUsersProvider),
      emptyIcon: Icons.block,
      emptyTitle: l10n.noBlockedPeople,
      emptyBody: l10n.noBlockedPeopleBody,
      items: (people) => people
          .where((p) => query(p.displayName, p.username))
          .map(
            (person) => _PersonRow(
              userId: person.id,
              displayName: person.displayName,
              username: person.username,
              avatar: person.avatar,
              actionIcon: Icons.lock_open,
              actionLabel: l10n.unblock,
              onAction: () => _unblock(context, ref, person),
            ),
          )
          .toList(),
    );
  }

  Future<void> _unblock(
    BuildContext context,
    WidgetRef ref,
    Friend person,
  ) async {
    final l10n = AppLocalizations.of(context);

    final confirmed = await showAppConfirm(
      context: context,
      icon: Icons.lock_open,
      title: l10n.unblockTitle,
      message: l10n.unblockBody,
      note: '@${person.username}',
      confirmLabel: l10n.unblock,
      cancelLabel: l10n.cancel,
    );
    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(friendshipRepositoryProvider).unblock(person.id);
      ref.invalidate(blockedUsersProvider);
      if (!context.mounted) return;
      AppFeedback.success(context, l10n.unblocked);
    } catch (_) {
      if (!context.mounted) return;
      AppFeedback.error(context, l10n.errorGeneric);
    }
  }
}

/// Threads this user refused, each with the way to let them back in.
class _RefusedList extends ConsumerWidget {
  const _RefusedList({required this.query});

  final bool Function(String displayName, String username) query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return _AsyncList(
      value: ref.watch(refusedConversationsProvider),
      onRetry: () => ref.invalidate(refusedConversationsProvider),
      emptyIcon: Icons.link_off,
      emptyTitle: l10n.noRemovedMatches,
      emptyBody: l10n.noRemovedMatchesBody,
      items: (threads) => threads
          .where((t) => query(t.peer.displayName, t.peer.username))
          .map(
            (thread) => _PersonRow(
              userId: thread.peer.id,
              displayName: thread.peer.displayName,
              username: thread.peer.username,
              avatar: thread.peer.avatar,
              actionIcon: Icons.link,
              actionLabel: l10n.rematch,
              onAction: () => _rematch(context, ref, thread),
            ),
          )
          .toList(),
    );
  }

  Future<void> _rematch(
    BuildContext context,
    WidgetRef ref,
    Conversation thread,
  ) async {
    final l10n = AppLocalizations.of(context);

    final confirmed = await showAppConfirm(
      context: context,
      icon: Icons.link,
      title: l10n.rematchTitle,
      message: l10n.rematchBody,
      note: '@${thread.peer.username}',
      confirmLabel: l10n.rematch,
      cancelLabel: l10n.cancel,
    );
    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(chatRepositoryProvider).rematch(thread.id);
      ref.invalidate(refusedConversationsProvider);
      // The thread rejoins the inbox, so the list that shows it has to agree.
      await ref.read(conversationsProvider.notifier).refresh();
      if (!context.mounted) return;
      AppFeedback.success(context, l10n.rematched);
    } catch (_) {
      if (!context.mounted) return;
      AppFeedback.error(context, l10n.errorGeneric);
    }
  }
}

/// One person: face and name on the left, the single action on the right.
class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.userId,
    required this.displayName,
    required this.username,
    required this.avatar,
    required this.actionIcon,
    required this.actionLabel,
    required this.onAction,
  });

  final String userId;
  final String displayName;
  final String username;
  final dynamic avatar;
  final IconData actionIcon;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          GestureDetector(
            // The photo is shown here and hidden elsewhere on purpose: this is
            // the list whose whole job is recognising who you shut out.
            onTap: () => showAvatarViewer(
              context,
              media: avatar,
              heroPrefix: avatarHeroPrefix('privacy-$userId'),
            ),
            child: Hero(
              tag: '${avatarHeroPrefix('privacy-$userId')}-0',
              child: UserAvatar(
                media: avatar,
                fallbackLabel: displayName,
                size: 44,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  '@$username',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: onAction,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              textStyle: Theme.of(context).textTheme.labelMedium,
            ),
            icon: Icon(actionIcon, size: 16),
            label: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

/// A list that is still arriving, empty, or failed — all three pullable.
class _AsyncList<T> extends StatelessWidget {
  const _AsyncList({
    required this.value,
    required this.onRetry,
    required this.items,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyBody,
  });

  final AsyncValue<List<T>> value;
  final VoidCallback onRetry;
  final List<Widget> Function(List<T>) items;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyBody;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return value.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 120),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.errorGeneric),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton(onPressed: onRetry, child: Text(l10n.retry)),
              ],
            ),
          ),
        ],
      ),
      data: (values) {
        final rows = items(values);
        if (rows.isEmpty) {
          // Scrollable even when empty, or the pull gesture does nothing.
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              const SizedBox(height: 100),
              EmptyState(
                icon: emptyIcon,
                title: emptyTitle,
                body: emptyBody,
              ),
            ],
          );
        }

        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
          children: rows,
        );
      },
    );
  }
}
