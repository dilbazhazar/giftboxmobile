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

    // A border in a BoxDecoration is painted inside the box, and the picture
    // fills that same box — so an outline drawn this way sits *on* the photo,
    // eating its edge, rather than around it. That is fine for a hairline
    // nobody is meant to notice. It is not fine for a ring that is the point.
    //
    // So premium gets a ring of its own on the outside, and the photo shrinks
    // to sit inside it with a gap of page between the two. The whole thing
    // still measures `size`, because a dozen layouts have already been built
    // on the assumption that an avatar is as wide as it says it is.
    final ringWidth = isPremium ? (size * 0.055).clamp(2.0, 4.0) : 0.0;
    final gap = isPremium ? (size * 0.05).clamp(1.5, 4.5) : 0.0;
    final photoSize = size - 2 * (ringWidth + gap);

    Widget photo = Container(
      width: photoSize,
      height: photoSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.surface2,
        // The caller's hairline still applies when there is no ring. When
        // there is, the ring is the more specific statement and this would
        // only add a second edge to an already busy one.
        border: !isPremium && borderWidth > 0
            ? Border.all(
                color: borderColor ?? palette.border,
                width: borderWidth,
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
                  fontSize: photoSize * 0.38,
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
                  fontSize: photoSize * 0.38,
                ),
              ),
            ),
    );

    Widget avatar = isPremium
        ? Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.premium,
                width: ringWidth.toDouble(),
              ),
            ),
            child: photo,
          )
        : photo;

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
          // A disc of page colour underneath, so the mark reads as sitting on
          // the avatar rather than being part of the photograph.
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: palette.background,
            ),
          ),

          // The star itself, filled — the same shape the website's premium
          // card uses, so the badge somebody sees on a profile is the badge
          // they saw on the page that sold it to them. It replaced a verified
          // tick, which is a borrowed vocabulary: that glyph means "this
          // account is who it claims to be" everywhere else on a phone, and
          // premium is a subscription, not an identity check.
          CustomPaint(
            size: Size.square(size * 0.78),
            painter: const _StarPainter(colour: AppColors.premium),
          ),
        ],
      ),
    );
  }
}

/// The five-pointed star, drawn rather than taken from an icon font.
///
/// Material has no filled star that matches the website's, and a badge that
/// differs between the page and the app is two badges. The path is the site's,
/// scaled from its 24-unit viewport to whatever size is asked for.
class _StarPainter extends CustomPainter {
  const _StarPainter({required this.colour});

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    final path = Path()
      ..moveTo(12 * scale, 2 * scale)
      ..lineTo(8.9 * scale, 8.3 * scale)
      ..lineTo(2 * scale, 9.3 * scale)
      ..lineTo(7 * scale, 14.2 * scale)
      ..lineTo(5.8 * scale, 21 * scale)
      ..lineTo(12 * scale, 17.8 * scale)
      ..lineTo(18.2 * scale, 21 * scale)
      ..lineTo(17 * scale, 14.2 * scale)
      ..lineTo(22 * scale, 9.3 * scale)
      ..lineTo(15.1 * scale, 8.3 * scale)
      ..close();

    canvas.drawPath(path, Paint()..color = colour);
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.colour != colour;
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
