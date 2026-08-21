import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/networking/dio_client.dart';
import 'package:giftbox/core/storage/secure_token_store.dart';

/// Tokens in memory, so the test is about the interceptor and nothing else.
class _MemoryTokenStore implements SecureTokenStore {
  String? access = 'expired-token';
  String? refresh = 'refresh-1';

  @override
  Future<String?> readAccessToken() async => access;

  @override
  Future<String?> readRefreshToken() async => refresh;

  @override
  Future<void> save({
    required String accessToken,
    required String refreshToken,
  }) async {
    access = accessToken;
    refresh = refreshToken;
  }

  @override
  Future<void> clear() async {
    access = null;
    refresh = null;
  }
}

/// A server that accepts exactly one token and refuses everything else, and
/// remembers what each request arrived carrying.
class _Api extends Interceptor {
  _Api(this.accepts);

  String accepts;
  final List<String?> tokensSeen = [];

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final sent = options.headers['Authorization'] as String?;
    tokensSeen.add(sent);

    if (sent == 'Bearer $accepts') {
      return handler.resolve(
        Response(requestOptions: options, statusCode: 200, data: {'ok': true}),
      );
    }
    handler.reject(
      DioException(
        requestOptions: options,
        response: Response(requestOptions: options, statusCode: 401),
      ),
      true,
    );
  }
}

void main() {
  late _MemoryTokenStore store;
  late _Api api;
  late int refreshCalls;
  late Completer<void> letRefreshFinish;

  DioClient build({bool succeeds = true}) {
    final client = DioClient(
      tokenStore: store,
      onRefresh: () async {
        refreshCalls++;
        // Held open so a second caller can arrive mid-refresh, which is
        // exactly the situation this exists to survive.
        await letRefreshFinish.future;
        if (!succeeds) return false;
        await store.save(
          accessToken: api.accepts,
          refreshToken: 'refresh-${refreshCalls + 1}',
        );
        return true;
      },
    );
    client.dio.interceptors.add(api);
    return client;
  }

  setUp(() {
    store = _MemoryTokenStore();
    api = _Api('fresh-token');
    refreshCalls = 0;
    letRefreshFinish = Completer<void>();
  });

  test('two requests caught by one expiry cause one refresh', () async {
    final client = build();

    // The map asks for Giftboxes and friend requests together; both 401.
    final first = client.dio.get<dynamic>('/map/giftboxes');
    final second = client.dio.get<dynamic>('/friends/requests');

    // Long enough for both to have failed and both to be waiting on the
    // refresh. That is the situation being tested: coalescing only matters
    // while one is in flight, and two that arrive far apart legitimately
    // rotate twice.
    await Future<void>.delayed(const Duration(milliseconds: 30));
    letRefreshFinish.complete();
    await Future.wait([first, second]);

    // Two refreshes would send the same rotated token twice, and the server
    // reads a reused refresh token as theft — reasonably, since that is what
    // theft looks like — and revokes every session for that account,
    // including the one the first refresh had just minted.
    expect(refreshCalls, 1);
  });

  test('the replayed request carries the new token, not the dead one', () async {
    final client = build();

    final pending = client.dio.get<dynamic>('/users/me');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    letRefreshFinish.complete();
    await pending;

    // Replaying the captured options unchanged would send the expired token
    // again and read as a refresh that did not work.
    expect(api.tokensSeen, ['Bearer expired-token', 'Bearer fresh-token']);
  });

  test('a later expiry refreshes again rather than reusing the answer',
      () async {
    final client = build();

    letRefreshFinish.complete();
    await client.dio.get<dynamic>('/users/me');
    expect(refreshCalls, 1);

    // Time passes; the token minted above expires in its turn.
    api.accepts = 'fresher-token';
    letRefreshFinish = Completer<void>()..complete();

    await client.dio.get<dynamic>('/users/me');

    expect(refreshCalls, 2, reason: 'the in-flight future must not be cached');
  });

  test('a refresh that fails is not retried in a loop', () async {
    final client = build(succeeds: false);
    letRefreshFinish.complete();

    await expectLater(
      client.dio.get<dynamic>('/users/me'),
      throwsA(isA<DioException>()),
    );
    expect(refreshCalls, 1);
  });
}
