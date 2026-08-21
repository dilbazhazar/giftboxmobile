import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/networking/dio_client.dart';
import '../../auth/data/auth_repository.dart';
import '../../../core/mock/mock_data.dart';
import '../domain/friend_models.dart';
import '../../profile/domain/public_profile.dart';

/// What the UI needs to know about a relationship, including the in-flight
/// moment between tapping and the server answering.
@immutable
class FriendshipStatus {
  const FriendshipStatus({required this.state, this.isBusy = false});

  final FriendshipState state;

  /// A request is being sent right now. Distinct from `pendingOutgoing`,
  /// which means the server has already accepted it.
  final bool isBusy;

  FriendshipStatus copyWith({FriendshipState? state, bool? isBusy}) =>
      FriendshipStatus(
        state: state ?? this.state,
        isBusy: isBusy ?? this.isBusy,
      );
}

abstract interface class FriendshipRepository {
  Future<FriendshipState> sendRequest(String userId);
  Future<FriendshipState> cancelRequest(String userId);
  Future<FriendshipState> accept(String userId);
  Future<FriendshipState> decline(String userId);

  /// Ends an accepted friendship. Distinct from cancelling a request:
  /// one undoes an ask, the other undoes a yes.
  Future<void> removeFriend(String userId);

  Future<List<Friend>> friends();

  /// Requests waiting on the current user, with their mutual-friend counts.
  Future<List<Friend>> incomingRequests();

  /// Someone else's profile.
  Future<PublicProfile> profile(String userId);

  /// Looks someone up by the code behind their QR.
  Future<Friend> byFriendCode(String friendCode);

  Future<void> block(String userId);

  /// The people this user has blocked.
  Future<List<Friend>> blocked();

  Future<void> unblock(String userId);
}

/// In-memory stand-in. It enforces the same rule the database will: one live
/// relationship row per pair, so a second request is refused rather than
/// silently duplicated.
class MockFriendshipRepository implements FriendshipRepository {
  final Map<String, FriendshipState> _states = {};

  @override
  Future<FriendshipState> sendRequest(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 550));
    final current = _states[userId] ?? FriendshipState.none;
    if (current != FriendshipState.none) {
      throw const AppException(
        code: AppErrorCodes.friendRequestExists,
        statusCode: 409,
      );
    }
    return _states[userId] = FriendshipState.pendingOutgoing;
  }

  @override
  Future<FriendshipState> cancelRequest(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return _states[userId] = FriendshipState.none;
  }

  @override
  Future<FriendshipState> accept(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return _states[userId] = FriendshipState.friends;
  }

  @override
  Future<FriendshipState> decline(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return _states[userId] = FriendshipState.none;
  }

  @override
  Future<void> removeFriend(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _states[userId] = FriendshipState.none;
  }

  @override
  Future<List<Friend>> friends() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return MockData.friends;
  }

  @override
  Future<List<Friend>> incomingRequests() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return MockData.friendRequests;
  }

  @override
  Future<PublicProfile> profile(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final match = MockData.friends.where((f) => f.id == userId);
    final friend = match.isEmpty ? MockData.friends.first : match.first;
    return PublicProfile(
      id: friend.id,
      username: friend.username,
      displayName: friend.displayName,
      avatar: friend.avatar,
      state: _states[userId] ?? friend.state,
    );
  }

  @override
  Future<Friend> byFriendCode(String friendCode) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final match = MockData.friends.where(
      (f) => f.username.toUpperCase() == friendCode.toUpperCase(),
    );
    if (match.isEmpty) {
      throw const AppException(
        code: AppErrorCodes.userNotFound,
        statusCode: 404,
      );
    }
    return match.first;
  }

  @override
  Future<void> block(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _states[userId] = FriendshipState.blocked;
  }

  @override
  Future<List<Friend>> blocked() async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return MockData.friends
        .where((f) => _states[f.id] == FriendshipState.blocked)
        .toList();
  }

  @override
  Future<void> unblock(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    _states.remove(userId);
  }
}

class ApiFriendshipRepository implements FriendshipRepository {
  ApiFriendshipRepository(this._dio);

  final Dio _dio;

  @override
  Future<FriendshipState> sendRequest(String userId) =>
      _post('/friends/requests', {'userId': userId});

  @override
  Future<FriendshipState> cancelRequest(String userId) =>
      _post('/friends/requests/$userId/cancel', const {});

  @override
  Future<FriendshipState> accept(String userId) =>
      _post('/friends/requests/$userId/accept', const {});

