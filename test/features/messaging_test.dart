import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/mock/mock_data.dart';
import 'package:giftbox/features/friends/data/friendship_repository.dart';
import 'package:giftbox/features/messages/data/chat_repository.dart';
import 'package:giftbox/features/messages/domain/chat_models.dart';
import 'package:giftbox/features/messages/domain/message_policy.dart';

void main() {
  group('message policy', () {
    test('wire values are stable independently of the Dart names', () {
      expect(MessagePolicy.everyone.wireValue, 'EVERYONE');
      expect(MessagePolicy.friendsOnly.wireValue, 'FRIENDS_ONLY');
    });

    test(
      'an unknown or missing policy falls back to the permissive default',
      () {
        // A new account has no row yet; refusing every message would be worse
        // than the documented default.
        expect(MessagePolicy.fromWire(null), MessagePolicy.everyone);
        expect(MessagePolicy.fromWire('NONSENSE'), MessagePolicy.everyone);
      },
    );

    test('conversation kinds round-trip through the wire', () {
      for (final kind in ConversationKind.values) {
        expect(ConversationKind.fromWire(kind.wireValue), kind);
      }
    });
  });

  group('inbox separation', () {
    test('requests never appear among direct conversations', () {
      final direct = MockData.conversations.where((c) => !c.isRequest);
      expect(direct.every((c) => c.kind == ConversationKind.direct), isTrue);
      expect(direct.any((c) => c.isRequest), isFalse);
    });

    test('the fixtures include unanswered requests to act on', () {
      expect(MockData.conversations.where((c) => c.isRequest), isNotEmpty);
    });
  });

  group('acting on a request', () {
    /// The controller loads from its repository, so a test that inspects
    /// state has to wait for the first load rather than assume it.
    ///
    /// A real container rather than a stub ref: the controller reaches for
    /// other providers when a thread is cleared, and a fake would only prove
    /// the fake works.
    late ProviderContainer container;
    late MockChatRepository repository;
    late _RecordingFriendshipRepository friendship;

    setUp(() {
      repository = MockChatRepository();
      friendship = _RecordingFriendshipRepository();
      // The controller and the message threads have to share one repository,
      // or clearing a thread in one would leave the other reading a different
      // conversation entirely.
      container = ProviderContainer(
        overrides: [
          chatRepositoryProvider.overrideWithValue(repository),
          friendshipRepositoryProvider.overrideWithValue(friendship),
        ],
      );
    });

    tearDown(() => container.dispose());

    Future<ConversationsController> loaded() async {
      final controller = ConversationsController(
        container.read(_refProbeProvider),
        repository,
      );
      await controller.refresh();
      return controller;
    }


    test('clearing a thread also forgets the messages in it', () async {
      final controller = await loaded();
      final thread = controller.state.first;

      // Load the thread, the way opening the chat screen does.
      final messages = container.read(
        messagesControllerProvider(thread.id).notifier,
      );
      await messages.load();
      expect(messages.state, isNotEmpty, reason: 'the fixture has history');

      await controller.clear(thread.id);

      // Deleting used to drop the row and leave the messages sitting in a
      // provider, so opening the thread again from a profile brought the whole
      // conversation back.
      expect(controller.state.any((c) => c.id == thread.id), isFalse);
      expect(
        container.read(messagesControllerProvider(thread.id)),
        isEmpty,
        reason: 'a cleared thread must not remember what was in it',
      );
    });

    test(
      'accepting turns it into a conversation and clears the badge',
      () async {
        final controller = await loaded();
        final request = controller.state.firstWhere((c) => c.isRequest);

        await controller.accept(request.id);

        final updated = controller.state.firstWhere((c) => c.id == request.id);
        expect(updated.kind, ConversationKind.direct);
        expect(updated.isRequest, isFalse);
        expect(updated.unreadCount, 0);
      },
    );

    test('declining removes it entirely', () async {
      final controller = await loaded();
      final request = controller.state.firstWhere((c) => c.isRequest);

      await controller.decline(request.id);

      expect(controller.state.any((c) => c.id == request.id), isFalse);
    });

    test('blocking reaches the server, not just the list', () async {
      final controller = await loaded();
      final request = controller.state.firstWhere((c) => c.isRequest);

      await controller.block(request.id, request.peer.id);

      // The row leaving the inbox is the easy half, and for a while it was
      // the only half: block posted nothing and the person came back on the
      // next refresh. The screen looked identical either way, which is what
      // made it survive.
      expect(controller.state.any((c) => c.id == request.id), isFalse);
      expect(
        friendship.blockedUserIds,
        [request.peer.id],
        reason: 'the block belongs to the person, and must be sent',
      );
    });

    test('a refused block puts the thread back', () async {
      friendship.failNextBlock = true;
      final controller = await loaded();
      final request = controller.state.firstWhere((c) => c.isRequest);

      await expectLater(
        controller.block(request.id, request.peer.id),
        throwsA(isA<Exception>()),
      );

      // Removing the row optimistically is fine; keeping it removed when the
      // server refused would tell somebody they are protected when they are
      // not.
      expect(controller.state.any((c) => c.id == request.id), isTrue);
    });

    test('accepting one request leaves the others alone', () async {
      final controller = await loaded();
      final requests = controller.state.where((c) => c.isRequest).toList();
      expect(requests.length, greaterThan(1));

      await controller.accept(requests.first.id);

      final untouched = controller.state.firstWhere(
        (c) => c.id == requests[1].id,
      );
      expect(untouched.isRequest, isTrue);
    });
  });

  group('send permission on the wire', () {
    test('a closed thread carries the reason the composer is gone', () {
      final conversation = Conversation.fromJson({
        'id': 'c1',
        'peer': {'id': 'u2', 'username': 'veli', 'displayName': 'Veli'},
        'kind': 'DIRECT',
        'lastMessageAt': '2026-08-21T00:00:00Z',
        'canSend': false,
        'sendBlockedReason': 'NOT_FRIENDS',
      });

      expect(conversation.canSend, isFalse);
      expect(conversation.sendBlockedReason, 'NOT_FRIENDS');
    });

    test('an old payload without the field still allows sending', () {
      // A server one version behind must not lock every composer shut.
      final conversation = Conversation.fromJson({
        'id': 'c1',
        'peer': {'id': 'u2', 'username': 'veli', 'displayName': 'Veli'},
        'kind': 'DIRECT',
        'lastMessageAt': '2026-08-21T00:00:00Z',
      });

      expect(conversation.canSend, isTrue);
      expect(conversation.sendBlockedReason, isNull);
    });
  });
}

/// Hands a test a real [Ref] to build controllers with.
final _refProbeProvider = Provider<Ref>((ref) => ref);

/// Remembers who was blocked, so a test can tell a sent block from a
/// screen that merely looks blocked.
class _RecordingFriendshipRepository extends MockFriendshipRepository {
  final List<String> blockedUserIds = <String>[];
  bool failNextBlock = false;

  @override
  Future<void> block(String userId) async {
    if (failNextBlock) {
      failNextBlock = false;
      throw Exception('server refused');
    }
    blockedUserIds.add(userId);
    await super.block(userId);
  }
}
