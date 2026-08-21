import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/networking/dio_client.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/storage/app_preferences.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/message_policy.dart';

abstract interface class MessagePolicyRepository {
  Future<MessagePolicy> load();
  Future<void> save(MessagePolicy policy);
}

class MockMessagePolicyRepository implements MessagePolicyRepository {
  MockMessagePolicyRepository(this._prefs);

  final AppPreferences _prefs;

  @override
  Future<MessagePolicy> load() async =>
      MessagePolicy.fromWire(_prefs.messagePolicy);

  @override
  Future<void> save(MessagePolicy policy) =>
      _prefs.setMessagePolicy(policy.wireValue);
}

class ApiMessagePolicyRepository implements MessagePolicyRepository {
  ApiMessagePolicyRepository(this._dio);

  final Dio _dio;

  @override
  Future<MessagePolicy> load() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/users/me/message-preferences',
      );
      return MessagePolicy.fromWire(response.data?['policy'] as String?);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<void> save(MessagePolicy policy) async {
    try {
      await _dio.put<void>(
        '/users/me/message-preferences',
        data: {'policy': policy.wireValue},
      );
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }
}

final messagePolicyRepositoryProvider = Provider<MessagePolicyRepository>((
  ref,
) {
  if (!AppConfig.useLiveSocial) {
    return MockMessagePolicyRepository(ref.watch(appPreferencesProvider));
  }
  return ApiMessagePolicyRepository(ref.watch(dioClientProvider).dio);
});

/// The recipient's own setting. Changing it is optimistic — the switch should
/// move the instant it is tapped — and rolls back if the save fails.
class MessagePolicyController extends StateNotifier<MessagePolicy> {
  MessagePolicyController(this._repository) : super(MessagePolicy.everyone) {
    _restore();
  }

  final MessagePolicyRepository _repository;

  Future<void> _restore() async {
    try {
      final policy = await _repository.load();
      if (mounted) state = policy;
    } catch (_) {
      // Falls back to the permissive default, which is what a new account has.
    }
  }

  Future<void> set(MessagePolicy policy) async {
    if (state == policy) return;
    final previous = state;
    state = policy;
    try {
      await _repository.save(policy);
    } catch (e) {
      if (mounted) state = previous;
      rethrow;
    }
  }
}

final messagePolicyProvider =
    StateNotifierProvider<MessagePolicyController, MessagePolicy>(
      (ref) =>
          MessagePolicyController(ref.watch(messagePolicyRepositoryProvider)),
    );
