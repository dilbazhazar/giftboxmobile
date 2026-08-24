import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/networking/dio_client.dart';
import '../../auth/data/auth_repository.dart';

/// What is being reported.
enum ReportTarget {
  giftbox('GIFTBOX'),
  user('USER'),
  message('MESSAGE'),
  post('POST');

  const ReportTarget(this.wireValue);

  final String wireValue;
}

/// Why.
///
/// A reason is required rather than optional: "this is wrong" without saying
/// how is close to unactionable, and the reason is what decides how quickly a
/// report needs looking at.
enum ReportReason {
  spam('SPAM'),
  nudity('NUDITY'),
  harassment('HARASSMENT'),
  violence('VIOLENCE'),
  hate('HATE'),
  selfHarm('SELF_HARM'),
  illegal('ILLEGAL'),

  /// Registered as one gender and plainly presenting as the other.
  ///
  /// Discover deals people the half of the map they are not in, so the answer
  /// given at registration decides who sees somebody. It cannot be edited,
  /// which removes the casual version of this and leaves the deliberate one —
  /// and this is the only lever the people on the receiving end have.
  misleadingGender('MISLEADING_GENDER'),

  /// Someone else's work, posted as though it were theirs.
  copyright('COPYRIGHT'),

  other('OTHER');

  const ReportReason(this.wireValue);

  final String wireValue;
}

abstract interface class ReportRepository {
  Future<void> submit({
    required ReportTarget target,
    required String targetId,
    required ReportReason reason,
    String? note,
  });
}

class MockReportRepository implements ReportRepository {
  @override
  Future<void> submit({
    required ReportTarget target,
    required String targetId,
    required ReportReason reason,
    String? note,
  }) => Future<void>.delayed(const Duration(milliseconds: 400));
}

class ApiReportRepository implements ReportRepository {
  ApiReportRepository(this._dio);

  final Dio _dio;

  @override
  Future<void> submit({
    required ReportTarget target,
    required String targetId,
    required ReportReason reason,
    String? note,
  }) async {
    try {
      await _dio.post<void>(
        '/reports',
        data: {
          'targetType': target.wireValue,
          'targetId': targetId,
          'reason': reason.wireValue,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }
}

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  if (!AppConfig.useLiveSocial) return MockReportRepository();
  return ApiReportRepository(ref.watch(dioClientProvider).dio);
});
