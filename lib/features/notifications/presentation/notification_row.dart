import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../friends/data/friendship_repository.dart';
import '../../media/domain/media.dart';
import '../domain/app_notification.dart';

/// One line: who, what, when, and a look at the thing it happened to.
///
/// The sentence is built here rather than sent by the server, because only the
/// client knows what language the reader reads — and because "Ayşe, Mehmet and
/// 22 others" is a way of *reading* twenty-four events, not a twenty-fourth
/// kind of event.
class NotificationRow extends ConsumerWidget {
  const NotificationRow({
    super.key,
    required this.notification,
    required this.onTap,
    required this.onActorTap,
  });

  final AppNotification notification;
  final VoidCallback onTap;
  final void Function(NotificationActor actor) onActorTap;

  /// Whether this row can be answered where it sits.
  ///
  /// One person, one request, still pending. A stacked notification — "Ayşe,
  /// Mehmet and 22 others" — has no single answer to give, so it keeps the
  /// old behaviour of opening the requests list.
  bool get _isAnswerable =>
      notification.kind == NotificationKind.friendRequest &&
      notification.actors.length == 1 &&
      notification.actor != null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final actor = notification.actor;

    return Material(
      // Unread lines sit on a tint rather than carrying a dot. A dot is one
      // more thing to look at; the tint is read without being looked at.
      color: notification.isUnread
          ? palette.primary.withValues(alpha: 0.06)
          : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.page,
            vertical: AppSpacing.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _Faces(
                actors: notification.actors,
                kind: notification.kind,
                onTap: onActorTap,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          if (actor != null)
                            TextSpan(
                              text: _who(l10n),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          TextSpan(text: ' ${_what(l10n)}'),
                        ],
                      ),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 2),
                    // On its own line, under the sentence. Inline it read as
                    // part of the sentence — "gönderini beğendi 2 saat" is
                    // grammar nobody wrote on purpose.
                    Text(
                      Formatters.ago(notification.createdAt, locale),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: palette.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              // Answered here rather than two screens away. A friend request
              // is the one notification that arrives already carrying its own
              // question, and making somebody open a list to say yes is
              // asking them to navigate to a decision they have already made.
              if (_isAnswerable) ...[
                const SizedBox(width: AppSpacing.sm),
                _AcceptButton(actor: notification.actor!),
              ] else if (notification.targetPreview != null) ...[
                const SizedBox(width: AppSpacing.md),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: AppImage(
                      media: notification.targetPreview,
                      variant: MediaVariant.postThumbnail,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// "Ayşe", "Ayşe and Mehmet", "Ayşe, Mehmet and 22 others".
  String _who(AppLocalizations l10n) {
    final names = notification.actors.map((a) => a.username).toList();
    final others = notification.othersCount;

    if (names.length == 1 && others == 0) return names.first;
    if (others == 0) return l10n.twoPeople(names.first, names.last);
    if (names.length == 1) return l10n.oneAndOthers(names.first, others);
    return l10n.twoAndOthers(names.first, names.last, others);
  }

  String _what(AppLocalizations l10n) => switch (notification.kind) {
    NotificationKind.friendRequest => l10n.notifiedFriendRequest,
    NotificationKind.friendAccepted => l10n.notifiedFriendAccepted,
    NotificationKind.messageRequest => l10n.notifiedMessageRequest,
    NotificationKind.postLiked => l10n.notifiedPostLiked,
    NotificationKind.giftboxOpened => l10n.notifiedGiftboxOpened,
    // No amount in the sentence: the campaign values change in the database,
    // and an old row must not claim today's number. The exact figure was in
    // the push banner, written at the moment it was true.
    NotificationKind.referralJoined => l10n.notifReferral,
    // An older app meeting a newer server. Saying something vague beats
    // dropping the line, which would leave the badge counting an invisible row.
    NotificationKind.unknown => l10n.notifiedSomething,
  };
}

/// The faces, stacked when there are several.
///
/// Overlapped rather than lined up: a row of five avatars is a list, and this
/// is one event that several people took part in.
class _Faces extends StatelessWidget {
  const _Faces({required this.actors, required this.kind, required this.onTap});

  final List<NotificationActor> actors;
  final NotificationKind kind;
  final void Function(NotificationActor actor) onTap;

  static const double size = 46;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final stacked = actors.length > 1;

    return SizedBox(
      width: size + (stacked ? 14 : 0),
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Drawn back to front so the newest face is the one on top and the
          // one the finger lands on.
          for (var i = actors.length - 1; i >= 0; i--)
            Positioned(
              left: i * 14,
              child: GestureDetector(
                onTap: () => onTap(actors[i]),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    // A ring in the page colour, so overlapping faces stay
                    // separate instead of merging into one shape.
                    border: Border.all(color: palette.background, width: 2),
                  ),
                  child: UserAvatar(
                    media: actors[i].avatar,
                    fallbackLabel: actors[i].name,
                    size: stacked ? size - 8 : size,
                    isPremium: actors[i].isPremium,
                    // Stacked faces overlap; a badge would sit under the one
                    // in front of it.
                    showPremiumTick: !stacked,
                  ),
                ),
              ),
            ),
          if (!stacked)
            Positioned(
              right: -2,
              bottom: -2,
              child: _KindBadge(kind: kind),
            ),
        ],
      ),
    );
  }
}

