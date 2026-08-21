import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/networking/dio_client.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../media/data/media_service.dart';
import '../../media/domain/media.dart';
import '../domain/post.dart';

/// What liking or unliking settled on, straight from the server.
class PostLikeResult {
  const PostLikeResult({required this.likeCount, required this.likedByMe});

  final int likeCount;
  final bool likedByMe;

  factory PostLikeResult.fromJson(Map<String, dynamic> json) => PostLikeResult(
    likeCount: json['likeCount'] as int? ?? 0,
    likedByMe: json['likedByMe'] as bool? ?? false,
  );
}

abstract interface class PostRepository {
  /// One person's wall, newest first.
  Future<PostPage> byAuthor(String userId, {String? cursor});

  Future<Post> byId(String id);

  /// Uploads the cropped photos, then publishes.
  Future<Post> create({required List<Uint8List> photos, String? caption});

  /// States the wanted state rather than toggling, so a double tap that
  /// arrives twice cannot land as a like followed by an unlike.
  Future<PostLikeResult> setLike(String id, {required bool liked});

  Future<void> delete(String id);
}

class ApiPostRepository implements PostRepository {
  ApiPostRepository(this._dio, this._media);

  final Dio _dio;
  final MediaService _media;

  @override
  Future<PostPage> byAuthor(String userId, {String? cursor}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/users/$userId/posts',
        queryParameters: {if (cursor != null) 'cursor': cursor},
      );
      return PostPage.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<Post> byId(String id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/posts/$id');
      return Post.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<Post> create({
    required List<Uint8List> photos,
    String? caption,
  }) async {
    // The photos land and are confirmed before the Post exists. One that
    // referenced media the server never received would be broken from the
    // moment it was published.
    final mediaIds = <String>[];
    for (var i = 0; i < photos.length; i++) {
      final uploaded = await _media.upload(
        type: MediaType.post,
        bytes: photos[i],
        filename: 'post_$i.jpg',
      );
      mediaIds.add(uploaded.id);
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/posts',
        data: {
          'mediaIds': mediaIds,
          if (caption != null && caption.isNotEmpty) 'caption': caption,
        },
      );
      return Post.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<PostLikeResult> setLike(String id, {required bool liked}) async {
    try {
      final response = liked
          ? await _dio.post<Map<String, dynamic>>('/posts/$id/like')
          : await _dio.delete<Map<String, dynamic>>('/posts/$id/like');
      return PostLikeResult.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      await _dio.delete<void>('/posts/$id');
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }
}

/// Fixtures, for running the app without a backend.
class MockPostRepository implements PostRepository {
  final Map<String, List<Post>> _walls = {};

  @override
  Future<PostPage> byAuthor(String userId, {String? cursor}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return PostPage(items: List.of(_walls[userId] ?? const []));
  }

  @override
  Future<Post> byId(String id) async {
    for (final wall in _walls.values) {
      for (final post in wall) {
        if (post.id == id) return post;
      }
    }
    throw const AppException(code: 'POST_NOT_FOUND', statusCode: 404);
  }

  @override
  Future<Post> create({
    required List<Uint8List> photos,
    String? caption,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    const author = PostAuthor(id: 'me', username: 'me');
    final post = Post(
      id: 'p${DateTime.now().microsecondsSinceEpoch}',
      author: author,
      media: const [],
      createdAt: DateTime.now(),
      caption: caption,
      isMine: true,
    );
    _walls.putIfAbsent(author.id, () => []).insert(0, post);
    return post;
  }

  @override
  Future<PostLikeResult> setLike(String id, {required bool liked}) async {
    final post = await byId(id);
    return PostLikeResult(
      likeCount: post.likeCount + (liked ? 1 : -1),
      likedByMe: liked,
    );
  }

  @override
  Future<void> delete(String id) async {
    for (final wall in _walls.values) {
      wall.removeWhere((p) => p.id == id);
    }
  }
}

final postRepositoryProvider = Provider<PostRepository>((ref) {
  if (!AppConfig.useLiveSocial) return MockPostRepository();
  return ApiPostRepository(
    ref.watch(dioClientProvider).dio,
    ref.watch(mediaServiceProvider),
  );
});

/// One person's wall, paged, with the like state the whole feature shares.
///
/// The grid and the detail feed read the same notifier, so a heart filled in
/// one is filled in the other without either telling the other about it.
class PostWall extends StateNotifier<AsyncValue<PostPage>> {
  PostWall(this._ref, this._userId) : super(const AsyncValue.loading()) {
    load();
  }

  final Ref _ref;
  final String _userId;
  bool _loadingMore = false;

  PostRepository get _repository => _ref.read(postRepositoryProvider);

  Future<void> load() async {
    state = await AsyncValue.guard(() => _repository.byAuthor(_userId));
  }

  /// Pull to refresh. Keeps what is on screen while the answer is in flight,
  /// so the grid does not blink back to a spinner under the finger.
  Future<void> refresh() async {
    final next = await AsyncValue.guard(() => _repository.byAuthor(_userId));
    if (!mounted) return;
    // A failed refresh keeps the last good page rather than replacing a wall
    // of photos with an error: the content on screen is still true.
    if (next.hasValue || !state.hasValue) state = next;
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (_loadingMore || current == null || !current.hasMore) return;

    _loadingMore = true;
    try {
      final next = await _repository.byAuthor(
        _userId,
        cursor: current.nextCursor,
      );
      if (!mounted) return;
      state = AsyncValue.data(
        PostPage(
          items: [...current.items, ...next.items],
          nextCursor: next.nextCursor,
        ),
      );
    } catch (_) {
      // A page that failed to arrive is not a reason to throw away the ones
      // that did. The next scroll to the end tries again.
    } finally {
      _loadingMore = false;
    }
  }

  /// Optimistic, because a heart that waits for a round trip feels broken.
  Future<void> setLike(String postId, {required bool liked}) async {
    final current = state.valueOrNull;
    if (current == null) return;

    final before = current.items.firstWhere((p) => p.id == postId);
    if (before.likedByMe == liked) return;

    _replace(
      before.copyWith(
        likedByMe: liked,
        likeCount: (before.likeCount + (liked ? 1 : -1)).clamp(0, 1 << 30),
      ),
    );

    try {
      final result = await _repository.setLike(postId, liked: liked);
      if (!mounted) return;
      // Settle on the server's count rather than ours: other people have been
      // tapping too.
      _replace(
        before.copyWith(
          likedByMe: result.likedByMe,
          likeCount: result.likeCount,
        ),
      );
    } catch (_) {
      if (mounted) _replace(before);
      rethrow;
    }
  }

  void remove(String postId) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncValue.data(
      PostPage(
        items: current.items.where((p) => p.id != postId).toList(),
        nextCursor: current.nextCursor,
      ),
    );
  }

  void _replace(Post post) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncValue.data(
      PostPage(
        items: [
          for (final item in current.items) item.id == post.id ? post : item,
        ],
        nextCursor: current.nextCursor,
      ),
    );
  }
}

/// A wall by author id. Auto-disposing, so leaving a profile and coming back
/// asks the server again instead of showing what was true last time.
final postWallProvider = StateNotifierProvider.autoDispose
    .family<PostWall, AsyncValue<PostPage>, String>(
      (ref, userId) => PostWall(ref, userId),
    );

/// The signed-in person's own wall.
final myPostsProvider = Provider.autoDispose<AsyncValue<PostPage>>((ref) {
  final me = ref.watch(currentUserProvider);
  if (me == null) return const AsyncValue.loading();
  return ref.watch(postWallProvider(me.id));
});
