import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/responsive.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../moderation/data/report_repository.dart';
import '../../moderation/presentation/report_sheet.dart';
import '../data/chat_repository.dart';
import '../domain/chat_models.dart';
import 'message_status_ticks.dart';
import '../../../core/widgets/app_refresh.dart';
import '../../../core/widgets/unread_badge.dart';

/// Inbox split in two: conversations you are already in, and people asking to
/// start one. Nothing from a stranger reaches the first tab uninvited.
class MessagesScreen extends ConsumerStatefulWidget {
  const MessagesScreen({super.key});

  @override
  ConsumerState<MessagesScreen> createState() => _MessagesScreenState();
}

/// Asks the inbox to open on its requests tab.
///
/// A one-shot rather than a route: requests are a tab inside the inbox, not a
/// screen of their own, and giving them a URL would put a second address on
/// the same place. Whoever sets it hands over the intent; the screen honours
/// it once and clears it, so coming back later lands on the inbox again.
final openMessageRequestsProvider = StateProvider<bool>((ref) => false);

class _MessagesScreenState extends ConsumerState<MessagesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(
    length: 2,
    vsync: this,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!ref.read(openMessageRequestsProvider)) return;
      _tabController.index = 1;
      ref.read(openMessageRequestsProvider.notifier).state = false;
    });
  }

  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<Conversation> _filter(List<Conversation> items) {
    if (_query.isEmpty) return items;
    return items
        .where(
          (c) =>
              c.peer.displayName.toLowerCase().contains(_query) ||
              c.peer.username.toLowerCase().contains(_query),
        )
        .toList();
  }

  /// Both tabs come from the same load, so both pull the same handle.
  Future<void> _refresh() => ref.read(conversationsProvider.notifier).refresh();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final direct = ref.watch(directConversationsProvider);
    final requests = ref.watch(messageRequestsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.messages),
        centerTitle: false,
        titleTextStyle: Theme.of(context).textTheme.headlineSmall,
        actions: [
          IconButton(
            icon: Icon(Icons.edit_square, color: palette.text, size: 20),
            tooltip: l10n.addFriendByCode,
            onPressed: () => context.push(AppRoutes.friends),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: l10n.tabDirect),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.tabRequests),
                  if (requests.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    UnreadBadge(count: requests.length, size: 18),
                  ],
                ],
              ),
            ),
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
                controller: _searchController,
                onChanged: (value) =>
                    setState(() => _query = value.toLowerCase()),
                decoration: InputDecoration(
                  hintText: l10n.search,
                  prefixIcon: Icon(
                    Icons.search,
                    size: 20,
                    color: palette.mutedText,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  fillColor: palette.surface2,
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  AppRefresh(
                    onRefresh: _refresh,
                    child: _DirectList(conversations: _filter(direct)),
                  ),
                  AppRefresh(
                    onRefresh: _refresh,
                    child: _RequestList(requests: _filter(requests)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DirectList extends StatelessWidget {
  const _DirectList({required this.conversations});

  final List<Conversation> conversations;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (conversations.isEmpty) {
      // A ListView rather than a bare EmptyState: an empty inbox still has to
      // be pullable, otherwise the one moment you most want to refresh is the
      // one where the gesture does nothing.
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 100),
          EmptyState(
            icon: Icons.chat_bubble_outline,
            title: l10n.emptyDirectTitle,
            body: l10n.emptyDirectBody,
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 110),
      itemCount: conversations.length,
      itemBuilder: (context, i) =>
          _ConversationTile(conversation: conversations[i]),
    );
  }
}

/// Requests get their own row shape: the whole first message is readable, and
/// the decision is right there rather than behind a tap into a thread.
class _RequestList extends ConsumerWidget {
  const _RequestList({required this.requests});

  final List<Conversation> requests;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    if (requests.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 100),
          EmptyState(
            icon: Icons.mark_email_unread_outlined,
            title: l10n.emptyRequestsTitle,
            body: l10n.emptyRequestsBody,
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.page,
        110,
      ),
      itemCount: requests.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, i) => _RequestCard(request: requests[i]),
    );
  }
}

class _RequestCard extends ConsumerWidget {
  const _RequestCard({required this.request});

