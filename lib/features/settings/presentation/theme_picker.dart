import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'settings_tiles.dart';

String themeModeLabel(AppLocalizations l10n, ThemeMode mode) => switch (mode) {
  ThemeMode.system => l10n.deviceTheme,
  ThemeMode.light => l10n.themeLight,
  ThemeMode.dark => l10n.themeDark,
};

/// Single-choice theme sheet. Exactly one option can be active, so these are
/// radios rather than switches — a switch would imply they combine.
Future<void> showThemePicker(BuildContext context, WidgetRef ref) {
  return showAppSheet<void>(
    context: context,
    title: AppLocalizations.of(context).theme,
    child: Consumer(
      builder: (context, ref, _) {
        final l10n = AppLocalizations.of(context);
        final current = ref.watch(settingsControllerProvider).themeMode;
        final controller = ref.read(settingsControllerProvider.notifier);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final mode in ThemeMode.values)
              ChoiceRow(
                label: themeModeLabel(l10n, mode),
                leading: ThemePreview(mode: mode, size: 34),
                selected: current == mode,
                onTap: () {
                  AppHaptics.selection();
                  controller.setThemeMode(mode);
                },
              ),
            const SizedBox(height: AppSpacing.lg),
          ],
        );
      },
    ),
  );
}
