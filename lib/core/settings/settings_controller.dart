import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../feedback/app_haptics.dart';
import '../feedback/app_sounds.dart';
import '../storage/app_preferences.dart';

/// Overridden in `main()` once SharedPreferences has been loaded.
final appPreferencesProvider = Provider<AppPreferences>(
  (ref) =>
      throw UnimplementedError('appPreferencesProvider must be overridden'),
);

@immutable
class AppSettings {
  const AppSettings({
    required this.themeMode,
    required this.locale,
    required this.haptics,
    required this.tapSound,
    required this.appSound,
  });

  final ThemeMode themeMode;

  /// `null` follows the device language.
  final Locale? locale;

  final bool haptics;
  final bool tapSound;
  final bool appSound;

  AppSettings copyWith({
    ThemeMode? themeMode,
    Locale? locale,
    bool clearLocale = false,
    bool? haptics,
    bool? tapSound,
    bool? appSound,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      locale: clearLocale ? null : (locale ?? this.locale),
      haptics: haptics ?? this.haptics,
      tapSound: tapSound ?? this.tapSound,
      appSound: appSound ?? this.appSound,
    );
  }
}

class SettingsController extends StateNotifier<AppSettings> {
  SettingsController(this._prefs)
    : super(
        AppSettings(
          themeMode: _decodeThemeMode(_prefs.themeMode),
          locale: _prefs.localeCode == null ? null : Locale(_prefs.localeCode!),
          haptics: _prefs.hapticsEnabled,
          tapSound: _prefs.tapSoundEnabled,
          appSound: _prefs.appSoundEnabled,
        ),
      ) {
    // Pushed into the feedback layer rather than read from it: haptics fire
    // from hundreds of touch points, and none of them should have to reach for
    // a provider to find out whether they are allowed to.
    AppHaptics.configure(
      haptics: _prefs.hapticsEnabled,
      sounds: _prefs.tapSoundEnabled,
    );
    AppSounds.configure(enabled: _prefs.appSoundEnabled);
  }

  final AppPreferences _prefs;

  static ThemeMode _decodeThemeMode(String value) => switch (value) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  static String _encodeThemeMode(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'light',
    ThemeMode.dark => 'dark',
    ThemeMode.system => 'system',
  };

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _prefs.setThemeMode(_encodeThemeMode(mode));
  }

  Future<void> setHaptics(bool enabled) async {
    state = state.copyWith(haptics: enabled);
    AppHaptics.configure(haptics: enabled, sounds: state.tapSound);
    // Turning it on answers in the hand immediately — the setting is about a
    // feeling, and describing one in words is a poor substitute for it.
    if (enabled) AppHaptics.impact();
    await _prefs.setHapticsEnabled(enabled);
  }

  Future<void> setTapSound(bool enabled) async {
    state = state.copyWith(tapSound: enabled);
    AppHaptics.configure(haptics: state.haptics, sounds: enabled);
    if (enabled) AppHaptics.tap();
    await _prefs.setTapSoundEnabled(enabled);
  }

  Future<void> setAppSound(bool enabled) async {
    state = state.copyWith(appSound: enabled);
    AppSounds.configure(enabled: enabled);
    // Turning it on plays the thing being turned on. Describing a sound in
    // words is a poor substitute for it.
    if (enabled) AppSounds.notification();
    await _prefs.setAppSoundEnabled(enabled);
  }

  Future<void> setLocale(Locale? locale) async {
    state = state.copyWith(locale: locale, clearLocale: locale == null);
    await _prefs.setLocaleCode(locale?.languageCode);
  }
}

final settingsControllerProvider =
    StateNotifierProvider<SettingsController, AppSettings>(
      (ref) => SettingsController(ref.watch(appPreferencesProvider)),
    );

/// Whether the intro flow has already been completed on this device.
class OnboardingController extends StateNotifier<bool> {
  OnboardingController(this._prefs) : super(_prefs.onboardingSeen);

  final AppPreferences _prefs;

  Future<void> complete() async {
    state = true;
    await _prefs.setOnboardingSeen(true);
  }

  Future<void> reset() async {
    state = false;
    await _prefs.setOnboardingSeen(false);
  }
}

final onboardingSeenProvider =
    StateNotifierProvider<OnboardingController, bool>(
      (ref) => OnboardingController(ref.watch(appPreferencesProvider)),
    );
