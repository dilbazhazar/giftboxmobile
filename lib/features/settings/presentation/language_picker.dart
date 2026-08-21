import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'settings_tiles.dart';

/// `null` means "follow the device", which has no single flag.
String? languageFlag(Locale? locale) => switch (locale?.languageCode) {
  'tr' => '🇹🇷',
  'en' => '🇬🇧',
  _ => null,
};

String languageLabel(AppLocalizations l10n, Locale? locale) =>
    switch (locale?.languageCode) {
      'tr' => 'Türkçe',
      'en' => 'English',
      _ => l10n.deviceLanguage,
    };

const _options = <Locale?>[null, Locale('tr'), Locale('en')];

Future<void> showLanguagePicker(BuildContext context, WidgetRef ref) {
  return showAppSheet<void>(
    context: context,
    title: AppLocalizations.of(context).language,
    child: Consumer(
      builder: (context, ref, _) {
        final l10n = AppLocalizations.of(context);
        final current = ref.watch(settingsControllerProvider).locale;
        final controller = ref.read(settingsControllerProvider.notifier);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final locale in _options)
              ChoiceRow(
                label: languageLabel(l10n, locale),
                leading: LanguageBadge(flag: languageFlag(locale), size: 34),
                selected: current?.languageCode == locale?.languageCode,
                onTap: () {
                  AppHaptics.selection();
                  controller.setLocale(locale);
                },
              ),
            const SizedBox(height: AppSpacing.lg),
          ],
        );
      },
    ),
  );
}