  @override
  Future<FriendshipState> decline(String userId) =>
      _post('/friends/requests/$userId/decline', const {});

  @override
  Future<void> removeFriend(String userId) async {
    try {
      await _dio.delete<void>('/friends/$userId');
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<List<Friend>> friends() => _people('/friends');

  @override
  Future<List<Friend>> incomingRequests() => _people('/friends/requests');

  Future<List<Friend>> _people(String path) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(path);
      final items = response.data?['items'] as List<dynamic>? ?? const [];
      return items
          .map((e) => Friend.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<PublicProfile> profile(String userId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/people/$userId');
      return PublicProfile.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<Friend> byFriendCode(String friendCode) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/people/by-code/${Uri.encodeComponent(friendCode.trim())}',
      );
      return Friend.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<void> block(String userId) async {
    try {
      await _dio.post<void>('/people/$userId/block');
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<List<Friend>> blocked() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/people/blocked');
      final items = response.data?['items'] as List<dynamic>? ?? const [];
      return items
          .map((e) => Friend.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<void> unblock(String userId) async {
    try {
      await _dio.delete<void>('/people/$userId/block');
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  Future<FriendshipState> _post(String path, Map<String, dynamic> body) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(path, data: body);
      return _parse(response.data?['state'] as String?);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  static FriendshipState _parse(String? value) =>
      friendshipStateFromWire(value);
}

final friendshipRepositoryProvider = Provider<FriendshipRepository>((ref) {
  if (!AppConfig.useLiveSocial) return MockFriendshipRepository();
  return ApiFriendshipRepository(ref.watch(dioClientProvider).dio);
});

/// The people you are friends with.
///
/// A future rather than a stream: the list changes when you act on it, and
/// those actions invalidate it explicitly. Polling a friend list is work spent
/// on something that changes a handful of times a year.
final friendsProvider = FutureProvider<List<Friend>>(
  (ref) => ref.watch(friendshipRepositoryProvider).friends(),
);

final friendRequestsProvider = FutureProvider<List<Friend>>(
  (ref) => ref.watch(friendshipRepositoryProvider).incomingRequests(),
);

/// Everyone this user has blocked.
final blockedUsersProvider = FutureProvider<List<Friend>>(
  (ref) => ref.watch(friendshipRepositoryProvider).blocked(),
);

/// Per-user relationship state with optimistic updates.
///
/// The button flips the moment it is tapped, because waiting half a second to
/// acknowledge a tap feels broken; if the server refuses, the state rolls back
/// and the caller is told so it can show why.
class FriendshipController extends StateNotifier<FriendshipStatus> {
  FriendshipController(this._repository, FriendshipState initial)
    : super(FriendshipStatus(state: initial));

  final FriendshipRepository _repository;

  Future<void> sendRequest(String userId) async {
    if (state.isBusy || state.state != FriendshipState.none) return;

    final previous = state.state;
    state = const FriendshipStatus(
      state: FriendshipState.pendingOutgoing,
      isBusy: true,
    );
    try {
      final result = await _repository.sendRequest(userId);
      if (!mounted) return;
      state = FriendshipStatus(state: result);
    } catch (e) {
      if (!mounted) return;
      state = FriendshipStatus(state: previous);
      rethrow;
    }
  }

  Future<void> cancelRequest(String userId) async {
    if (state.isBusy) return;
    final previous = state.state;
    state = const FriendshipStatus(state: FriendshipState.none, isBusy: true);
    try {
      final result = await _repository.cancelRequest(userId);
      if (!mounted) return;
      state = FriendshipStatus(state: result);
    } catch (e) {
      if (!mounted) return;
      state = FriendshipStatus(state: previous);
      rethrow;
    }
  }
}

/// Seeded from what the server said for this screen, owned by the controller
/// while the screen lives, and gone when it goes.
///
/// autoDispose, because the controller used to outlive every screen: send a
/// request once and "request sent" was cached for the whole session — a new
/// Giftbox from the same person showed it even after the request had been
/// accepted and the friendship ended. The seed is the full state rather than
/// a bool for the same reason: a pending request flattened to "not friends"
/// offered "add friend" to someone already waiting on an answer.
final friendshipProvider =
    StateNotifierProvider.autoDispose.family<
      FriendshipController,
      FriendshipStatus,
      ({String userId, FriendshipState seed})
    >(
      (ref, args) => FriendshipController(
        ref.watch(friendshipRepositoryProvider),
        args.seed,
      ),
    );
