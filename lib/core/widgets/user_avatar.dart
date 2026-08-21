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
  });

  final Media? media;
  final String? fallbackLabel;
  final double size;
  final bool isOnline;
  final bool showOnlineDot;
  final Color? borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final initials = Formatters.initial(
      fallbackLabel,
      locale: Localizations.maybeLocaleOf(context),
    );

    Widget avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.surface2,
        border: borderWidth > 0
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

    if (!showOnlineDot) return avatar;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: size * 0.28,
            height: size * 0.28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isOnline ? palette.success : palette.mutedText,
              border: Border.all(color: palette.background, width: size * 0.05),
            ),
          ),
        ),
      ],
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
