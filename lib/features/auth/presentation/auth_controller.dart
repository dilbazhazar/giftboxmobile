import 'dart:convert';
import '../../profile/data/avatar_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../data/auth_repository.dart';
import '../domain/app_user.dart';
import '../domain/gender.dart';
import '../domain/pending_registration.dart';

enum AuthStatus {
  unknown,
  unauthenticated,
  authenticating,

  /// Identity proven, account not created yet. Leaving this state without
  /// completing registration must leave nothing behind.
  pendingRegistration,

  registering,
  authenticated,
}

@immutable
class AuthState {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.pending,
    this.error,
    this.pendingProvider,
  });

  final AuthStatus status;
  final AppUser? user;

  /// Held in memory only — never written to disk.
  final PendingRegistration? pending;

  final AppException? error;

  /// Which button is currently spinning.
  final AuthProvider? pendingProvider;

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isResolved => status != AuthStatus.unknown;
  bool get needsRegistration =>
      status == AuthStatus.pendingRegistration ||
      status == AuthStatus.registering;
}

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._ref, this._repository) : super(const AuthState()) {
    _restore();
  }

  final Ref _ref;
  final AuthRepository _repository;

  Future<void> _restore() async {
    try {
      final user = await _repository.currentUser();
      state = user == null
          ? const AuthState(status: AuthStatus.unauthenticated)
          : AuthState(status: AuthStatus.authenticated, user: user);
    } catch (_) {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<void> signIn(AuthProvider provider) async {
    state = AuthState(
      status: AuthStatus.authenticating,
      pendingProvider: provider,
    );
    try {
      final outcome = await _repository.signIn(provider);
      state = switch (outcome) {
        SignedIn(:final session) => AuthState(
          status: AuthStatus.authenticated,
          user: session.user,
        ),
        RegistrationRequired(:final pending) => AuthState(
          status: AuthStatus.pendingRegistration,
          pending: pending,
        ),
      };
    } on AppException catch (e) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        // Backing out of the Google sheet is a choice, not a failure.
        error: e.code == AppErrorCodes.signInCanceled ? null : e,
      );
    } catch (_) {
      state = const AuthState(
        status: AuthStatus.unauthenticated,
        error: AppException.unknown,
      );
    }
  }

  /// The single call that creates the account.
  Future<void> completeRegistration({
    required String fullName,
    required String username,
    required String phoneNumber,
    required Gender gender,
    required String birthDate,
    String? referralCode,
    String? avatarBase64,
  }) async {
    final pending = state.pending;
    if (pending == null) return;

    state = AuthState(status: AuthStatus.registering, pending: pending);
    try {
      final session = await _repository.completeRegistration(
        pending: pending,
        avatarOverride: avatarBase64,
        fullName: fullName,
        username: username,
        phoneNumber: phoneNumber,
        gender: gender,
        birthDate: birthDate,
        referralCode: referralCode,
      );
      state = AuthState(status: AuthStatus.authenticated, user: session.user);

      // The photo travels after the account. Registration itself only
      // records the provider's URL — the server was quietly dropping the
      // encoded photo, so a hand-picked one vanished and an Apple account,
      // which has no URL at all, ended up with initials. Uploading it here,
      // through the same pipeline the profile screen uses, is the first
      // moment there is an account for the photo to belong to.
      //
      // And never fatally: the person is signed up. A photo that failed to
      // stick can be set again from the profile; a registration undone by
      // its own decoration cannot.
      final avatar = avatarBase64 ?? pending.avatarBase64;
      if (avatar != null) {
        try {
          await _ref
              .read(avatarRepositoryProvider)
              .update(base64Decode(avatar));
          await refreshUser();
        } catch (e) {
          debugPrint('registration avatar upload failed: $e');
        }
      }
    } on AppException catch (e) {
      state = AuthState(
        status: AuthStatus.pendingRegistration,
        pending: pending,
        error: e,
      );
    } catch (_) {
      state = AuthState(
        status: AuthStatus.pendingRegistration,
        pending: pending,
        error: AppException.unknown,
      );
    }
  }

  /// Answers the question an older account never got asked.
  ///
  /// Rethrows rather than parking the failure in [state]. Everything else here
  /// is a background concern the shell can render around; this one has a
  /// screen in front of it that has to stay put and say what went wrong, and a
  /// state field would be read by the router as "answered" a frame too early.
  Future<void> setGender(Gender gender) async {
    final user = await _repository.setGender(gender);
    state = AuthState(status: AuthStatus.authenticated, user: user);
  }

  /// Abandoning registration. The pending identity is dropped and no account
  /// is left behind — the user is simply not registered.
  Future<void> cancelRegistration() async {
    state = const AuthState(status: AuthStatus.unauthenticated);
    await _repository.signOut();
  }

  /// Re-reads the account after something outside this controller changed it
  /// (the avatar, for instance), so every screen sees the new value at once.
  Future<void> refreshUser() async {
    final user = await _repository.currentUser();
    if (!mounted || user == null) return;
    state = AuthState(status: AuthStatus.authenticated, user: user);
  }

  Future<void> updateProfile({
    required String fullName,
    required String username,
    String? bio,
  }) async {
    final user = await _repository.updateProfile(
      fullName: fullName,
      username: username,
      bio: bio,
    );
    state = AuthState(status: AuthStatus.authenticated, user: user);
  }

  /// Both stores require account deletion to be reachable in-app, and both
  /// expect it to be deliberate. The deliberation is the confirmation dialog;
  /// the authority is the session token the request carries, which the server
  /// verifies before destroying anything.
  ///
  /// It used to re-run Google sign-in first and compare the returned email.
  /// That was removed because it was worse than useless. It proved nothing —
  /// the check ran on the client, the server never saw its result, and a
  /// modified client skipped it; on the same device the provider returns the
  /// signed-in account silently, with no credential prompt. And it made
  /// deletion **impossible** for anybody who signed in with Apple: there is no
  /// Google session to return, and an Apple relay address can never equal the
  /// stored one. Apple's own reviewers sign in with Apple, and deletion being
  /// reachable is their rule 5.1.1(v).
  Future<void> deleteAccount() async {
    // The account remembers which door it came through; deletion reopens the
    // same one and asks the provider to say, freshly, that this person is
    // that person. The state is cleared only after the server agreed — a
    // cancelled or refused verification leaves the session standing.
    final provider = state.user?.provider == 'APPLE'
        ? AuthProvider.apple
        : AuthProvider.google;
    await _repository.deleteAccount(provider);
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  Future<void> signOut() async {
    await _repository.signOut();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void clearError() => state = AuthState(
    status: state.status,
    user: state.user,
    pending: state.pending,
  );
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(ref, ref.watch(authRepositoryProvider)),
);

/// The signed-in user, or `null` when there is no session.
final currentUserProvider = Provider<AppUser?>(
  (ref) => ref.watch(authControllerProvider).user,
);
