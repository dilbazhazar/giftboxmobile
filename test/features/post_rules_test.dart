import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/features/media/domain/media.dart';
import 'package:giftbox/features/posts/data/post_repository.dart';
import 'package:giftbox/features/posts/domain/post.dart';

/// A repository that answers from memory and records what it was asked, so the
/// wall's optimistic behaviour can be observed without a server.
class _FakePostRepository implements PostRepository {
  _FakePostRepository(this._posts);

  final List<Post> _posts;
  final List<({String id, bool liked})> calls = [];

  /// When set, every like attempt fails — the rollback path.
  bool failLikes = false;

  int likeCountToReturn = 99;

  @override
  Future<PostPage> byAuthor(String userId, {String? cursor}) async =>
      PostPage(items: List.of(_posts));

  @override
  Future<Post> byId(String id) async => _posts.firstWhere((p) => p.id == id);

  @override
  Future<Post> create({
    required List<Uint8List> photos,
    String? caption,
  }) async => throw UnimplementedError();

  @override
  Future<PostLikeResult> setLike(String id, {required bool liked}) async {
    calls.add((id: id, liked: liked));
    if (failLikes) throw Exception('offline');
    return PostLikeResult(likeCount: likeCountToReturn, likedByMe: liked);
  }

  @override
  Future<void> delete(String id) async => _posts.removeWhere((p) => p.id == id);
}

Post _post(String id, {int likeCount = 0, bool likedByMe = false}) => Post(
  id: id,
  author: const PostAuthor(id: 'u1', username: 'someone'),
  media: [Media.url('https://example.test/$id', type: MediaType.post)],
  createdAt: DateTime(2026, 1, 1),
  likeCount: likeCount,
  likedByMe: likedByMe,
);

/// Holds the auto-disposing wall open and waits for its first page.
Future<
  ({PostWall notifier, PostPage Function() page})
>
_wall(ProviderContainer container, String userId) async {
  final provider = postWallProvider(userId);
  // Without a listener an auto-disposing provider is thrown away the moment
  // the read returns.
  container.listen(provider, (_, __) {}, fireImmediately: true);

  for (var i = 0; i < 20 && !container.read(provider).hasValue; i++) {
    await Future<void>.delayed(Duration.zero);
  }

  return (
    notifier: container.read(provider.notifier),
    page: () => container.read(provider).value!,
  );
}

void main() {
  group('post format', () {
    test('is 4:5, the same one Instagram fixed on', () {
      expect(PostFormat.aspectRatio, closeTo(0.8, 1e-9));
      expect(
        PostFormat.outputWidth / PostFormat.outputHeight,
        closeTo(PostFormat.aspectRatio, 1e-9),
      );
    });

    test('renders at 1080x1350', () {
      expect(PostFormat.outputWidth, 1080);
      expect(PostFormat.outputHeight, 1350);
    });

    test('the grid is square, so tiles never disagree in height', () {
      expect(PostFormat.gridAspectRatio, 1);
    });

    test('carries between one and ten photos', () {
      expect(PostFormat.minMedia, 1);
      expect(PostFormat.maxMedia, 10);
    });

    test('mirrors the daily cap the server counts', () {
      expect(PostFormat.dailyLimit, 50);
    });
  });

  group('a post', () {
    test('knows when it is a carousel', () {
      expect(_post('a').hasCarousel, isFalse);

      final many = Post(
        id: 'b',
        author: const PostAuthor(id: 'u1', username: 'someone'),
        media: [
          Media.url('https://example.test/1', type: MediaType.post),
          Media.url('https://example.test/2', type: MediaType.post),
        ],
        createdAt: DateTime(2026),
      );
      expect(many.hasCarousel, isTrue);
      expect(many.cover, many.media.first);
    });

    test('reads the like state the server sent, not a local guess', () {
      final json = {
        'id': 'p1',
        'author': {'id': 'u1', 'username': 'someone'},
        'createdAt': '2026-01-01T00:00:00Z',
        'media': <dynamic>[],
        'likeCount': 7,
        'likedByMe': true,
        'isMine': false,
      };
      final parsed = Post.fromJson(json);
      expect(parsed.likeCount, 7);
      expect(parsed.likedByMe, isTrue);
      expect(parsed.isMine, isFalse);
    });
  });

  group('liking a post', () {
    late _FakePostRepository repository;
    late ProviderContainer container;

    setUp(() {
      repository = _FakePostRepository([
        _post('p1', likeCount: 4),
        _post('p2', likeCount: 1, likedByMe: true),
      ]);
      container = ProviderContainer(
        overrides: [postRepositoryProvider.overrideWithValue(repository)],
      );
    });

    tearDown(() => container.dispose());

    test('fills the heart before the server answers', () async {
      final wall = await _wall(container, 'u1');
      repository.likeCountToReturn = 5;

      final pending = wall.notifier.setLike('p1', liked: true);

      final optimistic = wall.page().items.first;
      expect(optimistic.likedByMe, isTrue);
      expect(optimistic.likeCount, 5);

      await pending;
      expect(wall.page().items.first.likeCount, 5);
    });

    test('does not count the same person twice', () async {
      final wall = await _wall(container, 'u1');

      // p2 is already liked. Asking for the state it is already in must not
      // reach the server at all — that is the request that would double it.
      await wall.notifier.setLike('p2', liked: true);

      expect(repository.calls, isEmpty);
      expect(wall.page().items[1].likeCount, 1);
    });

    test('settles on the server count rather than its own', () async {
      final wall = await _wall(container, 'u1');
      // Other people were tapping while this like was in flight.
      repository.likeCountToReturn = 12;

      await wall.notifier.setLike('p1', liked: true);

      expect(wall.page().items.first.likeCount, 12);
    });

    test('puts the heart back when the like fails', () async {
      final wall = await _wall(container, 'u1');
      repository.failLikes = true;

      await expectLater(
        wall.notifier.setLike('p1', liked: true),
        throwsException,
      );

      final after = wall.page().items.first;
      expect(after.likedByMe, isFalse);
      expect(after.likeCount, 4);
    });

    test('unliking takes exactly one away', () async {
      final wall = await _wall(container, 'u1');
      repository.likeCountToReturn = 0;

      await wall.notifier.setLike('p2', liked: false);

      final after = wall.page().items[1];
      expect(after.likedByMe, isFalse);
      expect(after.likeCount, 0);
    });
  });

  group('a deleted post', () {
    test('leaves the wall without a reload', () async {
      final repository = _FakePostRepository([_post('p1'), _post('p2')]);
      final container = ProviderContainer(
        overrides: [postRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);

      final wall = await _wall(container, 'u1');
      wall.notifier.remove('p1');

      expect(wall.page().items.map((p) => p.id), ['p2']);
    });
  });
}
