import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../premium/presentation/premium_gate.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../core/widgets/responsive.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/friendship_repository.dart';
import '../domain/friend_models.dart';
import '../../profile/presentation/avatar_viewer.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../messages/data/chat_repository.dart';
import '../../moderation/data/report_repository.dart';
import '../../moderation/presentation/report_sheet.dart';
import '../../../core/widgets/app_refresh.dart';

class FriendsScreen extends ConsumerStatefulWidget {
  const FriendsScreen({super.key, this.showRequests = false});

  /// Open on the requests tab rather than on the friends.
  ///
  /// Set when something that was *about* a request led here — a notification
  /// row, or a push. Opening the friends list in that case shows the reader
  /// the people who already said yes and leaves them to find the one who has
  /// not been answered.
  final bool showRequests;

  @override
  ConsumerState<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends ConsumerState<FriendsScreen> {
  @override
  void initState() {
    super.initState();
    // Re-read on every visit. Requests arrive and friendships change while
    // this screen is closed, and a list served from the session cache shows
    // whatever was true the first time it was opened.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.invalidate(friendsProvider);
      ref.invalidate(friendRequestsProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return DefaultTabController(
      length: 2,
      // Opened from a request — a notification, or a push — this starts where
      // the thing that opened it was about. Opened from the friend count, it
      // starts on the friends.
      initialIndex: widget.showRequests ? 1 : 0,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 20),
            onPressed: () => context.pop(),
          ),
          title: Text(l10n.friendsTitle),
          centerTitle: false,
          titleSpacing: 0,
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.myFriends),
              Tab(text: l10n.friendRequests),
            ],
          ),
        ),
        body: PageWidth(
          child: Column(
            children: [
              Expanded(
                child: TabBarView(
                  children: [
                    AppRefresh(
                      onRefresh: () async {
                        ref.invalidate(friendsProvider);
                        await ref.read(friendsProvider.future);
                      },
                      child: _AsyncPeople(
                        value: ref.watch(friendsProvider),
                        onRetry: () => ref.invalidate(friendsProvider),
                        builder: (people) => _FriendList(friends: people),
                      ),
                    ),
                    AppRefresh(
                      onRefresh: () async {
                        ref.invalidate(friendRequestsProvider);
                        await ref.read(friendRequestsProvider.future);
                      },
                      child: _AsyncPeople(
                        value: ref.watch(friendRequestsProvider),
                        onRetry: () => ref.invalidate(friendRequestsProvider),
                        builder: (people) => _RequestList(requests: people),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.lg,
                ),
                child: ElevatedButton(
                  onPressed: () => _showAddFriendSheet(context, ref),
                  child: Text(l10n.addFriendByCode),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddFriendSheet(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final controller = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.xxl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.addFriendByCode,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xl),
                TextField(
                  controller: controller,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: 'HAZAR-8K4P',
                    prefixIcon: Icon(Icons.tag, color: palette.mutedText),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                // The camera scanner is not built yet, and a scan button that
                // does nothing is worse than typing eight characters. It
                // returns with the rest of the camera work.
                _AddByCodeButton(controller: controller),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FriendList extends ConsumerWidget {
  const _FriendList({required this.friends});

  final List<Friend> friends;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    if (friends.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 120),
          EmptyState(icon: Icons.people_outline, title: l10n.myFriends),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      itemCount: friends.length,
      itemBuilder: (context, i) {
        final friend = friends[i];
        return InkWell(
          onTap: () => context.push(AppRoutes.person(friend.id)),
          child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.page,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              GestureDetector(
                // Inside a tappable row on purpose: the inner target wins, so
                // the photo enlarges and the row still opens the profile.
                onTap: () => showAvatarViewer(
                  context,
                  media: friend.avatar,
                  heroPrefix: avatarHeroPrefix('friend-${friend.id}'),
                ),
                child: Hero(
                  tag: '${avatarHeroPrefix('friend-${friend.id}')}-0',
                  child: UserAvatar(
                    media: friend.avatar,
                    fallbackLabel: friend.displayName,
                    size: 44,
                    isOnline: friend.isOnline,
                    showOnlineDot: friend.isOnline,
                    isPremium: friend.isPremium,
                    // Presence lives in this corner on this list, so the tick
                    // stays off for everyone on it — otherwise it would come
                    // and go as people connect, which reads as a glitch.
                    showPremiumTick: false,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      friend.displayName,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${friend.username}',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                onPressed: () => openChatWith(context, ref, friend.id),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(74, 34),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  textStyle: Theme.of(context).textTheme.labelMedium,
                ),
                child: Text(l10n.message),
              ),
              IconButton(
                icon: Icon(Icons.more_vert, size: 18, color: palette.mutedText),
                tooltip: l10n.more,
                onPressed: () => _friendMenu(context, ref, friend),
              ),
            ],
          ),
          ),
        );
      },
    );
  }
}

class _RequestList extends ConsumerWidget {
  const _RequestList({required this.requests});

  final List<Friend> requests;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    if (requests.isEmpty) {
      // Scrollable even when empty, or there is nothing to pull down on.
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 120),
          EmptyState(
            icon: Icons.person_add_alt,
            title: l10n.friendRequests,
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      itemCount: requests.length,
      itemBuilder: (context, i) {
        final request = requests[i];
        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.page,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => showAvatarViewer(
                  context,
                  media: request.avatar,
                  heroPrefix: avatarHeroPrefix('request-${request.id}'),
                ),
                child: Hero(
                  tag: '${avatarHeroPrefix('request-${request.id}')}-0',
                  child: UserAvatar(
                    media: request.avatar,
                    fallbackLabel: request.displayName,
                    size: 44,
                    isPremium: request.isPremium,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.displayName,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${request.username}',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                    ),
                  ],
                ),
              ),
              _RequestActions(request: request),
            ],
          ),
        );
      },
    );
  }
}