  final Conversation request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context);

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(
                media: request.peer.avatar,
                fallbackLabel: request.peer.displayName,
                size: 44,
                isPremium: request.peer.isPremium,
                showPremiumTick: false,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.peer.displayName,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '@${request.peer.username}  ·  '
                      '${Formatters.conversationTime(request.lastMessageAt, locale)}',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.more_horiz,
                  size: 20,
                  color: palette.mutedText,
                ),
                tooltip: l10n.report,
                onPressed: () => _showMore(context, ref),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            request.lastMessagePreview,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _decline(context, ref),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                    foregroundColor: palette.mutedText,
                  ),
                  child: Text(l10n.deleteRequest),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _accept(context, ref),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: Text(l10n.acceptRequest),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _accept(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    await ref.read(conversationsProvider.notifier).accept(request.id);
    if (!context.mounted) return;
    AppFeedback.success(context, l10n.requestAccepted);
    context.push(AppRoutes.chat(request.id));
  }

  Future<void> _decline(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    await ref.read(conversationsProvider.notifier).decline(request.id);
    if (!context.mounted) return;
    AppFeedback.info(context, l10n.requestDeleted);
  }

  Future<void> _showMore(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final choice = await showAppActionSheet(
      context: context,
      title: '@${request.peer.username}',
      cancelLabel: l10n.cancel,
      actions: [
        AppSheetAction(
          label: l10n.blockUser,
          icon: Icons.block,
          value: 'block',
          destructive: true,
        ),
        AppSheetAction(
          label: l10n.reportUser,
          icon: Icons.flag_outlined,
          value: 'report',
          destructive: true,
        ),
      ],
    );
    if (choice == null || !context.mounted) return;

    if (choice == 'block') {
      final confirmed = await showAppConfirm(
        context: context,
        icon: Icons.block,
        title: l10n.blockUserTitle(request.peer.displayName),
        message: l10n.blockUserBody,
        confirmLabel: l10n.blockUser,
        cancelLabel: l10n.cancel,
        destructive: true,
      );
      if (!confirmed || !context.mounted) return;
      await ref.read(conversationsProvider.notifier).block(request.id);
      if (!context.mounted) return;
      AppFeedback.success(context, l10n.userBlockedFeedback);
      return;
    }

    // This used to say "report sent" and file nothing — a success message for
    // a request that was never made. The sheet posts to /reports and reports
    // its own outcome, so there is no second success message here.
    await showReportSheet(
      context,
      ref,
      target: ReportTarget.user,
      targetId: request.peer.id,
      title: l10n.reportUserTitle,
    );
  }
}

class _ConversationTile extends ConsumerWidget {
  const _ConversationTile({required this.conversation});

