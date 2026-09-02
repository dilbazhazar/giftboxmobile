import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/networking/dio_client.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/storage/app_preferences.dart';
import '../../../core/storage/secure_token_store.dart';
import '../../media/domain/media.dart';
import '../domain/app_user.dart';
import '../domain/gender.dart';
import '../domain/pending_registration.dart';
import 'apple_auth_service.dart';
import 'google_auth_service.dart';

/// How the user proved their identity. `google` and `apple` exchange a
/// provider ID token for our own JWT pair — the provider token never becomes
/// the app's session token.
enum AuthProvider { google, apple, email }

class AuthSession {
  const AuthSession({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  final AppUser user;
  final String accessToken;
  final String refreshToken;
}

/// Result of proving an identity: either the account already exists and we
/// have a session, or it does not and registration must be completed.
sealed class SignInOutcome {
  const SignInOutcome();
}

class SignedIn extends SignInOutcome {
  const SignedIn(this.session);
  final AuthSession session;
}

class RegistrationRequired extends SignInOutcome {
  const RegistrationRequired(this.pending);
  final PendingRegistration pending;
}

abstract interface class AuthRepository {
  /// Proves identity with the provider. **Creates nothing.**
  Future<SignInOutcome> signIn(AuthProvider provider);

  /// The only call that creates an account. Until it succeeds the user does
  /// not exist and no token is stored.
  Future<AuthSession> completeRegistration({
    required PendingRegistration pending,
    String? avatarOverride,
    required String fullName,
    required String username,
    required String phoneNumber,
    required Gender gender,

    /// ISO `yyyy-MM-dd`. The server refuses anybody under eighteen; the app
    /// checks first only so nobody fills in a form to be told at the end.
    required String birthDate,

    /// A friend's code, optional. A valid one pays both sides — the amounts
    /// come from the server and are shown beside the field, never assumed.
    String? referralCode,
  });

  /// Answers, once, which half of the map this account is listed under.
  ///
  /// Separate from [updateProfile] because it is not a profile field. The
  /// server refuses a second call, and this exists so the app can ask an
  /// account that predates the question rather than guessing on its behalf.
  Future<AppUser> setGender(Gender gender);

  Future<AppUser?> currentUser();

  Future<AppUser> updateProfile({
    required String fullName,
    required String username,
    String? bio,
  });

  /// Permanent, and required by both stores to be reachable from inside the
  /// app. The caller must have re-proven ownership first.
  /// Deletes the account — after proving, freshly, that the person asking
  /// owns the identity behind it. The provider sheet opens again, the token
  /// it returns rides with the request, and the server compares subjects.
  /// Cancelling the sheet deletes nothing.
  Future<void> deleteAccount(AuthProvider provider);

  Future<void> signOut();
}

/// Stand-in used until the backend is reachable. The Google step is **real**;
/// only the account record is simulated, so the flow you test is the flow that
/// ships — including the uniqueness rules.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository(
    this._tokenStore,
    this._google,
    this._apple,
    this._avatars,
    this._prefs,
  );

  final SecureTokenStore _tokenStore;
  final GoogleAuthService _google;
  final AppleAuthService _apple;
  final AvatarEncoder _avatars;
  final AppPreferences _prefs;

  static const _accessToken = 'mock_access_token';
  static const _refreshToken = 'mock_refresh_token';

  @override
  Future<SignInOutcome> signIn(AuthProvider provider) async {
    final pending = switch (provider) {
      AuthProvider.google => await _google.signIn(),
      AuthProvider.apple => await _apple.signIn(),
      // Email is not wired yet; it follows the same two-step shape.
      _ => throw const AppException(code: AppErrorCodes.signInFailed),
    };

    // Returning user: the account already exists, skip registration.
    if (_prefs.registeredEmail == pending.email) {
      await _tokenStore.save(
        accessToken: _accessToken,
        refreshToken: _refreshToken,
      );
      return SignedIn(
        AuthSession(
          user: _buildUser(),
          accessToken: _accessToken,
          refreshToken: _refreshToken,
        ),
      );
    }

    final avatar = await _avatars.encodeFromUrl(pending.photoUrl);
    return RegistrationRequired(pending.copyWith(avatarBase64: avatar));
  }

