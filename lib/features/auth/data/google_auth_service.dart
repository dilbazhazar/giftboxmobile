import 'dart:convert';
import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/pending_registration.dart';

/// Thin wrapper over `google_sign_in`, returning our own [PendingRegistration]
/// so nothing above this layer depends on the plugin's types.
class GoogleAuthService {
  GoogleAuthService();

  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(
      // iOS resolves its own client id; Android needs none, but both need the
      // server client id so the returned ID token is minted for our backend.
      clientId: !kIsWeb && Platform.isIOS ? AppConfig.googleIosClientId : null,
      serverClientId: AppConfig.googleServerClientId,
    );
    _initialized = true;
  }

  /// Runs the interactive Google flow.
  ///
  /// Returns identity only — no account is created and no token is persisted
  /// at this point. Throws [AppException] with [AppErrorCodes.signInCanceled]
  /// when the user backs out.
  Future<PendingRegistration> signIn() async {
    await _ensureInitialized();

    late final GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (e) {
      throw switch (e.code) {
        GoogleSignInExceptionCode.canceled ||
        GoogleSignInExceptionCode.interrupted => const AppException(
          code: AppErrorCodes.signInCanceled,
        ),
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError => AppException(
          code: AppErrorCodes.signInConfiguration,
          message: e.description,
        ),
        _ => AppException(
          code: AppErrorCodes.signInFailed,
          message: e.description,
        ),
      };
    }

    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      // Almost always a mismatched server client id, which otherwise fails
      // silently much later, at the backend.
      throw const AppException(code: AppErrorCodes.signInConfiguration);
    }

    return PendingRegistration(
      provider: 'google',
      idToken: idToken,
      email: account.email,
      displayName: account.displayName,
      photoUrl: account.photoUrl,
    );
  }

  Future<void> signOut() async {
    if (!_initialized) {
      return;
    }
    await GoogleSignIn.instance.signOut();
  }

  /// Revokes the grant entirely, so the account picker appears again next time.
  Future<void> disconnect() async {
    if (!_initialized) {
      return;
    }
    try {
      await GoogleSignIn.instance.disconnect();
    } catch (_) {
      // Nothing to revoke, or already revoked.
    }
  }
}

/// Fetches the provider avatar and encodes it for storage.
///
/// Base64 keeps the avatar with the account instead of hot-linking Google's
/// CDN, which can rotate or 404. It is a stopgap: once media upload exists the
/// image belongs in object storage, not in a row.
class AvatarEncoder {
  AvatarEncoder(this._dio);

  final Dio _dio;

  /// Above this the image is dropped rather than stored — a base64 column is
  /// no place for a large file.
  static const int maxBytes = 512 * 1024;

  Future<String?> encodeFromUrl(String? url) async {
    if (url == null || url.isEmpty) return null;
    try {
      final response = await _dio.get<List<int>>(
        // Ask Google for a square 256px crop instead of the default thumbnail.
        _withSize(url, 256),
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(seconds: 10),
        ),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty || bytes.length > maxBytes) {
        return null;
      }
      return base64Encode(bytes);
    } catch (_) {
      // An avatar is not worth failing a registration over.
      return null;
    }
  }

  static String _withSize(String url, int size) {
    final marker = url.lastIndexOf('=s');
    if (marker == -1) return url;
    return '${url.substring(0, marker)}=s$size-c';
  }
}

final googleAuthServiceProvider = Provider<GoogleAuthService>(
  (ref) => GoogleAuthService(),
);