/// A list of people that is still arriving, or failed to.
///
/// Three states rather than two: an empty list and a list that has not loaded
/// look identical on screen, and telling someone they have no friends while
/// the request is still in flight is the kind of small lie that erodes trust
/// in everything else the screen says.
class _AsyncPeople extends StatelessWidget {
  const _AsyncPeople({
    required this.value,
    required this.builder,
    required this.onRetry,
  });

  final AsyncValue<List<Friend>> value;
  final Widget Function(List<Friend>) builder;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return value.when(
      data: builder,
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
    );
  }
}


/// Finds someone by their friend code and asks to be friends.
///
/// Two calls, deliberately: the lookup is what tells the user they typed the
/// right code, and sending a request to an id they never saw confirmed would
/// make a typo indistinguishable from a person who is not there.
class _AddByCodeButton extends ConsumerStatefulWidget {
  const _AddByCodeButton({required this.controller});

  final TextEditingController controller;

  @override
  ConsumerState<_AddByCodeButton> createState() => _AddByCodeButtonState();
}

class _AddByCodeButtonState extends ConsumerState<_AddByCodeButton> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ElevatedButton(
      onPressed: _busy ? null : _submit,
      child: _busy
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(l10n.addFriend),
    );
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final code = widget.controller.text.trim();
    if (code.isEmpty) return;

    setState(() => _busy = true);
    final repository = ref.read(friendshipRepositoryProvider);

    try {
      final person = await repository.byFriendCode(code);
      await repository.sendRequest(person.id);
      if (!mounted) return;

      Navigator.pop(context);
      AppFeedback.success(context, l10n.friendRequestSent);
      // The new outgoing request belongs in the list the user is looking at.
      ref.invalidate(friendRequestsProvider);
      ref.invalidate(friendsProvider);
    } on AppException catch (e) {
      if (!mounted) return;
      // A limit is not a failure — it is a rule with a way around it, and a
      // red line of toast is the wrong shape for that.
      if (LimitNotice.show(context, e.code)) return;
      AppFeedback.error(context, _messageFor(l10n, e.code));
    } catch (_) {
      if (!mounted) return;
      AppFeedback.error(context, l10n.errorGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Every one of these is something the user can act on, so none of them is
  /// allowed to surface as "something went wrong".
  String _messageFor(AppLocalizations l10n, String code) => switch (code) {
    AppErrorCodes.userNotFound => l10n.friendCodeNotFound,
    AppErrorCodes.alreadyFriends => l10n.alreadyFriends,
    AppErrorCodes.friendRequestExists => l10n.friendRequestPending,
    AppErrorCodes.friendRequestDeclined => l10n.friendRequestDeclined,
    AppErrorCodes.blocked => l10n.friendRequestBlocked,
    _ => l10n.errorGeneric,
  };
}


/// Accept and refuse, with the row taken off screen the moment you tap.
///
/// Optimistic because the answer is never in doubt from the user's side: they
/// decided, and watching a spinner decide again would be the app asking twice.
/// If the server disagrees the list is reloaded and the row comes back.
class _RequestActions extends ConsumerStatefulWidget {
  const _RequestActions({required this.request});

  final Friend request;

  @override
  ConsumerState<_RequestActions> createState() => _RequestActionsState();
}

class _RequestActionsState extends ConsumerState<_RequestActions> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    if (_busy) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: SizedBox.square(
          dimension: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(Icons.check_circle, color: palette.success),
          tooltip: l10n.accept,
          onPressed: () => _respond(accept: true),
        ),
        IconButton(
          icon: Icon(Icons.cancel_outlined, color: palette.mutedText),
          tooltip: l10n.reject,
          onPressed: () => _respond(accept: false),
        ),
      ],
    );
  }

  Future<void> _respond({required bool accept}) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    AppHaptics.selection();

    try {
      final repository = ref.read(friendshipRepositoryProvider);
      if (accept) {
        await repository.accept(widget.request.id);
      } else {
        await repository.decline(widget.request.id);
      }
      if (!mounted) return;

      ref.invalidate(friendRequestsProvider);
      if (accept) ref.invalidate(friendsProvider);

      AppFeedback.success(
        context,
        accept ? l10n.friendRequestAccepted : l10n.friendRequestDeclinedDone,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppFeedback.error(context, l10n.errorGeneric);
    }
  }
}

