import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_refresh.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/responsive.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../friends/data/friendship_repository.dart';
import '../../friends/domain/friend_models.dart';
import '../../moderation/data/report_repository.dart';
import '../../posts/data/post_repository.dart';
import '../../posts/presentation/post_grid.dart';
import '../../moderation/presentation/report_sheet.dart';
import 'avatar_viewer.dart';
import '../domain/public_profile.dart';
import '../../friends/presentation/friends_screen.dart' show openChatWith;
import 'profile_stats.dart';

/// Someone else's profile.
final publicProfileProvider = FutureProvider.family<PublicProfile, String>(
  (ref, userId) => ref.watch(friendshipRepositoryProvider).profile(userId),
);

/// A profile that is not yours.
///
/// Separate from [ProfileScreen] rather than a mode of it: your own profile is
/// about editing and reach, this one is about deciding whether to connect. The
/// two share an avatar and a name and nothing else worth merging.
class PublicProfileScreen extends ConsumerStatefulWidget {
  const PublicProfileScreen({super.key, required this.userId});

  final String userId;

  @override
  ConsumerState<PublicProfileScreen> createState() =>
      _PublicProfileScreenState();
}

class _PublicProfileScreenState extends ConsumerState<PublicProfileScreen> {
  @override
  void initState() {
    super.initState();
    // Asked again on every visit. A friendship can end, a block can land and
    // a request can be accepted while this screen sits in a provider cache,
    // and a profile showing yesterday's relationship offers the wrong button.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.invalidate(publicProfileProvider(widget.userId));
    });
  }

  @override
  Widget build(BuildContext context) {
    final userId = widget.userId;
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final profile = ref.watch(publicProfileProvider(userId));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(profile.valueOrNull?.displayName ?? ''),
        centerTitle: false,
        titleSpacing: 0,
        actions: [
          if (profile.valueOrNull != null)
            IconButton(
              icon: Icon(Icons.more_vert, color: palette.text),
              tooltip: l10n.more,
              onPressed: () => _menu(context, ref, profile.value!),
            ),
        ],
      ),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => AppErrorState(
          // A blocked person gets the same answer as a deleted one; saying
          // which would tell them something they are not owed.
          title: error is AppException && error.code == AppErrorCodes.blocked
              ? l10n.profileUnavailable
              : l10n.errorGeneric,
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(publicProfileProvider(userId)),
        ),
        data: (person) => AppRefresh(
          onRefresh: () async {
            ref.invalidate(publicProfileProvider(userId));
            await Future.wait([
              ref.read(publicProfileProvider(userId).future),
              ref.read(postWallProvider(userId).notifier).refresh(),
            ]);
          },
          child: PageWidth(
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
              children: [
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: GestureDetector(
                    onTap: () => showAvatarViewer(
                      context,
                      media: person.avatar,
                      heroPrefix: avatarHeroPrefix('person-${person.id}'),
                    ),
                    child: Hero(
                      tag: '${avatarHeroPrefix('person-${person.id}')}-0',
                      child: UserAvatar(
                        media: person.avatar,
                        fallbackLabel: person.displayName,
                        size: 96,
                        borderColor: palette.border,
                        borderWidth: 1,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '@${person.username}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (person.isPremium) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.workspace_premium,
                        size: 18,
                        color: palette.primary,
                      ),
                    ],
                  ],
                ),
                if (person.bio != null && person.bio!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxxl,
                    ),
                    child: Text(
                      person.bio!,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                // The same three numbers as your own profile, in the same
                // order. A person's counts should read the same wherever you
                // meet them.
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ProfileStat(value: person.postCount, label: l10n.posts),
                    const ProfileStatDivider(),
                    ProfileStat(value: person.friendCount, label: l10n.friends),
                    const ProfileStatDivider(),
                    ProfileStat(
                      value: person.giftboxCount,
                      label: l10n.giftboxes,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                  ),
                  child: _Actions(person: person),
                ),
                const SizedBox(height: AppSpacing.xl),
                _Content(person: person),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _menu(
    BuildContext context,
    WidgetRef ref,
    PublicProfile person,
  ) async {
    final l10n = AppLocalizations.of(context);

    final choice = await showAppActionSheet(
      context: context,
      title: '@${person.username}',
      cancelLabel: l10n.cancel,
      actions: [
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

    if (choice == 'report') {
      await showReportSheet(
        context,
        ref,
        target: ReportTarget.user,
        targetId: person.id,
        title: l10n.reportUserTitle,
      );
      return;
    }

    final confirmed = await showAppConfirm(
      context: context,
      icon: Icons.block,
      title: l10n.blockUserTitle(person.displayName),
      message: l10n.blockUserBody,
      confirmLabel: l10n.blockUser,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(friendshipRepositoryProvider).block(person.id);
      ref.invalidate(friendsProvider);
      ref.invalidate(publicProfileProvider(person.id));
      if (!context.mounted) return;
      // Blocking removes them from view, so staying on their profile would
      // be the one screen the block did not apply to.
      context.pop();
    } catch (_) {
      if (!context.mounted) return;
      AppFeedback.error(context, l10n.errorGeneric);
    }
  }
}

/// The one button that matters, chosen by where the two of you stand.
class _Actions extends ConsumerStatefulWidget {
  const _Actions({required this.person});

  final PublicProfile person;

  @override
  ConsumerState<_Actions> createState() => _ActionsState();
}

class _ActionsState extends ConsumerState<_Actions> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final person = widget.person;

    final (label, icon, action) = switch (person.state) {
      FriendshipState.friends => (
        l10n.message,
        Icons.chat_bubble_outline,
        _message,
      ),
      FriendshipState.pendingOutgoing => (
        l10n.requestSentLabel,
        Icons.schedule,
        null,
      ),
      FriendshipState.pendingIncoming => (
        l10n.accept,
        Icons.person_add_alt_1,
        _accept,
      ),
      FriendshipState.blocked => (l10n.blocked, Icons.block, null),
      FriendshipState.none => (
        l10n.addFriend,
        Icons.person_add_alt,
        _addFriend,
      ),
    };

    final primary = FilledButton.icon(
      onPressed: _busy || action == null ? null : action,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(40),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        textStyle: Theme.of(context).textTheme.labelLarge,
      ),
      icon: _busy
          ? const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon, size: 18),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );

    // Only friends have a second action, and then the two share the row. On
    // their own the primary action keeps the full width, so the button is
    // never a lonely half-row.
    if (person.state != FriendshipState.friends) {
      return SizedBox(width: double.infinity, child: primary);
    }

    return Row(
      children: [
        Expanded(child: primary),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _busy ? null : _removeFriend,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(40),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              textStyle: Theme.of(context).textTheme.labelLarge,
            ),
            icon: const Icon(Icons.person_remove_outlined, size: 16),
            // The short form, because this one shares its row. The full
            // sentence still appears on the confirmation, where there is room
            // and where the wording actually matters.
            label: Text(
              l10n.removeFriendShort,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _addFriend() => _run(
    () => ref.read(friendshipRepositoryProvider).sendRequest(widget.person.id),
    successMessage: AppLocalizations.of(context).friendRequestSent,
  );

  Future<void> _accept() => _run(
    () => ref.read(friendshipRepositoryProvider).accept(widget.person.id),
    successMessage: AppLocalizations.of(context).friendRequestAccepted,
  );

  Future<void> _removeFriend() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showAppConfirm(
      context: context,
      icon: Icons.person_remove_outlined,
      title: l10n.removeFriendTitle,
      message: l10n.removeFriendBody,
      note: '@${widget.person.username}',
      confirmLabel: l10n.removeFriend,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    await _run(
      () => ref.read(friendshipRepositoryProvider).removeFriend(widget.person.id),
    );
  }

  Future<void> _message() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await openChatWith(context, ref, widget.person.id);
    } catch (_) {
      if (mounted) AppFeedback.error(context, l10n.errorGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _run(
    Future<void> Function() action, {
    String? successMessage,
  }) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);

    try {
      await action();
      ref.invalidate(publicProfileProvider(widget.person.id));
      ref.invalidate(friendsProvider);
      ref.invalidate(friendRequestsProvider);
      if (!mounted) return;
      if (successMessage != null) AppFeedback.success(context, successMessage);
    } on AppException catch (e) {
      if (!mounted) return;
      AppFeedback.error(
        context,
        e.code == AppErrorCodes.blocked
            ? l10n.friendRequestBlocked
            : l10n.errorGeneric,
      );
    } catch (_) {
      if (!mounted) return;
      AppFeedback.error(context, l10n.errorGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}


/// What someone else's profile shows below the numbers.
///
/// Their Posts, and a line about their Giftboxes. The Giftboxes are
/// deliberately not browsable: a Giftbox is found by walking to it, and
/// listing someone's on their profile would turn the map into decoration and
/// hand every drop to anyone who knows the name of the person who left it. A
/// Post is the opposite — published on purpose, to be looked at.
class _Content extends StatelessWidget {
  const _Content({required this.person});

  final PublicProfile person;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    return Column(
      children: [
        Divider(height: 1, color: palette.border),
        // The wall sits inside the profile's own scroll view, so it lets that
        // view do the scrolling. Two scrollable areas on one axis is a page
        // that fights the thumb.
        PostGrid(
          userId: person.id,
          emptyTitle: l10n.noPostsYetTheirs,
          bottomPadding: AppSpacing.lg,
          shrinkWrap: true,
        ),
        Divider(height: 1, color: palette.border),
        const SizedBox(height: AppSpacing.xxl),
        Icon(Icons.card_giftcard, size: 34, color: palette.mutedText),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxxl),
          child: Text(
            l10n.giftboxesAreFoundOnTheMap,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}