  @override
  Future<AuthSession> completeRegistration({
    required PendingRegistration pending,
    String? avatarOverride,
    required String fullName,
    required String username,
    required String phoneNumber,
    required Gender gender,
    required String birthDate,
    String? referralCode,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));

    // One phone number, one account. The database enforces this for real; the
    // mock enforces it too so the rule is visible during testing.
    if (_prefs.takenPhones.contains(phoneNumber)) {
      throw const AppException(
        code: AppErrorCodes.phoneAlreadyRegistered,
        statusCode: 409,
      );
    }
    if (_prefs.takenUsernames.contains(username)) {
      throw const AppException(
        code: AppErrorCodes.usernameTaken,
        statusCode: 409,
      );
    }

    // The avatar may have failed to download at sign-in; try once more rather
    // than shipping an account with no picture.
    // A photo chosen on the registration screen beats the provider's; the
    // provider's beats a URL fetch; nothing at all is also an answer.
    final avatar = avatarOverride ??
        pending.avatarBase64 ??
        await _avatars.encodeFromUrl(pending.photoUrl);

    await _prefs.setRegistration(email: pending.email, phone: phoneNumber);
    await _prefs.setProfile(
      displayName: fullName,
      username: username,
      avatarBase64: avatar,
      avatarUrl: pending.photoUrl,
    );
    await _prefs.claim(username: username, phone: phoneNumber);
    await _tokenStore.save(
      accessToken: _accessToken,
      refreshToken: _refreshToken,
    );

    return AuthSession(
      user: _buildUser(),
      accessToken: _accessToken,
      refreshToken: _refreshToken,
    );
  }

  @override
  Future<AppUser> updateProfile({
    required String fullName,
    required String username,
    String? bio,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final current = _prefs.profileUsername;
    if (username != current && _prefs.takenUsernames.contains(username)) {
      throw const AppException(
        code: AppErrorCodes.usernameTaken,
        statusCode: 409,
      );
    }
    if (current != null && current != username) {
      await _prefs.release(username: current);
    }
    await _prefs.setProfile(displayName: fullName, username: username);
    await _prefs.claim(username: username, phone: _prefs.registeredPhone ?? '');
    return _buildUser();
  }

  @override
  Future<void> deleteAccount(AuthProvider provider) async {
    // The mock verifies for real: the Google step is genuine here too.
    await (provider == AuthProvider.apple ? _apple.signIn() : _google.signIn());
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await _prefs.release(
      username: _prefs.profileUsername,
      phone: _prefs.registeredPhone,
    );
    await _prefs.clearRegistration();
    await _tokenStore.clear();
    // Revoke the grant as well, so the next sign-in starts from a clean slate.
    await _google.disconnect();
  }

  /// Kept in memory rather than in preferences: the mock exists to exercise
  /// screens, and an answer that survives a restart would make the question
  /// impossible to look at twice.
  Gender? _gender;

  @override
  Future<AppUser> setGender(Gender gender) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (_gender != null) {
      throw const AppException(
        code: AppErrorCodes.genderAlreadySet,
        statusCode: 409,
      );
    }
    _gender = gender;
    return _buildUser();
  }

  AppUser _buildUser() {
    final email = _prefs.registeredEmail ?? '';
    final username =
        _prefs.profileUsername ??
        (email.isEmpty ? 'user' : email.split('@').first.toLowerCase());
    return AppUser(
      id: 'me',
      username: username,
      displayName: _prefs.profileDisplayName ?? username,
      friendCode: _friendCodeFor(username),
      email: email,
      phoneNumber: _prefs.registeredPhone,
      avatar: _avatarMedia(),
      gender: _gender,
    );
  }

  /// Whichever avatar the account currently has: the bytes the user cropped,
  /// or the provider photo captured at sign-up.
  Media? _avatarMedia() {
    final bytes = _prefs.profileAvatarBase64;
    if (bytes != null) return Media.bytes(bytes, type: MediaType.avatar);
    final url = _prefs.profileAvatarUrl;
    if (url != null) return Media.url(url, type: MediaType.avatar);
    return null;
  }

  /// Public, stable, easy to type, and not the database id.
  static String _friendCodeFor(String handle) {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    var hash = 0;
    for (final unit in utf8.encode(handle)) {
      hash = (hash * 31 + unit) & 0x7FFFFFFF;
    }
    final suffix = List.generate(4, (i) {
      final shifted = hash >> (i * 5);
      return alphabet[shifted % alphabet.length];
    }).join();
    final prefix = handle.length > 6 ? handle.substring(0, 6) : handle;
    return '${prefix.toUpperCase()}-$suffix';
  }

  @override
  Future<AppUser?> currentUser() async {
    final token = await _tokenStore.readAccessToken();
    if (token == null || token.isEmpty) return null;
    if (_prefs.registeredEmail == null) return null;
    return _buildUser();
  }

  @override
  Future<void> signOut() async {
    await _tokenStore.clear();
    await _google.signOut();
  }
}

