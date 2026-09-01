import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/networking/dio_client.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/daily_reward.dart';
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

  /// Where the seven-day run stands.
  Future<DailyRewards> rewards();

  /// Takes today's. The amount is decided by the server and reported back.
  Future<DailyRewardClaim> claim();

  /// Asks for a rewarded ad, before one is shown. Costs nothing.
  Future<RewardedAdTicket> startAd();

  /// Claims one that was watched through.
  Future<RewardedAdReward> claimAd(String viewId);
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

  @override
  Future<DailyRewards> rewards() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/rewards/daily');
      return DailyRewards.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<DailyRewardClaim> claim() async {
    try {
      // No body. What today is worth is the server's to decide; sending an
      // amount would be offering the client a say in it.
      final response = await _dio.post<Map<String, dynamic>>(
        '/rewards/daily/claim',
      );
      return DailyRewardClaim.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<RewardedAdTicket> startAd() async {
    try {
      final response = await _dio.post<Map<String, dynamic>>('/rewards/ad');
      return RewardedAdTicket.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<RewardedAdReward> claimAd(String viewId) async {
    try {
      // The view id and nothing else. What it is worth, and whether it is
      // still claimable, are the server's to say — an amount sent from here
      // would be an amount the client got to choose.
      final response = await _dio.post<Map<String, dynamic>>(
        '/rewards/ad/$viewId/claim',
      );
      return RewardedAdReward.fromJson(response.data!);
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
    conversationsUsed: 0,
    conversationsLimit: 5,
    resetsAt: DateTime.now(),
  );

  @override
  Future<DailyRewards> rewards() async => DailyRewards(
    balance: 0,
    streak: 1,
    claimedToday: false,
    isPremium: false,
    days: const [],
    resetsAt: DateTime.now(),
  );

  @override
  Future<DailyRewardClaim> claim() async => const DailyRewardClaim(
    streak: 1,
    freeAmount: 15,
    premiumAmount: 0,
    balance: 15,
  );

  @override
  Future<RewardedAdTicket> startAd() async => const RewardedAdTicket(
    viewId: 'mock-view',
    amount: 15,
    remaining: 5,
  );

  @override
  Future<RewardedAdReward> claimAd(String viewId) async => RewardedAdReward(
    amount: 15,
    balance: 15,
    remaining: 4,
    resetsAt: DateTime.now().add(const Duration(hours: 6)),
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

/// Where the seven-day run stands.
///
/// Not autoDispose: the badge that says there is something to claim lives on
/// the map, which never leaves the tree, and a run that reset itself every
/// time the reader looked away would be a run nobody could see.
final dailyRewardsProvider = FutureProvider<DailyRewards>(
  (ref) => ref.watch(visitorsRepositoryProvider).rewards(),
);
