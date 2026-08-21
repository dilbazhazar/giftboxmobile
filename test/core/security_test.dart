import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The security properties that live in files rather than in behaviour.
///
/// None of these can be reached from a widget test — they are server code, a
/// web-server config, and a storage choice. All three were found wrong by
/// reading, and all three fail silently: nothing crashes, nothing logs, and
/// the app carries on looking correct. So they are read here, where a change
/// that undoes one of them stops the build.
void main() {
  String read(String path) => File(path).readAsStringSync();

  group('tokens', () {
    test('the signing algorithm is pinned', () {
      // Only a symmetric key is configured, so nothing else can validate
      // today. "Cannot" and "will not" are different guarantees, and the one
      // worth having survives somebody adding an asymmetric key later.
      expect(
        read('backend/src/Giftbox.Api/Program.cs'),
        contains('ValidAlgorithms'),
      );
    });

    test('there is no grace period on expiry', () {
      // A 15-minute token that lingers for another five is a 20-minute token.
      expect(
        read('backend/src/Giftbox.Api/Program.cs'),
        contains('ClockSkew = TimeSpan.Zero'),
      );
    });

    test('the access token carries no entitlement', () {
      // It used to carry `premium`, and nothing read it — which was the only
      // reason it was harmless. A claim is a fifteen-minute snapshot: whatever
      // started trusting it would serve premium to somebody who cancelled.
      final jwt = read(
        'backend/src/Giftbox.Infrastructure/Auth/JwtService.cs',
      );
      expect(
        jwt,
        isNot(contains('Claim("premium"')),
        reason: 'entitlement is read from the database, never from a token',
      );
    });

    test('the refresh token is stored as a hash, never as itself', () {
      final jwt = read(
        'backend/src/Giftbox.Infrastructure/Auth/JwtService.cs',
      );
      expect(jwt, contains('RandomNumberGenerator.GetBytes'));
      expect(jwt, contains('SHA256.HashData'));
    });

    test('reusing a revoked refresh token kills the whole chain', () {
      // The signal that a token was stolen is it being used twice. Revoking
      // only that one leaves whoever has the copy still holding a session.
      final auth = read(
        'backend/src/Giftbox.Application/Auth/AuthService.cs',
      );
      expect(auth, contains('RevokeChainAsync'));
    });

    test('the app keeps tokens in the keychain, not in preferences', () {
      final store = read('lib/core/storage/secure_token_store.dart');
      expect(store, contains('FlutterSecureStorage'));
      expect(store, contains('encryptedSharedPreferences: true'));
      expect(
        read('lib/core/storage/app_preferences.dart'),
        isNot(contains('refresh_token')),
        reason: 'a token in plain preferences is a token on a rooted phone',
      );
    });
  });

  group('what a socket may learn', () {
    late String hub;

    setUp(() => hub = read('backend/src/Giftbox.Api/Realtime/ChatHub.cs'));

    test('presence is answered per reader, not globally', () {
      // Online() with no argument handed every connecting client the id of
      // every live account, and an id is all /people/{id} needs to become a
      // profile — enumeration of the active user base for the price of
      // opening a socket.
      expect(
        hub,
        contains('Online(Guid forUser)'),
        reason: 'presence must be scoped to the person asking',
      );
      expect(
        hub,
        isNot(contains('IReadOnlyCollection<Guid> Online();')),
        reason: 'the unscoped overload is back',
      );
    });

    test('a presence broadcast is addressed to a circle', () {
      expect(hub, contains('_circles'));
      expect(
        hub,
        contains('circle.Contains(userId)'),
        reason: 'the broadcast is going to people who do not know them',
      );
    });
  });

  group('a suspended account', () {
    test('is stopped on every authenticated action', () {
      final program = read('backend/src/Giftbox.Api/Program.cs');
      expect(
        program,
        contains('Filters.AddService<AccountStatusFilter>()'),
        reason: 'a suspension that holds on most endpoints is not a suspension',
      );

      final filter = read(
        'backend/src/Giftbox.Api/Middleware/AccountStatusFilter.cs',
      );
      expect(filter, contains('CanSign'));
      expect(filter, contains('UserSuspended'));
    });
  });

  group('what reaches a log', () {
    test('unhandled errors say nothing about themselves', () {
      final middleware = read(
        'backend/src/Giftbox.Api/Middleware/ProblemDetailsMiddleware.cs',
      );
      // The detail argument is null for the 500 path: a stack trace in a
      // response body is a map of the server.
      expect(middleware, contains('"INTERNAL_ERROR", null'));
    });
  });
}
