import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../media/domain/media.dart';
import 'profile_stats.dart';

/// The top of a profile: photo on the left, the three numbers beside it, the
/// name and the bio underneath.
///
/// One widget for both profiles rather than two that happen to match. Your own
/// profile and a stranger's differ in what you may *do* — publish, open
/// settings — and in nothing about how a person is presented. Two copies of
/// this is how the two slowly stop agreeing about what a person looks like.
///
/// The photo is left-aligned and the numbers sit beside it rather than under
/// it. That is not decoration: it puts the name, the counts and the bio in one
/// block near the top, so the grid below starts higher and more of the work is
/// on screen.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.avatar,
    required this.displayName,
    required this.postCount,
    required this.friendCount,
    required this.giftboxCount,
    this.bio,
    this.isPremium = false,
    this.onAvatarTap,
    this.onAvatarLongPress,
    this.onFriendsTap,
    this.avatarHeroTag,
    this.trailing,
  });

  final Media? avatar;
  final String displayName;

  final int postCount;
  final int friendCount;
  final int giftboxCount;

  final String? bio;
  final bool isPremium;

  final VoidCallback? onAvatarTap;
  final VoidCallback? onAvatarLongPress;

  /// The friend count is the obvious place to reach for when you want the
  /// list behind it. Only your own profile has one to show.
  final VoidCallback? onFriendsTap;

  final String? avatarHeroTag;

  /// Buttons that belong to this person — add, message, unfriend.
  final Widget? trailing;

  static const double avatarSize = 86;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    Widget photo = UserAvatar(
      media: avatar,
      fallbackLabel: displayName,
      size: avatarSize,
      // A hairline in the page's own border colour, until there is a status
      // to carry — at which point the ring becomes the status and this gives
      // way to it inside UserAvatar.
      borderColor: palette.border,
      borderWidth: 1,
      isPremium: isPremium,
    );

    if (avatarHeroTag != null) {
      photo = Hero(tag: avatarHeroTag!, child: photo);
    }
    if (onAvatarTap != null || onAvatarLongPress != null) {
      photo = GestureDetector(
        onTap: onAvatarTap,
        onLongPress: onAvatarLongPress,
        child: photo,
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              photo,
              const SizedBox(width: AppSpacing.xl),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ProfileStat(value: postCount, label: l10n.posts),
                    ),
                    Expanded(
                      child: ProfileStat(
                        value: friendCount,
                        label: l10n.friends,
                        onTap: onFriendsTap,
                      ),
                    ),
                    Expanded(
                      child: ProfileStat(
                        value: giftboxCount,
                        label: l10n.giftboxes,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Flexible(
                child: Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              // The badge used to sit here. It moved to the picture, which
              // is the part of a person that appears on every screen — a
              // name does not follow them into a Giftbox or onto a Post.
            ],
          ),
          if (bio != null && bio!.trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              bio!.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: palette.mutedText),
            ),
          ],
          if (trailing != null) ...[
            const SizedBox(height: AppSpacing.lg),
            trailing!,
          ],
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
