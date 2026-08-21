import 'package:characters/characters.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../core/settings/settings_controller.dart';

/// Local rules for a handle, checked before we ever hit the network.
abstract final class UsernameRules {
  static const int minLength = 3;
  static const int maxLength = 20;

  static final RegExp _allowed = RegExp(r'^[a-z][a-z0-9_]*$');

  /// Handles are ASCII, but simply dropping Turkish letters mangles names —
  /// "Şeyma Güneş" would become "eymagne". Transliterating first keeps the
  /// suggestion recognisable.
  static const Map<String, String> _transliterations = {
    'ç': 'c',
    'Ç': 'c',
    'ğ': 'g',
    'Ğ': 'g',
    'ı': 'i',
    'I': 'i',
    'İ': 'i',
    'ö': 'o',
    'Ö': 'o',
    'ş': 's',
    'Ş': 's',
    'ü': 'u',
    'Ü': 'u',
    'â': 'a',
    'Â': 'a',
    'î': 'i',
    'Î': 'i',
    'û': 'u',
    'Û': 'u',
  };

  /// Transliterated, lowercased and stripped of anything a handle may not
  /// contain, so what the user sees while typing is exactly what gets
  /// reserved.
  static String normalize(String input) {
    final buffer = StringBuffer();
    for (final character in input.characters) {
      buffer.write(_transliterations[character] ?? character);
    }
    return buffer.toString().toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9_]'),
      '',
    );
  }

  static bool isValid(String username) =>
      username.length >= minLength &&
      username.length <= maxLength &&
      _allowed.hasMatch(username);

  /// A first suggestion derived from the provider identity.
  static String suggestFrom(String email, {String? displayName}) {
    final base = normalize(
      (displayName ?? email.split('@').first).replaceAll(' ', ''),
    );
    if (base.length >= minLength) {
      return base.substring(0, base.length.clamp(0, maxLength));
    }
    return normalize(email.split('@').first).padRight(minLength, '1');
  }
}

enum UsernameStatus { idle, invalid, checking, available, taken, error }

abstract interface class UsernameService {
  Future<bool> isAvailable(String username);
}

/// Stand-in registry. Holds the handles the fixtures already use plus every
/// handle registered on this device, so the availability check is not a lie.
class MockUsernameService implements UsernameService {
  MockUsernameService(this._prefs);

  final AppPreferences _prefs;

  static const _reserved = {
    'admin',
    'giftbox',
    'support',
    'help',
    'root',
    'system',
    'moderator',
    'emre',
    'emree',
    'ayse',
    'aysee',
    'cann',
    'zeynepp',
    'berkk',
    'elifff',
    'deniz',
    'mertt',
  };

  @override
  Future<bool> isAvailable(String username) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (_reserved.contains(username)) return false;
    return !_prefs.takenUsernames.contains(username);
  }
}

class ApiUsernameService implements UsernameService {
  ApiUsernameService(this._dio);

  final Dio _dio;

  @override
  Future<bool> isAvailable(String username) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/users/username-available',
      queryParameters: {'username': username},
    );
    return response.data?['available'] as bool? ?? false;
  }
}

final usernameServiceProvider = Provider<UsernameService>((ref) {
  if (!AppConfig.useLiveAuth) {
    return MockUsernameService(ref.watch(appPreferencesProvider));
  }
  return ApiUsernameService(ref.watch(_usernameDioProvider));
});

/// Kept private so the auth feature owns its own Dio wiring.
final _usernameDioProvider = Provider<Dio>(
  (ref) => Dio(BaseOptions(baseUrl: AppConfig.apiUrl)),
);
