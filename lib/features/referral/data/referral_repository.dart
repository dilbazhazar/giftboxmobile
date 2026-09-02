import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dio/dio.dart';

import '../../../core/config/app_config.dart';
import '../../../core/networking/dio_client.dart';
import '../../auth/data/auth_repository.dart';
import '../../media/domain/media.dart';

/// The campaign's numbers, as the server holds them today.
///
/// Nothing in the client knows what a referral pays — not the page, not the
/// registration hint, not a fallback constant. The amounts are a campaign
/// knob turned with an UPDATE on the server, and a number baked in here would
/// go on promising the old campaign for as long as people skip app updates,
/// which is forever.
class ReferralConfig {
  const ReferralConfig({
    required this.referrerReward,
    required this.inviteeReward,
    required this.maxUses,
  });

  /// Paid to the person whose code was used.
  final int referrerReward;

  /// Paid to the person who typed it in at registration.
  final int inviteeReward;

  /// How many sign-ups one person's code can pay for.
  final int maxUses;

  /// The headline: everything one person can earn from their code.
  int get referrerTotal => referrerReward * maxUses;

  factory ReferralConfig.fromJson(Map<String, dynamic> json) => ReferralConfig(
    referrerReward: json['referrerReward'] as int? ?? 0,
    inviteeReward: json['inviteeReward'] as int? ?? 0,
    maxUses: json['maxUses'] as int? ?? 0,
  );
}

/// One person who joined on the reader's code.
class ReferralInvitee {
  const ReferralInvitee({
    required this.id,
    required this.displayName,
    required this.joinedAt,
    this.avatar,
  });

  final String id;
  final String displayName;
  final DateTime joinedAt;
  final Media? avatar;

  factory ReferralInvitee.fromJson(Map<String, dynamic> json) =>
      ReferralInvitee(
        id: json['id'] as String,
        displayName: json['displayName'] as String? ?? '',
        joinedAt: DateTime.parse(json['joinedAt'] as String).toLocal(),
        avatar: json['avatar'] == null
            ? null
            : Media.fromJson(json['avatar'] as Map<String, dynamic>),
      );
}

/// The reader's own referral page: code, progress, and who came.
class ReferralMine {
  const ReferralMine({
    required this.code,
    required this.used,
    required this.config,
    required this.invitees,
  });

  final String code;
  final int used;
  final ReferralConfig config;

  /// The people filling the slots, oldest first, with faces.
  final List<ReferralInvitee> invitees;

  int get remaining => (config.maxUses - used).clamp(0, config.maxUses);

  factory ReferralMine.fromJson(Map<String, dynamic> json) => ReferralMine(
    code: json['code'] as String? ?? '',
    used: json['used'] as int? ?? 0,
    config: ReferralConfig(
      referrerReward: json['referrerReward'] as int? ?? 0,
      inviteeReward: json['inviteeReward'] as int? ?? 0,
      maxUses: json['maxUses'] as int? ?? 0,
    ),
    invitees: (json['invitees'] as List<dynamic>? ?? const [])
        .map((e) => ReferralInvitee.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

abstract class ReferralRepository {
  /// Anonymous: the registration screen shows it before a session exists.
  Future<ReferralConfig> config();

  Future<ReferralMine> mine();
}

class ApiReferralRepository implements ReferralRepository {
  ApiReferralRepository(this._dio);

  final Dio _dio;

  @override
  Future<ReferralConfig> config() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/referrals/config',
      );
      return ReferralConfig.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<ReferralMine> mine() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/referrals/mine',
      );
      return ReferralMine.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }
}

/// Fixtures, for running the app without a backend.
class MockReferralRepository implements ReferralRepository {
  static const _config = ReferralConfig(
    referrerReward: 300,
    inviteeReward: 300,
    maxUses: 5,
  );

  @override
  Future<ReferralConfig> config() async => _config;

  @override
  Future<ReferralMine> mine() async => const ReferralMine(
    code: 'MOCK-CODE',
    used: 2,
    config: _config,
    invitees: [],
  );
}

final referralRepositoryProvider = Provider<ReferralRepository>((ref) {
  if (!AppConfig.useLiveSocial) return MockReferralRepository();
  return ApiReferralRepository(ref.watch(dioClientProvider).dio);
});

/// The campaign, for the registration hint. Cached for the session: the
/// numbers change rarely and the screen must not flicker over them.
final referralConfigProvider = FutureProvider<ReferralConfig>(
  (ref) => ref.watch(referralRepositoryProvider).config(),
);

/// The reader's own page. autoDispose: opening it asks again, so a friend who
/// just joined is there when the page is.
final referralMineProvider = FutureProvider.autoDispose<ReferralMine>(
  (ref) => ref.watch(referralRepositoryProvider).mine(),
);