  final Conversation conversation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context);
    final unread = conversation.unreadCount > 0;

    final previewIcon = switch (conversation.lastMessageKind) {
      MessageKind.image => Icons.photo_outlined,
      MessageKind.voice => Icons.mic_none,
      _ => null,
    };

    return _SwipeActions(
      onDelete: () => _delete(context, ref),
      onUnmatch: () => _unmatch(context, ref),
      child: InkWell(
        onTap: () => context.push(AppRoutes.chat(conversation.id)),
        onLongPress: () => _menu(context, ref),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.page,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              UserAvatar(
                media: conversation.peer.avatar,
                fallbackLabel: conversation.peer.displayName,
                size: 48,
                isOnline: conversation.peer.isOnline,
                showOnlineDot: conversation.peer.isOnline,
                isPremium: conversation.peer.isPremium,
                showPremiumTick: false,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      conversation.peer.displayName,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (conversation.lastMessageIsMine) ...[
                          MessageStatusTicks(
                            status: conversation.lastMessageStatus,
                          ),
                          const SizedBox(width: 4),
                        ],
                        if (previewIcon != null) ...[
                          Icon(previewIcon, size: 14, color: palette.mutedText),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            conversation.lastMessageKind == MessageKind.voice
                                ? l10n.voiceMessage
                                : conversation.lastMessageKind ==
                                      MessageKind.image
                                ? l10n.photo
                                : conversation.lastMessagePreview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: unread
                                      ? palette.text
                                      : palette.mutedText,
                                  fontWeight: unread
                                      ? FontWeight.w500
                                      : FontWeight.w400,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Formatters.conversationTime(
                      conversation.lastMessageAt,
                      locale,
                    ),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: unread ? palette.primary : palette.mutedText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (unread)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      constraints: const BoxConstraints(minWidth: 20),
                      child: UnreadBadge(count: conversation.unreadCount),
                    )
                  else
                    const SizedBox(height: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Empties the thread for this user only.
  ///
  /// One-sided on purpose: deleting a conversation out of somebody else's
  /// phone is not a power a chat should hand out. The thread comes back the
  /// moment either of them writes again.
  /// The long-press menu: two actions that used to be one.
  ///
  /// Deleting a thread and withdrawing someone's permission to write are
  /// different decisions, and folding them together meant tidying your inbox
  /// silently cut somebody off.
  Future<void> _menu(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    AppHaptics.longPress();

    final choice = await showAppActionSheet(
      context: context,
      title: conversation.peer.displayName,
      cancelLabel: l10n.cancel,
      actions: [
        AppSheetAction(
          label: l10n.deleteConversation,
          icon: Icons.delete_outline,
          value: 'clear',
        ),
        AppSheetAction(
          label: l10n.unmatch,
          icon: Icons.link_off,
          value: 'unmatch',
          destructive: true,
        ),
      ],
    );
    if (!context.mounted) return;

    switch (choice) {
      case 'clear':
        await _delete(context, ref);
      case 'unmatch':
        // The sheet has closed by now, so the confirmation opens over the
        // list rather than fighting a route that is still going away.
        await _unmatch(context, ref);
    }
  }

  /// Removes this user's copy. The other person is untouched.
  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);

    final confirmed = await showAppConfirm(
      context: context,
      icon: Icons.delete_outline,
      title: l10n.deleteConversationTitle,
      message: l10n.deleteConversationBody,
      confirmLabel: l10n.delete,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    await _run(
      context,
      () => ref.read(conversationsProvider.notifier).clear(conversation.id),
    );
  }

  /// Removes the copy *and* takes back the permission that opened the thread.
  Future<void> _unmatch(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);

    final confirmed = await showAppConfirm(
      context: context,
      icon: Icons.link_off,
      title: l10n.unmatchTitle,
      message: l10n.unmatchBody,
      note: '@${conversation.peer.username}',
      confirmLabel: l10n.unmatch,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    await _run(
      context,
      () => ref.read(conversationsProvider.notifier).unmatch(conversation.id),
    );
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      await action();
    } catch (_) {
      if (!context.mounted) return;
      AppFeedback.error(context, l10n.errorGeneric);
    }
  }
}

/// Drag a conversation aside to reveal what can be done to it.
///
/// The gesture every inbox has taught: the row slides and a panel appears
/// behind it. Two actions rather than one, because deleting your copy and
/// cutting somebody off are not the same decision and should not share a
/// button.
class _SwipeActions extends StatefulWidget {
  const _SwipeActions({
    required this.onDelete,
    required this.onUnmatch,
    required this.child,
  });

  final VoidCallback onDelete;
  final VoidCallback onUnmatch;
  final Widget child;

  @override
  State<_SwipeActions> createState() => _SwipeActionsState();
}

class _SwipeActionsState extends State<_SwipeActions> {
  /// Enough room for two comfortable targets.
  static const _panelWidth = 128.0;

  double _offset = 0;

  void _settle() {
    // Snaps open or shut rather than resting half way, so the row is never
    // left in a state that looks like a rendering fault.
    setState(() => _offset = _offset > _panelWidth / 2 ? _panelWidth : 0);
  }

  void _close() => setState(() => _offset = 0);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    return GestureDetector(
      onHorizontalDragUpdate: (details) => setState(() {
        _offset = (_offset - details.delta.dx).clamp(0.0, _panelWidth);
      }),
      onHorizontalDragEnd: (_) => _settle(),
      child: Stack(
        children: [
          // Behind the row, revealed as it slides. Sized to the row so the
          // buttons are always centred against it whatever its height.
          Positioned.fill(
            child: Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: _panelWidth,
                child: Row(
                  children: [
                    _SwipeAction(
                      icon: Icons.delete_outline,
                      label: l10n.delete,
                      color: palette.mutedText,
                      onTap: () {
                        _close();
                        widget.onDelete();
                      },
                    ),
                    _SwipeAction(
                      icon: Icons.link_off,
                      label: l10n.unmatch,
                      color: palette.error,
                      onTap: () {
                        _close();
                        widget.onUnmatch();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(-_offset, 0, 0),
            // Opaque, or the panel shows through the row on top of it.
            color: palette.background,
            child: widget.child,
          ),
        ],
      ),
    );
  }
}

class _SwipeAction extends StatelessWidget {
  const _SwipeAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          child: Center(child: Icon(icon, size: 22, color: color)),
        ),
      ),
    );
  }
}