/// Real implementation against `/api/v1/auth`. Wired in once the API host is
/// live; the surface is identical so nothing above this layer changes.
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(
    this._dio,
    this._tokenStore,
    this._google,
    this._apple,
    this._avatars,
  );

  final Dio _dio;
  final SecureTokenStore _tokenStore;
  final GoogleAuthService _google;
  final AppleAuthService _apple;
  final AvatarEncoder _avatars;

  @override
  Future<SignInOutcome> signIn(AuthProvider provider) async {
    final pending = switch (provider) {
      AuthProvider.google => await _google.signIn(),
      AuthProvider.apple => await _apple.signIn(),
      _ => throw const AppException(code: AppErrorCodes.signInFailed),
    };

    try {
      // `/auth/google` or `/auth/apple` — the provider names the endpoint, so
      // adding a third one later changes nothing here.
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/${pending.provider}',
        data: {'idToken': pending.idToken},
      );
      return SignedIn(await _storeSession(response.data!));
    } catch (e) {
      final error = DioClient.mapError(e);
      // The backend recognised the identity but has no account for it yet.
      if (error.code == AppErrorCodes.registrationRequired) {
        final avatar = await _avatars.encodeFromUrl(pending.photoUrl);
        return RegistrationRequired(pending.copyWith(avatarBase64: avatar));
      }
      throw error;
    }
  }

  @override
  Future<AuthSession> completeRegistration({
    required PendingRegistration pending,
    String? avatarOverride,
    required String fullName,
    required String username,
    required String phoneNumber,
    required Gender gender,
    required String birthDate,
    String? referralCode,
  }) async {
    final avatar =
        pending.avatarBase64 ?? await _avatars.encodeFromUrl(pending.photoUrl);
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: {
          'idToken': pending.idToken,
          // Which token this is. Without it the server would check an Apple
          // token against Google's keys and refuse a perfectly good sign-in.
          'provider': pending.provider,
          'displayName': fullName,
          'username': username,
          'phoneNumber': phoneNumber,
          'avatarBase64': avatar,
          'gender': gender.wireValue,
          'birthDate': birthDate,
          // Absent unless filled: an empty string would look like a code and
          // be refused as one.
          if (referralCode != null && referralCode.trim().isNotEmpty)
            'referralCode': referralCode.trim(),
        },
      );
      // Awaited so a failure inside the store still lands in this catch and
      // comes out as an AppException rather than a raw Dio error.
      return await _storeSession(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<AppUser> setGender(Gender gender) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/users/me/gender',
        data: {'gender': gender.wireValue},
      );
      return AppUser.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<AppUser> updateProfile({
    required String fullName,
    required String username,
    String? bio,
  }) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        '/users/me',
        data: {
          'displayName': fullName,
          'username': username,
          // Omitted rather than nulled when the caller has nothing to say:
          // null on the wire means "leave it", and sending it unasked would
          // let one screen quietly clear what another screen wrote.
          if (bio != null) 'bio': bio,
        },
      );
      return AppUser.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<void> deleteAccount(AuthProvider provider) async {
    // The fresh proof, before anything irreversible. If the sheet is
    // cancelled this throws and the account is untouched — which is the
    // point: the button says "verify", and cancelling a verification is
    // declining it.
    final pending = switch (provider) {
      AuthProvider.apple => await _apple.signIn(),
      _ => await _google.signIn(),
    };

    try {
      await _dio.delete<void>(
        '/users/me',
        data: {'idToken': pending.idToken, 'provider': pending.provider},
      );
    } catch (e) {
      throw DioClient.mapError(e);
    }

    // Cleared only after the server said yes: a refused deletion must leave
    // a working session behind it.
    await _tokenStore.clear();
    await _google.disconnect();
  }

  Future<AuthSession> _storeSession(Map<String, dynamic> data) async {
    final session = AuthSession(
      user: AppUser.fromJson(data['user'] as Map<String, dynamic>),
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
    );
    await _tokenStore.save(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
    return session;
  }

  @override
  Future<AppUser?> currentUser() async {
    final token = await _tokenStore.readAccessToken();
    if (token == null || token.isEmpty) return null;
    try {
      final response = await _dio.get<Map<String, dynamic>>('/users/me');
      return AppUser.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _dio.post<void>('/auth/logout');
    } catch (_) {
      // A failed server-side revoke must not trap the user in a session.
    } finally {
      await _tokenStore.clear();
      await _google.signOut();
    }
  }
}

