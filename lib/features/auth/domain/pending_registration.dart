import 'package:flutter/foundation.dart';

/// Identity proven by a provider but **not yet a Giftbox account**.
///
/// This is held in memory only. Nothing is written to the token store, no
/// account exists server-side, and abandoning the completion screen leaves no
/// trace — the user simply never registered.
@immutable
class PendingRegistration {
  const PendingRegistration({
    required this.provider,
    required this.idToken,
    required this.email,
    this.displayName,
    this.photoUrl,
    this.avatarBase64,
  });

  /// `google` | `apple` — matches the backend's `/auth/{provider}` segment.
  final String provider;

  /// The provider's ID token. The backend verifies this against Google's keys
  /// before creating anything; the client never treats it as a session token.
  final String idToken;

  final String email;
  final String? displayName;
  final String? photoUrl;

  /// The provider avatar, downloaded and encoded so it can be stored with the
  /// account without depending on the provider's CDN staying reachable.
  final String? avatarBase64;

  PendingRegistration copyWith({String? avatarBase64}) => PendingRegistration(
    provider: provider,
    idToken: idToken,
    email: email,
    displayName: displayName,
    photoUrl: photoUrl,
    avatarBase64: avatarBase64 ?? this.avatarBase64,
  );
}
