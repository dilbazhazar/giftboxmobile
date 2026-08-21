import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/networking/dio_client.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/profile_visitor.dart';

abstract interface class VisitorsRepository {
  /// Who has been looking at the caller.
  ///
  /// Always the caller's own. There is no way to ask about somebody else and
  /// there should not be: the whole feature is that this is private to the
  /// person being looked at.
  Future<ProfileVisitors> visitors();

  /// What the caller has left of today.
  Future<Allowance> allowance();
}

class ApiVisitorsRepository implements VisitorsRepository {
  ApiVisitorsRepository(this._dio);

  final Dio _dio;

  @override
  Future<ProfileVisitors> visitors() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/users/me/visitors',
      );
      return ProfileVisitors.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<Allowance> allowance() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/users/me/allowance',
      );
      return Allowance.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }
}

/// Fixtures, for running the app without a backend.
class MockVisitorsRepository implements VisitorsRepository {
  @override
  Future<ProfileVisitors> visitors() async => ProfileVisitors.empty;

  @override
  Future<Allowance> allowance() async => Allowance(
    isPremium: false,
    friendRequestsUsed: 0,
    friendRequestsLimit: 10,
    newConversationsUsed: 0,
    newConversationsLimit: 5,
    openConversations: 0,
    openConversationsLimit: 3,
    resetsAt: DateTime.now(),
  );
}

final visitorsRepositoryProvider = Provider<VisitorsRepository>((ref) {
  if (!AppConfig.useLiveSocial) return MockVisitorsRepository();
  return ApiVisitorsRepository(ref.watch(dioClientProvider).dio);
});

/// Who has looked at the reader's profile.
///
/// autoDispose, so opening the screen asks again rather than showing whoever
/// had looked the first time it was opened this session — the whole point of
/// the number is that it changes.
final profileVisitorsProvider = FutureProvider.autoDispose<ProfileVisitors>(
  (ref) => ref.watch(visitorsRepositoryProvider).visitors(),
);

/// What is left of today. Read by the limit notices to say when it comes back.
final allowanceProvider = FutureProvider.autoDispose<Allowance>(
  (ref) => ref.watch(visitorsRepositoryProvider).allowance(),
);
