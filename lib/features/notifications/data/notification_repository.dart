import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/networking/dio_client.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/app_notification.dart';

abstract interface class NotificationRepository {
  Future<NotificationPage> list({String? cursor});

  /// Just the number, for the bell. Cheaper than a page of rows and avatars
  /// on screens that only want the badge.
  Future<int> unreadCount();

  Future<void> markAllRead();

  /// Registers this device for push.
  ///
  /// [language] is what the banner will be written in. The server draws no
  /// text of its own anywhere else; a push banner is the exception, because
  /// the operating system draws it and can only draw what it was sent.
  Future<void> registerDevice(String token, {required String language});

  /// Forgets it, so the next person to hold this phone does not receive the
  /// last person's notifications.
  Future<void> forgetDevice(String token);
}

class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository(this._dio);

  final Dio _dio;

  @override
  Future<NotificationPage> list({String? cursor}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/notifications',
        queryParameters: {if (cursor != null) 'cursor': cursor},
      );
      return NotificationPage.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<int> unreadCount() async {
    try {
      final response = await _dio.get<dynamic>('/notifications/unread-count');
      final data = response.data;
      return data is int ? data : int.tryParse('$data') ?? 0;
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<void> markAllRead() async {
    try {
      await _dio.post<void>('/notifications/read');
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<void> registerDevice(String token, {required String language}) async {
    try {
      await _dio.post<void>(
        '/devices',
        data: {
          'token': token,
          'platform': !kIsWeb && Platform.isIOS ? 'IOS' : 'ANDROID',
          'language': language,
        },
      );
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<void> forgetDevice(String token) async {
    try {
      await _dio.delete<void>('/devices/$token');
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }
}

/// Fixtures, for running the app without a backend.
class MockNotificationRepository implements NotificationRepository {
  @override
  Future<NotificationPage> list({String? cursor}) async =>
      const NotificationPage(items: []);

  @override
  Future<int> unreadCount() async => 0;

  @override
  Future<void> markAllRead() async {}

  @override
  Future<void> registerDevice(String token, {required String language}) async {}

  @override
  Future<void> forgetDevice(String token) async {}
}

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  if (!AppConfig.useLiveSocial) return MockNotificationRepository();
  return ApiNotificationRepository(ref.watch(dioClientProvider).dio);
});
