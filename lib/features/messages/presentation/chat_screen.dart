import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../premium/presentation/premium_gate.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../core/widgets/responsive.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../moderation/data/report_repository.dart';
import '../../moderation/presentation/report_sheet.dart';
import '../data/chat_repository.dart';
import '../domain/chat_models.dart';
import 'message_status_ticks.dart';
import '../../profile/presentation/avatar_viewer.dart';
import '../data/chat_realtime.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/errors/app_exception.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _composer = TextEditingController();
  final _scrollController = ScrollController();
  ChatMessage? _replyTo;

  final _composerFocus = FocusNode();

  bool _typing = false;
  Timer? _typingReset;

  /// The keyboard height last seen, so its opening can be noticed.
  double _keyboardInset = 0;

  /// How many messages were on screen last build, so an arrival is visible.
  int _messageCount = 0;

  /// Whether the first page has been put on screen yet.
  ///
  /// A chat opens at its newest message, so the very first layout jumps to the
  /// bottom rather than animating there — an animation would be watching the
  /// app scroll through a conversation the reader has already had.
  bool _placedAtEnd = false;

  /// Quotes a message and puts the cursor in the box.
  ///
  /// Replying without the keyboard means a second tap before you can type,
  /// which is the whole gesture undone.
  void _startReply(ChatMessage message) {
    setState(() => _replyTo = message);

    // After the frame that inserts the quote: asking for focus while the
    // column is still being rebuilt hands it to a text field that is about to
    // be replaced, and the keyboard never appears.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _composerFocus.requestFocus();
    });
  }

  @override
  void initState() {
    super.initState();
    _composer.addListener(_onComposerChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Opening a thread reads what is already in it. Everything arriving
      // afterwards is judged by the realtime layer, which asks the router what
      // is on screen rather than trusting a flag this screen set.
      ref.read(conversationsProvider.notifier).markRead(widget.conversationId);

      // And re-asks whether writing is still allowed. A friendship can end or
      // a block can land while this thread sits in a list, and a composer
      // that is still there only finds out when the send fails.
      ref
          .read(conversationsProvider.notifier)
          .refreshOne(widget.conversationId);
    });
  }

  @override
  void dispose() {
    _typingReset?.cancel();
    _composer
      ..removeListener(_onComposerChanged)
      ..dispose();
    _composerFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Announces typing, and stops announcing it after a pause.
  ///
  /// One event when the user starts and one when they stop, rather than one
  /// per keystroke: that would be a packet per character for an indicator
  /// nobody watches that closely.
  void _onComposerChanged() {
    final peerId = ref
        .read(conversationProvider(widget.conversationId))
        ?.peer
        .id;
    if (peerId == null) return;

    if (!_typing && _composer.text.isNotEmpty) {
      _typing = true;
      ref
          .read(chatRealtimeProvider)
          .typing(widget.conversationId, peerId, isTyping: true);
    }

    _typingReset?.cancel();
    _typingReset = Timer(const Duration(seconds: 3), () {
      if (!_typing) return;
      _typing = false;
      ref
          .read(chatRealtimeProvider)
          .typing(widget.conversationId, peerId, isTyping: false);
    });
  }

  Future<void> _send() async {
    final text = _composer.text;
    if (text.trim().isEmpty) return;
    AppHaptics.impact();
    _composer.clear();
    final replyTo = _replyTo;
    setState(() => _replyTo = null);

    try {
      await ref
          .read(messagesControllerProvider(widget.conversationId).notifier)
          .send(text, replyTo: replyTo);
      // The thread has moved to the top; the inbox should say so without the
      // user having to leave and come back.
      await ref.read(conversationsProvider.notifier).refresh();
      _scrollToBottom();
    } on AppException catch (e) {
      if (!mounted) return;
      if (LimitNotice.show(context, e.code)) return;
      if (e.code == AppErrorCodes.messageNotAllowed ||
          e.code == AppErrorCodes.blocked) {
        // The permission changed while this screen was open. Re-reading the
        // thread swaps the composer for the notice that says why — a generic
        // error here would leave a text box that can never send.
        await ref
            .read(conversationsProvider.notifier)
            .refreshOne(widget.conversationId);
      } else {
        AppFeedback.error(context, AppLocalizations.of(context).errorGeneric);
      }
    } catch (_) {
      if (!mounted) return;
      // The message stays on screen marked failed, so nothing is lost.
      AppFeedback.error(context, AppLocalizations.of(context).errorGeneric);
    }
    _scrollToBottom();
  }

  Future<void> _react(ChatMessage message, String? emoji) async {
    try {
      await ref
          .read(messagesControllerProvider(widget.conversationId).notifier)
          .react(message.id, emoji);
    } catch (_) {
      if (!mounted) return;
      AppFeedback.error(context, AppLocalizations.of(context).errorGeneric);
    }
  }

  /// Whether the reader is at the end of the thread rather than back in it.
  ///
  /// A little slack, because "at the bottom" after a keyboard opens or a
  /// bubble grows is never exactly zero.
  bool get _isNearBottom {
    if (!_scrollController.hasClients) return true;
    final position = _scrollController.position;
    return position.maxScrollExtent - position.pixels < 160;
  }

  /// Puts the newest message on screen without animating there.
  void _jumpToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  /// Report or block the person on the other side.
  ///
  /// Blocking closes the thread, so the screen leaves with it: staying on a
  /// conversation that can no longer receive anything is the app pretending
  /// the block did not happen.
  Future<void> _moderate(Conversation conversation) async {
    final l10n = AppLocalizations.of(context);
    final peer = conversation.peer;

    final choice = await showAppActionSheet(
      context: context,
      title: '@${peer.username}',
      cancelLabel: l10n.cancel,
      actions: [
        AppSheetAction(
          label: l10n.reportUser,
          icon: Icons.flag_outlined,
          value: 'report',
          destructive: true,
        ),
        AppSheetAction(
          label: l10n.blockUser,
          icon: Icons.block,
          value: 'block',
          destructive: true,
        ),
      ],
    );
    if (choice == null || !mounted) return;

    if (choice == 'report') {
      await showReportSheet(
        context,
        ref,
        target: ReportTarget.user,
        targetId: peer.id,
        title: l10n.reportUserTitle,
      );
      return;
    }

    final confirmed = await showAppConfirm(
      context: context,
      icon: Icons.block,
      title: l10n.blockUserTitle(peer.displayName),
      message: l10n.blockUserBody,
      confirmLabel: l10n.blockUser,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    await ref
        .read(conversationsProvider.notifier)
        .block(conversation.id, peer.id);
    if (!mounted) return;
    AppFeedback.success(context, l10n.userBlockedFeedback);
    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final conversation = ref.watch(conversationProvider(widget.conversationId));

    final messages = ref.watch(
      messagesControllerProvider(widget.conversationId),
    );

    // The history arrives after the first frame, so the jump to the newest
    // message waits for it rather than firing at a list that is still empty.
    if (!_placedAtEnd && messages.isNotEmpty) {
      _placedAtEnd = true;
      _messageCount = messages.length;
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToBottom());
    } else if (messages.length > _messageCount) {
      // Something arrived — sent or received. A chat follows the newest
      // message; the only reason not to is that the reader has deliberately
      // scrolled back, and then moving under them would be worse.
      _messageCount = messages.length;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_isNearBottom) _scrollToBottom();
      });
    } else {
      _messageCount = messages.length;
    }

    // The keyboard coming up takes half the screen with it. The message that
    // was being replied to has to still be the one in view.
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    if (inset > _keyboardInset) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToBottom());
    }
    _keyboardInset = inset;
    final peerTyping = ref.watch(peerTypingProvider(widget.conversationId));

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Row(
          children: [
            GestureDetector(
              onTap: () => showAvatarViewer(
                context,
                media: conversation?.peer.avatar,
                heroPrefix: avatarHeroPrefix('chat-${conversation?.id}'),
              ),
              child: Hero(
                tag: '${avatarHeroPrefix('chat-${conversation?.id}')}-0',
                child: UserAvatar(
                  media: conversation?.peer.avatar,
                  fallbackLabel: conversation?.peer.displayName,
                  size: 36,
                  isPremium: conversation?.peer.isPremium ?? false,
                  showPremiumTick: false,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  final peerId = conversation?.peer.id;
                  if (peerId != null) context.push(AppRoutes.person(peerId));
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      conversation?.peer.displayName ?? '',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    // Only stated when it is known. Presence arrives over the
                    // socket, so before it connects "offline" would be a guess
                    // dressed up as a fact — better to say nothing.
                    if (peerTyping || (conversation?.peer.isOnline ?? false))
                      Text(
                        peerTyping ? l10n.typing : l10n.online,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: peerTyping
                              ? palette.mutedText
                              : palette.success,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        // No call buttons. There were two, greyed out, standing for features
        // that do not exist — and a control that never does anything teaches
        // the user that controls here might not work. When calling arrives it
        // can bring its own icon.
        //
        // Report and block, on the other hand, belong here. They were
        // reachable only by tapping through to the profile, and the moment
        // somebody needs them is the moment they are reading the message —
        // asking them to navigate away first is asking them to put up with
        // it a little longer. Both stores look for these on the messaging
        // surface itself.
        actions: [
          if (conversation != null)
            IconButton(
              icon: const Icon(Icons.more_horiz),
              tooltip: l10n.report,
              onPressed: () => _moderate(conversation),
            ),
        ],
      ),
      body: PageWidth(
        maxWidth: PageWidth.wideMaxWidth,
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                itemCount: messages.length,
                itemBuilder: (context, i) {
                  final message = messages[i];
                  // A separator above the first message of each day, and above
                  // the very first message of all — which is where a chat
                  // tells you when it started.
                  final previous = i == 0 ? null : messages[i - 1];
                  final startsDay =
                      previous == null ||
                      !Formatters.sameDay(
                        previous.createdAt,
                        message.createdAt,
                      );

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (startsDay) _DaySeparator(day: message.createdAt),
                      _MessageBubble(
                        message: message,
                        onReply: () => _startReply(message),
                        onReact: (emoji) => _react(message, emoji),
                      ),
                    ],
                  );
                },
              ),
            ),
            // Always present, empty when there is nothing quoted. Adding and
            // removing a child would renumber the column, and Flutter would
            // rebuild the composer below it — taking the keyboard with it the
            // instant a reply asked for it.
            _replyTo == null
                ? const SizedBox.shrink()
                : _ReplyPreview(
                    message: _replyTo!,
                    onCancel: () => setState(() => _replyTo = null),
                  ),
            if (conversation?.canSend ?? true)
              _Composer(
                controller: _composer,
                focusNode: _composerFocus,
                onSend: _send,
              )
            else
              _CannotSendNotice(reason: conversation!.sendBlockedReason),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.onReply,
    required this.onReact,
  });

  final ChatMessage message;
  final VoidCallback onReply;
  final ValueChanged<String?> onReact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final mine = message.isMine;
    final bubbleColor = mine ? palette.bubbleOutgoing : palette.bubbleIncoming;
    final textColor = mine ? palette.onPrimary : palette.text;

    return _SwipeToReply(
      onReply: onReply,
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: GestureDetector(
          // Long press opens reactions; replying is the swipe. Both gestures
          // used to be the same one, so replying was the only thing a long
          // press could ever mean.
          onLongPress: () => _showReactions(context),
          // The reaction hangs off the bubble instead of sitting inside it.
          // Inside, it was a row of its own and stretched a two-letter message
          // to the full width of the screen.
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.76,
                ),
                margin: EdgeInsets.only(
                  bottom: message.hasReactions ? 18 : AppSpacing.sm,
                ),
                padding: const EdgeInsets.fromLTRB(14, 9, 10, 8),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: BorderRadius.circular(AppRadius.lg).copyWith(
                    bottomRight: mine ? const Radius.circular(4) : null,
                    bottomLeft: mine ? null : const Radius.circular(4),
                  ),
                  border: mine ? null : Border.all(color: palette.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (message.replyTo != null)
                      _QuotedMessage(message: message.replyTo!, mine: mine),
                    Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: AppSpacing.sm,
                      children: [
                        Text(
                          message.text ?? '',
                          style: Theme.of(
                            context,
                          ).textTheme.bodyMedium?.copyWith(color: textColor),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              Formatters.clock(message.createdAt),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: mine
                                        ? palette.onPrimary.withValues(
                                            alpha: 0.7,
                                          )
                                        : palette.mutedText,
                                    fontSize: 10,
                                  ),
                            ),
                            if (mine) ...[
                              const SizedBox(width: 3),
                              MessageStatusTicks(
                                status: message.status,
                                size: 13,
                                onBubble: true,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (message.hasReactions)
                // Overlapping the bubble's bottom edge, on the side away from
                // the clock and the ticks. Positioned, so it takes no part in
                // deciding how wide the bubble is.
                Positioned(
                  left: mine ? 10 : null,
                  right: mine ? null : 10,
                  bottom: 2,
                  child: _ReactionChips(message: message, onReact: onReact),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The quick reactions, and a way to reach the rest of them.
  Future<void> _showReactions(BuildContext context) async {
    AppHaptics.longPress();
    final l10n = AppLocalizations.of(context);

    final choice = await showAppSheet<String>(
      context: context,
      child: _ReactionPicker(
        current: message.myReaction,
        replyLabel: l10n.reply,
      ),
    );
    if (choice == null) return;

    // Handled after the sheet has finished closing. A route restores focus to
    // whatever had it as it goes, so replying from inside the sheet would ask
    // for the keyboard and then have it taken straight back.
    if (choice == _ReactionPicker.replyValue) {
      onReply();
      return;
    }

    // The sheet hands back the empty string when the same emoji was tapped
    // again, which is how you take a reaction back.
    onReact(choice.isEmpty ? null : choice);
  }
}

/// The row of emoji people actually use, plus the keyboard for everything else.
class _ReactionPicker extends StatelessWidget {
  const _ReactionPicker({required this.current, required this.replyLabel});

  /// Returned instead of an emoji when the reply row is chosen.
  static const replyValue = '__reply__';

  final String? current;
  final String replyLabel;

  /// The six that cover almost every reaction anyone leaves. More than this
  /// and the row stops being a glance and becomes a decision.
  static const _quick = [
    '\u2764\ufe0f',
    '\ud83d\ude02',
    '\ud83d\ude2e',
    '\ud83d\ude22',
    '\ud83d\ude4f',
    '\ud83d\udc4d',
  ];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final emoji in _quick)
                InkWell(
                  onTap: () => Navigator.pop(
                    context,
                    // Tapping the one you already left removes it.
                    current == emoji ? '' : emoji,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: current == emoji
                          ? palette.primary.withValues(alpha: 0.14)
                          : Colors.transparent,
                    ),
                    child: Text(emoji, style: const TextStyle(fontSize: 26)),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Divider(height: 1, color: palette.border),
        InkWell(
          onTap: () => Navigator.pop(context, replyValue),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.lg,
            ),
            child: Row(
              children: [
                Icon(Icons.reply, size: 20, color: palette.mutedText),
                const SizedBox(width: AppSpacing.lg),
                Text(replyLabel, style: Theme.of(context).textTheme.bodyLarge),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The reactions left on a bubble.
///
/// One round chip per distinct emoji, with a count when more than one person
/// left the same one — which in a two-person chat means both of you did. The
/// count sits on the corner of the chip rather than beside it, so a row of
/// reactions stays a row of faces and not a row of sums.
class _ReactionChips extends StatelessWidget {
  const _ReactionChips({required this.message, required this.onReact});

  final ChatMessage message;
  final ValueChanged<String?> onReact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    // Grouped in the order they would be read: theirs first, then yours.
    final counts = <String, int>{};
    for (final emoji in [message.theirReaction, message.myReaction]) {
      if (emoji == null) continue;
      counts[emoji] = (counts[emoji] ?? 0) + 1;
    }
    if (counts.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 3,
      children: [
        for (final entry in counts.entries)
          GestureDetector(
            // Tapping a reaction you left takes it back; tapping one only the
            // other person left does nothing, because it is not yours to undo.
            onTap: message.myReaction == entry.key ? () => onReact(null) : null,
            child: Container(
              padding: EdgeInsets.fromLTRB(5, 2, entry.value > 1 ? 4 : 5, 2),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: message.myReaction == entry.key
                      ? palette.primary
                      : palette.border,
                ),
                boxShadow: [
                  BoxShadow(
                    color: palette.shadow,
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(entry.key, style: const TextStyle(fontSize: 12)),
                  // The count only appears when there is something to count,
                  // so a single reaction stays a single character wide.
                  if (entry.value > 1) ...[
                    const SizedBox(width: 2),
                    Text(
                      '${entry.value}',
                      style: TextStyle(
                        fontSize: 10,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        color: palette.mutedText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Drag a bubble sideways to reply to it.
///
/// The gesture a chat has taught everyone, and it leaves the long press free
/// for reactions. It only tracks horizontal drags, so scrolling the thread is
/// untouched.
class _SwipeToReply extends StatefulWidget {
  const _SwipeToReply({required this.onReply, required this.child});

  final VoidCallback onReply;
  final Widget child;

  @override
  State<_SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<_SwipeToReply> {
  static const _trigger = 56.0;

  double _offset = 0;
  bool _fired = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return GestureDetector(
      onHorizontalDragUpdate: (details) {
        // Only one way: dragging the other way is how you get back, and both
        // directions meaning "reply" makes the gesture impossible to cancel.
        final next = (_offset + details.delta.dx).clamp(0.0, 80.0);
        setState(() => _offset = next);

        if (!_fired && next >= _trigger) {
          _fired = true;
          AppHaptics.selection();
        }
      },
      onHorizontalDragEnd: (_) {
        if (_offset >= _trigger) widget.onReply();
        setState(() {
          _offset = 0;
          _fired = false;
        });
      },
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          if (_offset > 8)
            Opacity(
              opacity: (_offset / _trigger).clamp(0.0, 1.0),
              child: Icon(Icons.reply, size: 20, color: palette.mutedText),
            ),
          AnimatedContainer(
            duration: Duration(milliseconds: _offset == 0 ? 180 : 0),
            curve: Curves.easeOut,
            transform: Matrix4.translationValues(_offset, 0, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}

class _QuotedMessage extends StatelessWidget {
  const _QuotedMessage({required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = mine ? palette.onPrimary : palette.primary;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: (mine ? palette.onPrimary : palette.text).withValues(
          alpha: 0.08,
        ),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border(left: BorderSide(color: accent, width: 3)),
      ),
      child: Text(
        message.text ?? '',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: mine
              ? palette.onPrimary.withValues(alpha: 0.85)
              : palette.mutedText,
        ),
      ),
    );
  }
}

class _ReplyPreview extends StatelessWidget {
  const _ReplyPreview({required this.message, required this.onCancel});

  final ChatMessage message;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: palette.surface2,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: Row(
        children: [
          Container(width: 3, height: 34, color: palette.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.replyingTo,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: palette.primary),
                ),
                Text(
                  message.text ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, size: 18, color: palette.mutedText),
            onPressed: onCancel,
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatefulWidget {
  const _Composer({
    required this.controller,
    required this.onSend,
    this.focusNode,
  });

  final TextEditingController controller;
  final VoidCallback onSend;

  /// Held by the screen so replying to a message can put the cursor here.
  final FocusNode? focusNode;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    final hasText = widget.controller.text.trim().isNotEmpty;
    if (hasText != _hasText) setState(() => _hasText = hasText);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: palette.surface2,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    border: Border.all(color: palette.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // No emoji button: every mobile keyboard already has
                      // one, and a second entry point that opens the same
                      // thing is a button that earns nothing.
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: TextField(
                          controller: widget.controller,
                          focusNode: widget.focusNode,
                          minLines: 1,
                          maxLines: 5,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                            hintText: l10n.typeMessage,
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      // Attach and camera come back with photo messages,
                      // which need the bubble to render an image before the
                      // buttons mean anything. A control that does nothing is
                      // worse than one that is not there yet.
                      const SizedBox(width: AppSpacing.md),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              // Always send, and visibly off when there is nothing to send.
              //
              // It used to turn into a microphone on an empty field, which was
              // three faults wearing one button: it advertised voice messages
              // that do not exist, it did nothing when pressed, and it stayed
              // in full colour while doing nothing — so the only way to learn
              // it was dead was to press it. A control that looks alive and
              // is not teaches people that controls here might not work, and
              // it is the first thing a reviewer taps.
              AnimatedOpacity(
                opacity: _hasText ? 1 : 0.38,
                duration: const Duration(milliseconds: 160),
                child: Material(
                  color: palette.primary,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _hasText ? widget.onSend : null,
                    child: SizedBox(
                      width: 46,
                      height: 46,
                      child: Icon(
                        Icons.send_rounded,
                        color: palette.onPrimary,
                        size: 21,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The date a run of messages belongs to.
///
/// Centred and quiet: it is a heading for the messages under it, not one of
/// them. Today and yesterday are named, the rest of the week is a weekday, and
/// older days are a date — see [Formatters.dayLabel].
class _DaySeparator extends StatelessWidget {
  const _DaySeparator({required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: palette.surface2,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: palette.border),
          ),
          child: Text(
            Formatters.dayLabel(
              day,
              Localizations.localeOf(context),
              today: l10n.today,
              yesterday: l10n.yesterday,
            ),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: palette.mutedText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Why the composer is not there.
///
/// Reads like the day separator rather than an error: nothing has gone wrong,
/// this is simply where the conversation stands. The composer is removed
/// rather than disabled — a text box you can type into and never send from is
/// a worse answer than no text box.
class _CannotSendNotice extends StatelessWidget {
  const _CannotSendNotice({required this.reason});

  final String? reason;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    final text = switch (reason) {
      'BLOCKED' => l10n.cannotSendBlocked,
      'AWAITING_ACCEPT' => l10n.cannotSendAwaiting,
      // Declined covers unmatch too. The friends-only wording would claim a
      // policy that may not even be set; the plain sentence is the honest one.
      'DECLINED' => l10n.cannotSendBlocked,
      _ => l10n.cannotSendNotFriends,
    };

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.lg,
        ),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: palette.surface2,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: palette.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 16, color: palette.mutedText),
                const SizedBox(width: AppSpacing.md),
                Flexible(
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
