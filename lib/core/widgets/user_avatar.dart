import 'package:flutter/material.dart';

import '../../features/media/domain/media.dart';
import '../utils/formatters.dart';
import '../theme/app_colors.dart';
import 'app_image.dart';
import 'app_circular_progress.dart';
import 'gift_glyph.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.media,
    this.fallbackLabel,
    this.size = 44,
    this.isOnline = false,
    this.showOnlineDot = false,
    this.borderColor,
    this.borderWidth = 0,
    this.isPremium = false,
    this.showPremiumTick = true,
  });

  final Media? media;
  final String? fallbackLabel;
  final double size;
  final bool isOnline;
  final bool showOnlineDot;
  final Color? borderColor;
  final double borderWidth;

  /// Draws the ring, and the tick unless it is suppressed.
  ///
  /// Premium is shown on the picture rather than beside the name because the
  /// picture is the one part of a person that appears everywhere — a list, a
  /// Giftbox, a Post, a notification — while the name often does not.
  final bool isPremium;

  /// Whether the tick is drawn alongside the ring.
  ///
  /// Off wherever the presence dot lives: both want the bottom-right corner,
  /// and stacking them would leave one of the two unreadable. The ring still
  /// says premium there; the corner stays with presence, which is the thing
  /// that changes minute to minute and therefore the thing worth looking at.
  final bool showPremiumTick;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final initials = Formatters.initial(
      fallbackLabel,
      locale: Localizations.maybeLocaleOf(context),
    );

    // The premium ring outranks whatever border was asked for. A caller that
    // wanted a plain outline is not wrong; it just did not know, and premium
    // is the more specific fact about this person.
    final ringWidth = isPremium
        ? (size * 0.055).clamp(1.6, 3.2)
        : borderWidth;
    final ringColour = isPremium ? AppColors.premium : borderColor;

    Widget avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.surface2,
        border: ringWidth > 0
            ? Border.all(
                color: ringColour ?? palette.border,
                width: ringWidth.toDouble(),
              )
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: media == null
          ? Center(
              child: Text(
                initials,
                style: TextStyle(
                  color: palette.mutedText,
                  fontWeight: FontWeight.w600,
                  fontSize: size * 0.38,
                ),
              ),
            )
          : AppImage(
              media: media,
              // Ask for the smallest variant that still looks sharp.
              variant: size <= 64
                  ? MediaVariant.avatarSmall
                  : size <= 160
                  ? MediaVariant.avatarMedium
                  : MediaVariant.avatarLarge,
              placeholderIcon: Text(
                initials,
                style: TextStyle(
                  color: palette.mutedText,
                  fontWeight: FontWeight.w600,
                  fontSize: size * 0.38,
                ),
              ),
            ),
    );

    final tick = isPremium && showPremiumTick && !showOnlineDot;
    if (!showOnlineDot && !tick) return avatar;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        if (showOnlineDot)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.28,
              height: size * 0.28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isOnline ? palette.success : palette.mutedText,
                border: Border.all(
                  color: palette.background,
                  width: size * 0.05,
                ),
              ),
            ),
          ),
        if (tick)
          Positioned(
            right: -size * 0.02,
            bottom: -size * 0.02,
            // Grows with the avatar, but never below the size at which the
            // check inside it stops being a check. On a 30px avatar that means
            // the badge is proportionally large — which is the right trade:
            // a mark too small to read is not a smaller mark, it is a smudge.
            child: PremiumTick(size: (size * 0.34).clamp(14.0, 34.0)),
          ),
      ],
    );
  }
}

/// The mark a verified badge has taught everyone to read, in our colour.
///
/// The shape is borrowed on purpose — a scalloped disc with a check in it is
/// understood without a legend, which is the whole job. The colour is not
/// borrowed: blue would be a claim about identity, and this is a claim about a
/// subscription.
class PremiumTick extends StatelessWidget {
  const PremiumTick({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // A ring of page colour underneath, so the badge reads as sitting on
          // the avatar rather than being part of the photograph.
          Icon(Icons.verified, size: size, color: palette.background),

          // The check in this glyph is a hole, not a stroke — whatever is
          // behind it shows through. Left alone that is the page, which makes
          // the mark read as a dark check on a light theme and an invisible
          // one on a dark theme. This disc is what the check is made of.
          Container(
            width: size * 0.52,
            height: size * 0.52,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
          ),

          Icon(Icons.verified, size: size * 0.88, color: AppColors.premium),
        ],
      ),
    );
  }
}

/// Avatar wrapped in a remaining-time ring — the same composition the map
/// markers use, so a Giftbox reads identically in a list and on the map.
class CountdownAvatar extends StatelessWidget {
  const CountdownAvatar({
    super.key,
    required this.progress,
    required this.size,
    this.media,
    this.fallbackLabel,
    this.isMine = false,
  });

  final double progress;
  final double size;
  final Media? media;
  final String? fallbackLabel;

  /// Adds the same discreet pip the map uses for your own Giftboxes.
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AppCircularProgress(
            progress: progress,
            size: size,
            child: UserAvatar(
              media: media,
              fallbackLabel: fallbackLabel,
              size: size,
            ),
          ),
          if (isMine)
            Positioned(
              right: -1,
              bottom: -1,
              child: Container(
                width: size * 0.26,
                height: size * 0.26,
                decoration: BoxDecoration(
                  color: palette.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.surface, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The Giftbox mark inside a remaining-time ring — how someone else's Giftbox
/// appears everywhere. Their avatar belongs to their profile, not to the map.
class GiftboxCountdownMark extends StatelessWidget {
  const GiftboxCountdownMark({
    super.key,
    required this.progress,
    required this.size,
  });

  final double progress;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AppCircularProgress(
      progress: progress,
      size: size,
      child: ColoredBox(
        color: palette.surface,
        child: Center(child: GiftGlyph(size: size * 0.52)),
      ),
    );
  }
}
