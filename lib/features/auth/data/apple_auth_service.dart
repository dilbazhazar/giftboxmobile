import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../core/errors/app_exception.dart';
import '../domain/pending_registration.dart';

/// Thin wrapper over `sign_in_with_apple`, returning our own
/// [PendingRegistration] so nothing above this layer depends on the plugin.
///
/// Apple gives less than Google, and deliberately: no photo ever, and a name
/// only on the very first authorization. That costs us nothing here, because
/// registration asks the person their name rather than taking a provider's
/// word for it — and the email may be a private relay, which is the point of
/// the feature rather than a shortcoming of it.
class AppleAuthService {
  const AppleAuthService();

  /// Apple's own sheet only exists on Apple's platforms.
  static bool get isAvailable => !kIsWeb && (Platform.isIOS || Platform.isMacOS);

  /// Runs the interactive Apple flow.
  ///
  /// Returns identity only — no account is created and no token is persisted
  /// at this point. Throws [AppException] with [AppErrorCodes.signInCanceled]
  /// when the user backs out.
  Future<PendingRegistration> signIn() async {
    late final AuthorizationCredentialAppleID credential;
    try {
      credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      throw switch (e.code) {
        AuthorizationErrorCode.canceled => const AppException(
          code: AppErrorCodes.signInCanceled,
        ),
        // "Not handled" and "unknown" here almost always mean the capability
        // is missing from the App ID or the entitlement, which otherwise
        // fails much later and much less clearly.
        AuthorizationErrorCode.notHandled ||
        AuthorizationErrorCode.notInteractive ||
        AuthorizationErrorCode.invalidResponse => AppException(
          code: AppErrorCodes.signInConfiguration,
          message: e.message,
        ),
        _ => AppException(code: AppErrorCodes.signInFailed, message: e.message),
      };
    } on SignInWithAppleNotSupportedException {
      throw const AppException(code: AppErrorCodes.signInConfiguration);
    }

    final idToken = credential.identityToken;
    if (idToken == null || idToken.isEmpty) {
      throw const AppException(code: AppErrorCodes.signInConfiguration);
    }

    // Apple hands the name over exactly once, on first authorization, and
    // never again. It is passed along as a suggestion for the registration
    // form; the server never sees it and never trusts it.
    final given = credential.givenName?.trim() ?? '';
    final family = credential.familyName?.trim() ?? '';
    final name = [given, family].where((p) => p.isNotEmpty).join(' ');

    return PendingRegistration(
      provider: 'apple',
      idToken: idToken,
      // The address is inside the signed token too; the server reads it from
      // there rather than from anything the client says.
      email: credential.email ?? '',
      displayName: name.isEmpty ? null : name,
      photoUrl: null,
    );
  }
}

final appleAuthServiceProvider = Provider<AppleAuthService>(
  (ref) => const AppleAuthService(),
);
