import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

/// The word PREMIUM, set in the display face.
///
/// Its own widget because it appears in two places that must not drift apart —
/// the map, where it is an invitation, and the top of the premium screen, where
/// it is a title — and because the pixel face needs handling the body face does
/// not: no weights, generous letter spacing, and a size that has to be given
/// rather than inherited.
class PremiumWordmark extends StatelessWidget {
  const PremiumWordmark({
    super.key,
    required this.fontSize,
    this.color = AppColors.premium,
    this.glow = true,
  });

  final double fontSize;
  final Color color;

  /// A soft bloom behind the letters. On the map it lifts the word off
  /// whatever the map happens to be showing underneath.
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Text(
      'PREMIUM',
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: AppTypography.displayFontFamily,
        fontSize: fontSize,
        color: color,
        height: 1,
        // A pixel face sets its glyphs tight. Without this the word reads as
        // one long shape rather than seven letters.
        letterSpacing: fontSize * 0.08,
        shadows: glow
            ? [
                Shadow(
                  color: AppColors.premium.withValues(alpha: 0.55),
                  blurRadius: fontSize * 0.7,
                ),
                // A second, tighter pass. One blur alone reads as a smudge;
                // two read as light.
                Shadow(
                  color: AppColors.premiumDeep.withValues(alpha: 0.45),
                  blurRadius: fontSize * 0.25,
                ),
              ]
            : null,
      ),
    );
  }
}
