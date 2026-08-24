import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../data/auth_repository.dart';
import '../data/google_auth_service.dart';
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
  AuthController(this._repository, this._google) : super(const AuthState()) {
    _restore();
  }

  final AuthRepository _repository;
  final GoogleAuthService _google;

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
  }) async {
    final pending = state.pending;
    if (pending == null) return;

    state = AuthState(status: AuthStatus.registering, pending: pending);
    try {
      final session = await _repository.completeRegistration(
        pending: pending,
        fullName: fullName,
        username: username,
        phoneNumber: phoneNumber,
        gender: gender,
      );
      state = AuthState(status: AuthStatus.authenticated, user: session.user);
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
  /// expect it to be deliberate. Ownership is re-proven with the provider
  /// immediately before the record is destroyed.
  Future<void> deleteAccount() async {
    final email = state.user?.email;

    final reauthenticated = await _google.signIn();
    if (email != null && reauthenticated.email != email) {
      throw const AppException(code: AppErrorCodes.reauthenticationFailed);
    }

    await _repository.deleteAccount();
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
  (ref) => AuthController(
    ref.watch(authRepositoryProvider),
    ref.watch(googleAuthServiceProvider),
  ),
);

/// The signed-in user, or `null` when there is no session.
final currentUserProvider = Provider<AppUser?>(
  (ref) => ref.watch(authControllerProvider).user,
);
