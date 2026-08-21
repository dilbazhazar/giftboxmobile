import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../media/domain/media.dart';
import '../domain/app_notification.dart';

/// One line: who, what, when, and a look at the thing it happened to.
///
/// The sentence is built here rather than sent by the server, because only the
/// client knows what language the reader reads — and because "Ayşe, Mehmet and
/// 22 others" is a way of *reading* twenty-four events, not a twenty-fourth
/// kind of event.
class NotificationRow extends StatelessWidget {
  const NotificationRow({
    super.key,
    required this.notification,
    required this.onTap,
    required this.onActorTap,
  });

  final AppNotification notification;
  final VoidCallback onTap;
  final void Function(NotificationActor actor) onActorTap;

  @override
  Widget build(BuildContext context) {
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
                child: Text.rich(
                  TextSpan(
                    children: [
                      if (actor != null)
                        TextSpan(
                          text: _who(l10n),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      TextSpan(text: ' ${_what(l10n)} '),
                      TextSpan(
                        text: Formatters.shortAgo(notification.createdAt, locale),
                        style: TextStyle(color: palette.mutedText),
                      ),
                    ],
                  ),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              if (notification.targetPreview != null) ...[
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