/// The small mark that says what kind of thing this was, without reading.
class _KindBadge extends StatelessWidget {
  const _KindBadge({required this.kind});

  final NotificationKind kind;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final (icon, colour) = switch (kind) {
      NotificationKind.postLiked => (Icons.favorite, const Color(0xFFED4956)),
      NotificationKind.messageRequest => (
        Icons.mail_outline,
        palette.primary,
      ),
      NotificationKind.friendRequest => (Icons.person_add, palette.primary),
      NotificationKind.friendAccepted => (Icons.people_alt, palette.success),
      NotificationKind.giftboxOpened => (
        Icons.card_giftcard,
        palette.primary,
      ),
      NotificationKind.referralJoined => (
        Icons.celebration,
        palette.success,
      ),
      NotificationKind.unknown => (Icons.notifications, palette.mutedText),
    };

    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: colour,
        shape: BoxShape.circle,
        border: Border.all(color: palette.background, width: 2),
      ),
      child: Icon(icon, size: 11, color: Colors.white),
    );
  }
}

/// Accept, in place.
///
/// It answers and then stays: the row becomes "you are friends" rather than
/// vanishing, because a line that disappears the instant it is tapped leaves
/// nobody sure what they just did. The list refreshes on its own schedule.
class _AcceptButton extends ConsumerStatefulWidget {
  const _AcceptButton({required this.actor});

  final NotificationActor actor;

  @override
  ConsumerState<_AcceptButton> createState() => _AcceptButtonState();
}

class _AcceptButtonState extends ConsumerState<_AcceptButton> {
  bool _busy = false;
  bool _done = false;

  Future<void> _accept() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    AppHaptics.selection();

    try {
      await ref
          .read(friendshipRepositoryProvider)
          .accept(widget.actor.id);

      // Everything that counts pending requests, so the badge on the map and
      // the friends list agree with what just happened here.
      ref.invalidate(friendRequestsProvider);
      ref.invalidate(friendsProvider);

      if (!mounted) return;
      setState(() {
        _busy = false;
        _done = true;
      });
      AppFeedback.success(context, l10n.friendRequestAccepted);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppFeedback.error(context, l10n.errorGeneric);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    if (_done) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Icon(Icons.how_to_reg_rounded, size: 22, color: palette.success),
      );
    }

    return Semantics(
      button: true,
      label: l10n.accept,
      child: IconButton(
        onPressed: _busy ? null : _accept,
        tooltip: l10n.accept,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 40, height: 40),
        padding: EdgeInsets.zero,
        icon: _busy
            ? SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: palette.primary,
                ),
              )
            : Icon(Icons.person_add_alt_1, size: 22, color: palette.primary),
      ),
    );
  }
}
