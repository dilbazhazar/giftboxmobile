import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/feedback/app_haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/domain/gender.dart';
import '../../auth/presentation/auth_controller.dart';

/// Which half of the map is being shown. Null is all of it.
///
/// Not persisted. It resets to everything each time the app opens, because a
/// filter that survives a restart is a filter people forget is on, and the
/// symptom is a map that looks empty for no reason anybody can see.
final mapGenderFilterProvider = StateProvider<Gender?>((ref) => null);

/// Two buttons, under the premium entry: everything, or the other half.
///
/// There are only ever two, and the second one is never the reader's own side.
/// "Only people like me" is a filter for avoiding somebody rather than finding
/// anybody, and the map is for finding.
///
/// Free for everyone. It makes the map more useful rather than less, and a
/// paywall on narrowing a crowded screen would be charging people to fix a
/// problem the product gave them.
class GenderFilter extends ConsumerWidget {
  const GenderFilter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mine = ref.watch(currentUserProvider)?.gender;

    // Nothing to offer somebody who has not answered yet. They are on their
    // way to the question anyway.
    if (mine == null) return const SizedBox.shrink();

    final other = mine.opposite;
    final selected = ref.watch(mapGenderFilterProvider);

    void choose(Gender? value) {
      if (value == selected) return;
      AppHaptics.selection();
      ref.read(mapGenderFilterProvider.notifier).state = value;
    }

    return Container(
      padding: const EdgeInsets.all(3),
      // Clipped, because the selected chip inside is its own pill and a pill
      // three pixels inside a pill pokes through the corners — the red fill
      // was visibly escaping the frame on the Kadın side.
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: Colors.black.withValues(alpha: 0.55),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Chip(
            label: l10n.filterAll,
            selected: selected == null,
            onTap: () => choose(null),
          ),
          _Chip(
            label: other == Gender.female ? l10n.genderFemale : l10n.genderMale,
            icon: other == Gender.female
                ? Icons.female_rounded
                : Icons.male_rounded,
            selected: selected == other,
            onTap: () => choose(other),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            color: selected ? palette.primary : Colors.transparent,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: selected ? palette.onPrimary : Colors.white70,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? palette.onPrimary : Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
