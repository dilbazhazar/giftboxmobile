import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// A caption that unrolls sideways out of a round button.
///
/// Width rather than opacity: fading a pill in and out leaves a rectangle of
/// nothing sitting where it was, and on the map that rectangle is over the
/// content. Growing from the left edge makes it read as coming *out of* the
/// button it is attached to.
///
/// Shared rather than copied, because two of these sit on adjacent screens —
/// the map's countdown to the next daily reward, and the ad button on the
/// reward screen — and a reader who sees both should not be able to tell they
/// were written twice.
///
/// The text ellipsizes rather than overflowing, so the caller must give this a
/// bounded width. On a small phone with a long sentence, a clipped word is a
/// smaller failure than a stripe across the screen.
class SlidingLabel extends StatelessWidget {
  const SlidingLabel({
    super.key,
    required this.animation,
    required this.text,
    this.icon,
    this.gap = 8,
  });

  /// 0 fully retracted, 1 fully out.
  final Animation<double> animation;

  final String text;

  /// Optional, and small. The button beside it usually says enough.
  final IconData? icon;

  /// Room left for the button this unrolls out of. Zero when there is none.
  final double gap;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) {
        if (curved.value == 0) return const SizedBox.shrink();
        return ClipRect(
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: curved.value,
            child: Opacity(
              // Lags the width slightly, so the words arrive after there is
              // room for them rather than being squeezed out of the button.
              opacity: Curves.easeIn.transform(curved.value),
              child: child,
            ),
          ),
        );
      },
      child: Padding(
        padding: EdgeInsets.only(left: gap),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            // Black rather than the theme's surface: this sits over a map and
            // over an aurora, and neither of those has a colour to match.
            color: Colors.black.withValues(alpha: 0.68),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 12, color: Colors.white70),
                const SizedBox(width: 5),
              ],
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    // The countdown changes every second; without a fixed
                    // digit width the whole label twitches.
                    fontFeatures: [FontFeature.tabularFigures()],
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
