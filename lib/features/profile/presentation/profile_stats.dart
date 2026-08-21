import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// One number on a profile.
///
/// Shared by your own profile and everyone else's: the two screens do
/// different jobs, but a person's counts should look the same wherever they
/// are read, and a second copy of this is how the two quietly drift apart.
///
/// Left-aligned rather than centred, so the number sits directly above the
/// first letter of its label. Centring each column makes the numbers wander
/// as their widths change — a jump from 9 to 10 shifts the digit sideways,
/// which is noticeable on a screen you open every day.
class ProfileStat extends StatelessWidget {
  const ProfileStat({
    super.key,
    required this.value,
    required this.label,
    this.onTap,
  });

  final int value;
  final String label;

  /// Set when the number leads somewhere. Counts that lead nowhere stay
  /// plain — a tappable-looking number that does nothing is worse than one
  /// that never invited the tap.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$value',
          // A notch below the headline scale. At 22/w700 these three numbers
          // were the loudest thing on the screen, which put the shouting on
          // the counter rather than on the work underneath it.
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: palette.mutedText),
        ),
      ],
    );

    if (onTap == null) return content;

    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: content,
      ),
    );
  }
}