final secureTokenStoreProvider = Provider<SecureTokenStore>(
  (ref) => SecureTokenStore.standard(),
);

final dioClientProvider = Provider<DioClient>((ref) {
  final tokenStore = ref.watch(secureTokenStoreProvider);

  // A 15-minute access token will expire mid-session. Rather than bouncing the
  // user to the sign-in screen, one 401 triggers a refresh and the original
  // request is replayed.
  return DioClient(
    tokenStore: tokenStore,
    onRefresh: () async {
      final refreshToken = await tokenStore.readRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) return false;
      try {
        // A bare client: the interceptor that calls this would recurse.
        final response = await Dio(
          BaseOptions(baseUrl: AppConfig.apiUrl),
        ).post<Map<String, dynamic>>(
          '/auth/refresh',
          data: {'refreshToken': refreshToken},
        );
        await tokenStore.save(
          accessToken: response.data!['accessToken'] as String,
          refreshToken: response.data!['refreshToken'] as String,
        );
        return true;
      } catch (_) {
        // The refresh token is spent or revoked; the session is over.
        await tokenStore.clear();
        return false;
      }
    },
  );
});

final avatarEncoderProvider = Provider<AvatarEncoder>(
  (ref) => AvatarEncoder(Dio()),
);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final tokenStore = ref.watch(secureTokenStoreProvider);
  final google = ref.watch(googleAuthServiceProvider);
  final apple = ref.watch(appleAuthServiceProvider);
  final avatars = ref.watch(avatarEncoderProvider);

  if (!AppConfig.useLiveAuth) {
    return MockAuthRepository(
      tokenStore,
      google,
      apple,
      avatars,
      ref.watch(appPreferencesProvider),
    );
  }
  return ApiAuthRepository(
    ref.watch(dioClientProvider).dio,
    tokenStore,
    google,
    apple,
    avatars,
  );
});
