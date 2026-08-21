import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/networking/dio_client.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';

/// Turning the online indicator on and off.
///
/// A single boolean, so it gets a single call rather than a slot in a general
/// preferences object — the moment two settings share an endpoint, saving one
/// starts overwriting the other.
abstract interface class PresenceRepository {
  Future<bool> save({required bool shares});
}

class MockPresenceRepository implements PresenceRepository {
  @override
  Future<bool> save({required bool shares}) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return shares;
  }
}

class ApiPresenceRepository implements PresenceRepository {
  ApiPresenceRepository(this._dio);

  final Dio _dio;

  @override
  Future<bool> save({required bool shares}) async {
    try {
      final response = await _dio.put<Map<String, dynamic>>(
        '/users/me/presence',
        data: {'sharesPresence': shares},
      );
      return response.data?['sharesPresence'] as bool? ?? shares;
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }
}

final presenceRepositoryProvider = Provider<PresenceRepository>((ref) {
  if (!AppConfig.useLiveSocial) return MockPresenceRepository();
  return ApiPresenceRepository(ref.watch(dioClientProvider).dio);
});

/// The switch's state.
///
/// Optimistic, because a toggle that waits before moving feels broken; it goes
/// back if the server refuses, and the account is re-read afterwards so the
/// rest of the app agrees with what the switch says.
class PresenceController extends StateNotifier<bool> {
  PresenceController(this._ref, super.initial);

  final Ref _ref;

  Future<void> set({required bool shares}) async {
    if (state == shares) return;

    final previous = state;
    state = shares;

    try {
      await _ref.read(presenceRepositoryProvider).save(shares: shares);
      await _ref.read(authControllerProvider.notifier).refreshUser();
    } catch (_) {
      if (mounted) state = previous;
      rethrow;
    }
  }
}

final presenceProvider = StateNotifierProvider<PresenceController, bool>(
  (ref) => PresenceController(
    ref,
    ref.watch(currentUserProvider)?.sharesPresence ?? true,
  ),
);
