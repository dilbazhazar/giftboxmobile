import 'package:shared_preferences/shared_preferences.dart';

/// Non-sensitive local key/value state (onboarding flag, theme, locale).
/// Tokens never go here — see [SecureTokenStore].
class AppPreferences {
  AppPreferences(this._prefs);

  final SharedPreferences _prefs;

  static const _kOnboardingSeen = 'onboarding_seen';
  static const _kThemeMode = 'theme_mode';
  static const _kLocale = 'locale';

  static Future<AppPreferences> create() async =>
      AppPreferences(await SharedPreferences.getInstance());

  bool get onboardingSeen => _prefs.getBool(_kOnboardingSeen) ?? false;
  Future<void> setOnboardingSeen(bool value) =>
      _prefs.setBool(_kOnboardingSeen, value);

  /// One of `system` | `light` | `dark`. Defaults to `system` so the app
  /// follows the OS appearance until the user overrides it.
  String get themeMode => _prefs.getString(_kThemeMode) ?? 'system';
  Future<void> setThemeMode(String value) =>
      _prefs.setString(_kThemeMode, value);

  /// Mock-registration state. Only exists while `AppConfig.useMockData` is on;
  /// with a live backend the account lives server-side and none of this is
  /// consulted. Deliberately holds no token — those go to secure storage.
  static const _kRegisteredEmail = 'registered_email';
  static const _kRegisteredPhone = 'registered_phone';
  static const _kProfileDisplayName = 'profile_display_name';
  static const _kProfileUsername = 'profile_username';
  static const _kProfileAvatar = 'profile_avatar_base64';
  static const _kProfileAvatarUrl = 'profile_avatar_url';

  String? get registeredEmail => _prefs.getString(_kRegisteredEmail);
  String? get registeredPhone => _prefs.getString(_kRegisteredPhone);
  String? get profileDisplayName => _prefs.getString(_kProfileDisplayName);
  String? get profileUsername => _prefs.getString(_kProfileUsername);
  String? get profileAvatarBase64 => _prefs.getString(_kProfileAvatar);

  /// Kept alongside the encoded copy so the avatar still renders if the
  /// download failed or was skipped for size.
  String? get profileAvatarUrl => _prefs.getString(_kProfileAvatarUrl);

  Future<void> setRegistration({
    required String email,
    required String phone,
  }) async {
    await _prefs.setString(_kRegisteredEmail, email);
    await _prefs.setString(_kRegisteredPhone, phone);
  }

  Future<void> setProfile({
    String? displayName,
    String? username,
    String? avatarBase64,
    String? avatarUrl,
  }) async {
    if (displayName != null) {
      await _prefs.setString(_kProfileDisplayName, displayName);
    }
    if (username != null) {
      await _prefs.setString(_kProfileUsername, username);
    }
    if (avatarBase64 != null) {
      await _prefs.setString(_kProfileAvatar, avatarBase64);
    }
    if (avatarUrl != null) {
      await _prefs.setString(_kProfileAvatarUrl, avatarUrl);
    }
  }

  /// Handles and phone numbers already claimed on this device. With a live
  /// backend these constraints are database uniqueness rules; the mock keeps
  /// them here so the same duplicate is rejected either way.
  static const _kTakenUsernames = 'taken_usernames';
  static const _kTakenPhones = 'taken_phones';

  List<String> get takenUsernames =>
      _prefs.getStringList(_kTakenUsernames) ?? const [];

  List<String> get takenPhones =>
      _prefs.getStringList(_kTakenPhones) ?? const [];

  Future<void> claim({required String username, required String phone}) async {
    await _prefs.setStringList(
      _kTakenUsernames,
      {...takenUsernames, username}.toList(),
    );
    await _prefs.setStringList(_kTakenPhones, {...takenPhones, phone}.toList());
  }

  /// Releases the claims of the account being deleted, so the handle and the
  /// number become available again.
  Future<void> release({String? username, String? phone}) async {
    if (username != null) {
      await _prefs.setStringList(
        _kTakenUsernames,
        takenUsernames.where((u) => u != username).toList(),
      );
    }
    if (phone != null) {
      await _prefs.setStringList(
        _kTakenPhones,
        takenPhones.where((p) => p != phone).toList(),
      );
    }
  }

  /// Who may message this user. With a live backend this belongs to the
  /// account, not the device; the mock keeps it here so the behaviour can be
  /// exercised end to end.
  static const _kMessagePolicy = 'message_policy';

  String? get messagePolicy => _prefs.getString(_kMessagePolicy);

  Future<void> setMessagePolicy(String value) =>
      _prefs.setString(_kMessagePolicy, value);

  /// The provider URL is dropped once the user supplies their own photo, so
  /// the two never disagree about which avatar is current.
  Future<void> clearAvatarUrl() => _prefs.remove(_kProfileAvatarUrl);

  Future<void> clearAvatar() async {
    await _prefs.remove(_kProfileAvatar);
    await _prefs.remove(_kProfileAvatarUrl);
  }

  Future<void> clearRegistration() async {
    await _prefs.remove(_kRegisteredEmail);
    await _prefs.remove(_kRegisteredPhone);
    await _prefs.remove(_kProfileDisplayName);
    await _prefs.remove(_kProfileUsername);
    await _prefs.remove(_kProfileAvatar);
    await _prefs.remove(_kProfileAvatarUrl);
    await _prefs.remove(_kMessagePolicy);
  }

  /// Whether the app answers touch in the hand and in the ear.
  ///
  /// On by default, and the user's to switch off: some people find haptics
  /// unpleasant, some find tap sounds unbearable, and neither is a preference
  /// to argue with. Kept on the device rather than on the account, because it
  /// is about this phone and how it is held.
  static const _kHaptics = 'haptics_enabled';
  static const _kTapSound = 'tap_sound_enabled';

  bool get hapticsEnabled => _prefs.getBool(_kHaptics) ?? true;
  Future<void> setHapticsEnabled(bool value) =>
      _prefs.setBool(_kHaptics, value);

  bool get tapSoundEnabled => _prefs.getBool(_kTapSound) ?? true;

  /// The notification chime and the refresh tick. Separate from the tap
  /// sound: one is the app talking, the other is the app answering, and
  /// people who want one often do not want the other.
  static const _kAppSound = 'app_sound_enabled';

  bool get appSoundEnabled => _prefs.getBool(_kAppSound) ?? true;
  Future<void> setAppSoundEnabled(bool value) =>
      _prefs.setBool(_kAppSound, value);
  Future<void> setTapSoundEnabled(bool value) =>
      _prefs.setBool(_kTapSound, value);

  /// `null` means "follow the device language".
  String? get localeCode => _prefs.getString(_kLocale);
  Future<void> setLocaleCode(String? value) => value == null
      ? _prefs.remove(_kLocale)
      : _prefs.setString(_kLocale, value);
}
