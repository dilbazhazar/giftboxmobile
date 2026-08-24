import 'package:flutter/material.dart';

import '../../../core/feedback/app_haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/gender.dart';

/// The two cards, and no third option.
///
/// Written as cards rather than a dropdown or a pair of radio buttons because
/// this is asked exactly once in the life of an account and cannot be changed
/// afterwards. A control that looks like a setting invites the reflex people
/// have towards settings — pick something, move on, come back later — and
/// there is no later here. Something the size of a card gets read.
///
/// Nothing is preselected. A default on a question that cannot be re-answered
/// is a guess that half the people who tap past it will be stuck with.
class GenderChoice extends StatelessWidget {
  const GenderChoice({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final Gender? value;
  final ValueChanged<Gender> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Card(
            gender: Gender.female,
            selected: value == Gender.female,
            enabled: enabled,
            onTap: () => onChanged(Gender.female),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _Card(
            gender: Gender.male,
            selected: value == Gender.male,
            enabled: enabled,
            onTap: () => onChanged(Gender.male),
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.gender,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final Gender gender;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    final label = gender == Gender.female ? l10n.genderFemale : l10n.genderMale;
    final icon = gender == Gender.female
        ? Icons.female_rounded
        : Icons.male_rounded;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          color: selected
              ? palette.primary.withValues(alpha: 0.10)
              : palette.surface,
          border: Border.all(
            color: selected ? palette.primary : palette.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? () {
              AppHaptics.selection();
              onTap();
            } : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.xl,
                horizontal: AppSpacing.md,
              ),
              child: Column(
                children: [
                  Icon(
                    icon,
                    size: 34,
                    color: selected ? palette.primary : palette.mutedText,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: selected ? palette.primary : palette.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