/// Opens the thread with someone, creating an empty one if there is none.
///
/// The empty thread never shows up in either inbox, so tapping "message" and
/// changing your mind leaves nothing behind.
Future<void> openChatWith(
  BuildContext context,
  WidgetRef ref,
  String userId,
) async {
  final l10n = AppLocalizations.of(context);
  try {
    final conversation = await ref
        .read(chatRepositoryProvider)
        .conversationWith(userId);
    if (!context.mounted) return;

    // Handed to the chat screen before it opens. An empty thread is not in
    // the inbox, so without this the screen has no idea whose it is and shows
    // a question mark where the person should be.
    ref.read(openedConversationProvider.notifier).state = conversation;

    context.push(AppRoutes.chat(conversation.id));
  } catch (_) {
    if (!context.mounted) return;
    AppFeedback.error(context, l10n.errorGeneric);
  }
}

/// Unfriend, block, report.
Future<void> _friendMenu(
  BuildContext context,
  WidgetRef ref,
  Friend friend,
) async {
  final l10n = AppLocalizations.of(context);

  final choice = await showAppActionSheet(
    context: context,
    title: '@${friend.username}',
    cancelLabel: l10n.cancel,
    actions: [
      AppSheetAction(
        label: l10n.removeFriend,
        icon: Icons.person_remove_outlined,
        value: 'remove',
      ),
      AppSheetAction(
        label: l10n.reportUser,
        icon: Icons.flag_outlined,
        value: 'report',
      ),
      AppSheetAction(
        label: l10n.blockUser,
        icon: Icons.block,
        value: 'block',
        destructive: true,
      ),
    ],
  );
  if (choice == null || !context.mounted) return;

  final repository = ref.read(friendshipRepositoryProvider);

  switch (choice) {
    case 'report':
      await showReportSheet(
        context,
        ref,
        target: ReportTarget.user,
        targetId: friend.id,
        title: l10n.reportUserTitle,
      );

    case 'remove':
      final confirmed = await showAppConfirm(
        context: context,
        icon: Icons.person_remove_outlined,
        title: l10n.removeFriendTitle,
        message: l10n.removeFriendBody,
        note: '@${friend.username}',
        confirmLabel: l10n.removeFriend,
        cancelLabel: l10n.cancel,
        destructive: true,
      );
      if (!confirmed || !context.mounted) return;
      await _run(context, ref, () => repository.removeFriend(friend.id));

    case 'block':
      final confirmed = await showAppConfirm(
        context: context,
        icon: Icons.block,
        title: l10n.blockUserTitle(friend.displayName),
        message: l10n.blockUserBody,
        confirmLabel: l10n.blockUser,
        cancelLabel: l10n.cancel,
        destructive: true,
      );
      if (!confirmed || !context.mounted) return;
      await _run(context, ref, () => repository.block(friend.id));
  }
}

Future<void> _run(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function() action,
) async {
  final l10n = AppLocalizations.of(context);
  try {
    await action();
    ref.invalidate(friendsProvider);
    ref.invalidate(friendRequestsProvider);
  } catch (_) {
    if (!context.mounted) return;
    AppFeedback.error(context, l10n.errorGeneric);
  }
}
