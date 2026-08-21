import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/settings/settings_controller.dart';
import 'package:giftbox/core/storage/app_preferences.dart';
import 'package:giftbox/core/theme/app_theme.dart';
import 'package:giftbox/features/onboarding/presentation/onboarding_screen.dart';
import 'package:giftbox/l10n/gen/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpOnboarding(
  WidgetTester tester, {
  required Brightness brightness,
}) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await AppPreferences.create();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [appPreferencesProvider.overrideWithValue(preferences)],
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: brightness == Brightness.dark
            ? ThemeMode.dark
            : ThemeMode.light,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const OnboardingScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders the first page in Turkish and advances', (tester) async {
    await _pumpOnboarding(tester, brightness: Brightness.light);

    expect(find.text('Yakınında bir sürpriz var'), findsOneWidget);
    expect(find.text('Devam'), findsOneWidget);
    expect(find.text('Atla'), findsOneWidget);

    await tester.tap(find.text('Devam'));
    await tester.pumpAndSettle();

    expect(find.text('Bulunduğun yere bırak'), findsOneWidget);
  });

  testWidgets('reaches the last page and swaps the button label', (
    tester,
  ) async {
    await _pumpOnboarding(tester, brightness: Brightness.dark);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Devam'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Tanış, sohbet et'), findsOneWidget);
    expect(find.text('Başla'), findsOneWidget);
    expect(find.text('Devam'), findsNothing);
  });
}
