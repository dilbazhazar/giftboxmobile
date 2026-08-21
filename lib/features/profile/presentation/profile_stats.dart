import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// One number on a profile.
///
/// Shared by your own profile and everyone else's: the two screens do
/// different jobs, but a person's counts should look the same wherever they
/// are read, and a second copy of this is how the two quietly drift apart.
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
      children: [
        Text('$value', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: palette.mutedText),
        ),
      ],
    );

    return SizedBox(
      width: 96,
      child: onTap == null
          ? content
          : Semantics(
              button: true,
              label: label,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: content,
                ),
              ),
            ),
    );
  }
}

/// The hairline between two [ProfileStat]s.
class ProfileStatDivider extends StatelessWidget {
  const ProfileStatDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 28, color: context.palette.border);
}
