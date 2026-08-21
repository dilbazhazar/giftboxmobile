import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// The count of things waiting.
///
/// Round for one and two digits and a pill beyond that, which is what a
/// circle forced to hold three characters turns into anyway. Anything over
/// ninety-nine reads as "99+": the exact number stopped being useful long
/// before that, and the badge has to stay the size of a badge.
class UnreadBadge extends StatelessWidget {
  const UnreadBadge({super.key, required this.count, this.size = 20});

  final int count;
  final double size;

  static String label(int count) => count > 99 ? '99+' : '$count';

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();

    final palette = context.palette;
    final text = label(count);

    return Container(
      height: size,
      constraints: BoxConstraints(minWidth: size),
      padding: EdgeInsets.symmetric(horizontal: text.length > 2 ? 6 : 0),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.primary,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: palette.onPrimary,
          fontSize: size * 0.55,
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
    );
  }
}
