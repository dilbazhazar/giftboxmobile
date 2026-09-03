import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/mock/mock_data.dart';
import '../../../core/networking/dio_client.dart';
import '../../auth/data/auth_repository.dart';
import '../../friends/data/friendship_repository.dart';
import '../domain/chat_models.dart';
import '../domain/message_policy.dart';

/// What a send returns: the stored message and where it landed.
class SentMessage {
  const SentMessage({
    required this.message,
    required this.conversationId,
    required this.kind,
  });

  final ChatMessage message;
  final String conversationId;
  final ConversationKind kind;
}

abstract interface class ChatRepository {
  Future<List<Conversation>> inbox();
  Future<List<Conversation>> requests();

  /// The thread with someone, opened empty if there is not one yet.
  Future<Conversation> conversationWith(String userId);

  /// A page of history, newest first. [before] walks further into the past.
  Future<List<ChatMessage>> history(String conversationId, {String? before});

  Future<SentMessage> send({
    String? conversationId,
    String? userId,
    required String clientMessageId,
    String? text,
    String? mediaId,
    String? replyToMessageId,
  });

  Future<void> markRead(String conversationId);
  Future<void> accept(String conversationId);
  Future<void> decline(String conversationId);

  /// Sets the caller's reaction, or removes it when [emoji] is null.
  Future<ChatMessage> react(String messageId, String? emoji);

  /// Empties a thread for the caller only, changing nothing for the other
  /// person.
  Future<void> clear(String conversationId);

  /// Empties the thread and withdraws the permission that opened it.
  Future<void> unmatch(String conversationId);

  /// Threads this user has refused — declined requests and removed matches.
  Future<List<Conversation>> refused();

  /// Lifts a refusal, letting the other person write again.
  Future<void> rematch(String conversationId);
}

class MockChatRepository implements ChatRepository {
  final List<Conversation> _conversations = [...MockData.conversations];
  final Map<String, List<ChatMessage>> _messages = {};
  int _counter = 0;

  @override
  Future<List<Conversation>> inbox() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return _conversations.where((c) => !c.isRequest).toList();
  }

  @override
  Future<List<Conversation>> requests() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return _conversations.where((c) => c.isRequest).toList();
  }

  @override
  Future<Conversation> conversationWith(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final match = _conversations.where((c) => c.peer.id == userId);
    if (match.isNotEmpty) return match.first;
    return _conversations.first;
  }

  @override
  Future<List<ChatMessage>> history(
    String conversationId, {
    String? before,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    // Newest first, matching the API, so the controller reverses in one place.
    return (_messages[conversationId] ??= [
      ...MockData.messagesFor(conversationId),
    ]).reversed.toList();
  }

  @override
  Future<SentMessage> send({
    String? conversationId,
    String? userId,
    required String clientMessageId,
    String? text,
    String? mediaId,
    String? replyToMessageId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final id = conversationId ?? 'c_local_${_counter++}';
    final message = ChatMessage(
      id: 'm_local_${_counter++}',
      conversationId: id,
      senderId: 'me',
      createdAt: DateTime.now(),
      isMine: true,
      clientMessageId: clientMessageId,
      text: text,
    );
    (_messages[id] ??= []).add(message);
    return SentMessage(
      message: message,
      conversationId: id,
      kind: ConversationKind.direct,
    );
  }

  @override
  Future<void> markRead(String conversationId) async {
    final index = _indexOf(conversationId);
    if (index < 0) return;
    _conversations[index] = _conversations[index].copyWith(unreadCount: 0);
  }

  @override
  Future<void> accept(String conversationId) async {
    _conversations[_indexOf(conversationId)] =
        _conversations[_indexOf(conversationId)].copyWith(
          kind: ConversationKind.direct,
          unreadCount: 0,
        );
  }

  @override
  Future<void> decline(String conversationId) async =>
      _conversations.removeWhere((c) => c.id == conversationId);

  @override
  Future<ChatMessage> react(String messageId, String? emoji) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    for (final thread in _messages.values) {
      for (final message in thread) {
        if (message.id == messageId) {
          return message.copyWith(myReaction: emoji, clearReaction: emoji == null);
        }
      }
    }
    throw StateError('no such message');
  }

  @override
  Future<void> clear(String conversationId) async {
    _messages.remove(conversationId);
    _conversations.removeWhere((c) => c.id == conversationId);
  }

  @override
  Future<void> unmatch(String conversationId) => clear(conversationId);

  @override
  Future<List<Conversation>> refused() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return const [];
  }

  @override
  Future<void> rematch(String conversationId) async =>
      Future<void>.delayed(const Duration(milliseconds: 200));

  int _indexOf(String id) => _conversations.indexWhere((c) => c.id == id);
}

class ApiChatRepository implements ChatRepository {
  ApiChatRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<Conversation>> inbox() => _list('/conversations');

  @override
  Future<List<Conversation>> requests() => _list('/conversations/requests');

  Future<List<Conversation>> _list(String path) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(path);
      final items = response.data?['items'] as List<dynamic>? ?? const [];
      return items
          .map((e) => Conversation.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<Conversation> conversationWith(String userId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/conversations/with/$userId',
      );
      return Conversation.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<List<ChatMessage>> history(
    String conversationId, {
    String? before,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/conversations/$conversationId/messages',
        queryParameters: {if (before != null) 'before': before},
      );
      final items = response.data?['items'] as List<dynamic>? ?? const [];
      return items
          .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<SentMessage> send({
    String? conversationId,
    String? userId,
    required String clientMessageId,
    String? text,
    String? mediaId,
    String? replyToMessageId,
  }) async {
    // Addressed by thread when there is one, by person when there is not, so
    // the first message to someone needs no separate "create" call.
    final path = conversationId == null
        ? '/messages'
        : '/conversations/$conversationId/messages';

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: {
          if (userId != null) 'userId': userId,
          'clientMessageId': clientMessageId,
          if (text != null) 'text': text,
          if (mediaId != null) 'mediaId': mediaId,
          if (replyToMessageId != null) 'replyToMessageId': replyToMessageId,
        },
      );
      final data = response.data!;
      return SentMessage(
        message: ChatMessage.fromJson(data['message'] as Map<String, dynamic>),
        conversationId: data['conversationId'] as String,
        kind: ConversationKind.fromWire(data['conversationKind'] as String?),
      );
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<ChatMessage> react(String messageId, String? emoji) async {
    try {
      // One call for both directions: an empty emoji is how you take it back,
      // so the caller never has to know which of two endpoints it needs.
      final response = emoji == null
          ? await _dio.delete<Map<String, dynamic>>(
              '/messages/$messageId/reaction',
            )
          : await _dio.put<Map<String, dynamic>>(
              '/messages/$messageId/reaction',
              data: {'emoji': emoji},
            );
      return ChatMessage.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<void> clear(String conversationId) async {
    try {
      await _dio.delete<void>('/conversations/$conversationId');
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<void> unmatch(String conversationId) async {
    try {
      await _dio.post<void>('/conversations/$conversationId/unmatch');
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<List<Conversation>> refused() => _list('/conversations/refused');

  @override
  Future<void> rematch(String conversationId) async {
    try {
      await _dio.post<void>('/conversations/$conversationId/rematch');
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<void> markRead(String conversationId) =>
      _post('/conversations/$conversationId/read');

  @override
  Future<void> accept(String conversationId) =>
      _post('/conversations/$conversationId/accept');

  @override
  Future<void> decline(String conversationId) =>
      _post('/conversations/$conversationId/decline');

  Future<void> _post(String path) async {
    try {
      await _dio.post<void>(path, data: const <String, dynamic>{});
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }
}

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  if (!AppConfig.useLiveSocial) return MockChatRepository();
  return ApiChatRepository(ref.watch(dioClientProvider).dio);
});

/// Inbox contents.
///
/// Requests and direct threads come from two endpoints but live in one list,
/// separated by [Conversation.kind] — so accepting a request is a state change
/// rather than a move between collections, and nothing has to be re-fetched
/// for the row to land in the right tab.
class ConversationsController extends StateNotifier<List<Conversation>> {
  ConversationsController(this._ref, this._repository) : super(const []) {
    refresh();
  }

  final Ref _ref;
  final ChatRepository _repository;

  /// True until the first load settles, so an empty inbox is not mistaken for
  /// "you have no messages" while it is still arriving.
  bool get isLoading => _isLoading;
  bool _isLoading = true;

  Future<void> refresh() async {
    try {
      final results = await Future.wait([
        _repository.inbox(),
        _repository.requests(),
      ]);
      if (!mounted) return;
      state = [...results[0], ...results[1]];
    } catch (_) {
      // The list on screen is still the last good one; a failed refresh must
      // not empty an inbox the user is reading.
    } finally {
      _isLoading = false;
      if (mounted) state = [...state];
    }
  }

  /// Re-reads one thread from the server.
  ///
  /// Used when a conversation is opened: whether it may still be written in
  /// depends on a friendship and a block that can both change while the row
  /// sits in a list.
  Future<void> refreshOne(String conversationId) async {
    // A thread that is not in the inbox still has to be re-read — an empty or
    // cleared one is exactly where the permission is most likely to have
    // changed since it was last looked at.
    final known = state.where((c) => c.id == conversationId).firstOrNull ??
        (_ref.read(openedConversationProvider)?.id == conversationId
            ? _ref.read(openedConversationProvider)
            : null);
    if (known == null) return;

    try {
      final fresh = await _repository.conversationWith(known.peer.id);
      if (!mounted) return;

      if (state.any((c) => c.id == fresh.id)) {
        state = [
          for (final conversation in state)
            conversation.id == fresh.id ? fresh : conversation,
        ];
      } else {
        _ref.read(openedConversationProvider.notifier).state = fresh;
      }
    } catch (_) {
      // The thread on screen is still the last good one.
    }
  }

  /// Turns a request into a conversation. Optimistic, and put back if the
  /// server disagrees.
  Future<void> accept(String conversationId) async {
    final previous = state;
    _replace(
      conversationId,
      (c) => c.copyWith(kind: ConversationKind.direct, unreadCount: 0),
    );
    try {
      await _repository.accept(conversationId);
    } catch (_) {
      if (mounted) state = previous;
      rethrow;
    }
  }

  /// Removes a request. The sender is deliberately not told.
  Future<void> decline(String conversationId) async {
    final previous = state;
    state = state.where((c) => c.id != conversationId).toList();
    try {
      await _repository.decline(conversationId);
    } catch (_) {
      if (mounted) state = previous;
      rethrow;
    }
  }

  /// Blocks the person on the other side, and takes the thread with them.
  ///
  /// The block itself belongs to the person, not to the conversation — the
  /// server knows nothing about blocking a thread — so this posts to the same
  /// endpoint a profile does. It used to do neither: it dropped the row from
  /// this list and stopped, which looked exactly like a block until the next
  /// refresh brought the person back. A moderation control that only edits
  /// the screen is worse than none, because the person believes they are
  /// protected.
  Future<void> block(String conversationId, String peerUserId) async {
    final previous = state;
    state = state.where((c) => c.id != conversationId).toList();
    _forget(conversationId);

    try {
      await _ref.read(friendshipRepositoryProvider).block(peerUserId);
    } catch (_) {
      if (mounted) state = previous;
      rethrow;
    }

    // The block changes what every other screen should show about this
    // person — their profile, the friend list, any pending request — and
    // those are all read from providers that have already cached an answer
    // from before it.
    _ref.invalidate(friendsProvider);
    _ref.invalidate(friendRequestsProvider);
  }

  /// Empties a thread for this user and forgets what was in it.
  ///
  /// The list and the messages are two pieces of state, and clearing only the
  /// first is why a deleted conversation came back the moment it was reopened
  /// from a profile: the row was gone, but the thread's own controller still
  /// held every message it had ever loaded.
  Future<void> clear(String conversationId) =>
      _remove(conversationId, (id) => _repository.clear(id));

  /// Empties the thread and withdraws the permission that opened it.
  ///
  /// Deliberately a second, separate action rather than a side effect of
  /// deleting: tidying your own messages and deciding somebody may no longer
  /// write to you are different intentions, and one should never quietly
  /// perform the other.
  Future<void> unmatch(String conversationId) =>
      _remove(conversationId, (id) => _repository.unmatch(id));

  Future<void> _remove(
    String conversationId,
    Future<void> Function(String) action,
  ) async {
    final previous = state;
    state = state.where((c) => c.id != conversationId).toList();
    _forget(conversationId);

    try {
      await action(conversationId);
    } catch (_) {
      if (mounted) state = previous;
      rethrow;
    }
  }

  /// Drops a thread's loaded messages so the next open starts from the server.
  void _forget(String conversationId) {
    _ref.invalidate(messagesControllerProvider(conversationId));
  }

  Future<void> markRead(String conversationId) async {
    _replace(conversationId, (c) => c.copyWith(unreadCount: 0));
    try {
      await _repository.markRead(conversationId);
    } catch (_) {
      // Read state re-syncs on the next refresh; failing here should not
      // interrupt someone who is simply reading.
    }
  }

  /// Applies a message that arrived over the socket.
  ///
  /// [isUpdate] means the message already existed and only changed — a
  /// reaction. It must not bump the thread to the top of the inbox or count
  /// as something new to read.
  void applyIncoming(
    ChatMessage message, {
    required bool isOpen,
    bool isUpdate = false,
  }) {
    final index = state.indexWhere((c) => c.id == message.conversationId);
    if (index < 0) {
      // A thread we have never seen. Only a full load knows who it is with.
      if (!isUpdate) refresh();
      return;
    }

    if (isUpdate) return;

    final existing = state[index];
    state = [
      Conversation(
        id: existing.id,
        peer: existing.peer,
        lastMessagePreview: message.text ?? existing.lastMessagePreview,
        lastMessageAt: message.createdAt,
        unreadCount: isOpen ? 0 : existing.unreadCount + 1,
        lastMessageKind: message.kind,
        lastMessageIsMine: message.isMine,
        lastMessageStatus: message.status,
        kind: existing.kind,
      ),
      ...state.where((c) => c.id != existing.id),
    ];
  }

  void applyPresence(String userId, bool isOnline) {
    if (!state.any((c) => c.peer.id == userId)) return;
    state = [
      for (final c in state)
        if (c.peer.id != userId)
          c
        else
          Conversation(
            id: c.id,
            peer: c.peer.copyWith(isOnline: isOnline),
            lastMessagePreview: c.lastMessagePreview,
            lastMessageAt: c.lastMessageAt,
            unreadCount: c.unreadCount,
            lastMessageKind: c.lastMessageKind,
            lastMessageIsMine: c.lastMessageIsMine,
            lastMessageStatus: c.lastMessageStatus,
            kind: c.kind,
          ),
    ];
  }

  void _replace(String id, Conversation Function(Conversation) update) {
    state = [
      for (final conversation in state)
        conversation.id == id ? update(conversation) : conversation,
    ];
  }
}

final conversationsProvider =
    StateNotifierProvider<ConversationsController, List<Conversation>>(
      (ref) => ConversationsController(ref, ref.watch(chatRepositoryProvider)),
    );

/// Real conversations, newest first.
final directConversationsProvider = Provider<List<Conversation>>((ref) {
  final all = ref.watch(conversationsProvider);
  return all.where((c) => !c.isRequest).toList()
    ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
});

/// Unanswered requests, newest first.
final messageRequestsProvider = Provider<List<Conversation>>((ref) {
  final all = ref.watch(conversationsProvider);
  return all.where((c) => c.isRequest).toList()
    ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
});

/// A thread that has been opened but has nothing in it yet.
///
/// It deliberately stays out of [conversationsProvider]: an empty thread is
/// not an inbox entry, but the chat screen still has to know whose it is or
/// the header shows a question mark and "offline".
final openedConversationProvider = StateProvider<Conversation?>((ref) => null);

/// Threads this user has refused, for the privacy screen.
final refusedConversationsProvider = FutureProvider<List<Conversation>>(
  (ref) => ref.watch(chatRepositoryProvider).refused(),
);

/// Everything waiting, across every thread and every request.
///
/// Requests count too: a message you have not decided about is still a message
/// you have not read, and hiding it behind a tab would leave the badge lying
/// about how much is waiting.
final totalUnreadProvider = Provider<int>((ref) {
  final all = ref.watch(conversationsProvider);
  return all.fold<int>(0, (sum, c) => sum + c.unreadCount);
});

final conversationProvider = Provider.family<Conversation?, String>((ref, id) {
  // The list first: it is refreshed as things happen, while the opened copy is
  // a snapshot taken at the moment the thread was entered.
  final match = ref.watch(conversationsProvider).where((c) => c.id == id);
  if (match.isNotEmpty) return match.first;

  // Falls back to the snapshot for a thread that is not in any list — one
  // with nothing in it yet, or one this user has cleared.
  final opened = ref.watch(openedConversationProvider);
  return opened != null && opened.id == id ? opened : null;
});

/// Message thread for a single conversation.
///
/// Sends are optimistic: the message appears immediately as `sending`, carries
/// a `clientMessageId` the server uses to recognise a retry, and settles when
/// the server acknowledges it. A failed send stays on screen as `failed`
/// rather than vanishing — a message that disappears is worse than one that
/// visibly did not go.
class MessagesController extends StateNotifier<List<ChatMessage>> {
  MessagesController(this._repository, this.conversationId) : super(const []) {
    load();
  }

  final ChatRepository _repository;
  final String conversationId;

  int _localCounter = 0;

  Future<void> load() async {
    try {
      final page = await _repository.history(conversationId);
      if (!mounted) return;
      // The API answers newest first; a chat reads oldest first.
      state = page.reversed.toList();
    } catch (_) {
      // Leaves whatever is already on screen.
    }
  }

  Future<void> send(String text, {ChatMessage? replyTo}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final clientMessageId =
        '${DateTime.now().microsecondsSinceEpoch}_${_localCounter++}';

    final pending = ChatMessage(
      id: clientMessageId,
      conversationId: conversationId,
      senderId: 'me',
      createdAt: DateTime.now(),
      isMine: true,
      clientMessageId: clientMessageId,
      text: trimmed,
      status: MessageStatus.sending,
      replyTo: replyTo,
    );
    state = [...state, pending];

    try {
      final sent = await _repository.send(
        conversationId: conversationId,
        clientMessageId: clientMessageId,
        text: trimmed,
        replyToMessageId: replyTo?.id,
      );
      if (!mounted) return;
      // The optimistic row is replaced by the stored one, so it carries the
      // server's id and timestamp from here on.
      state = [
        for (final message in state)
          message.clientMessageId == clientMessageId ? sent.message : message,
      ];
    } catch (_) {
      if (!mounted) return;
      _updateStatus(clientMessageId, MessageStatus.failed);
      rethrow;
    }
  }

  /// Adds a message that arrived over the socket, or updates one in place.
  void applyIncoming(ChatMessage message) {
    if (message.conversationId != conversationId) return;

    // The same event delivers new messages and changed ones — a reaction
    // arrives as the message it was left on.
    final index = state.indexWhere((m) => m.id == message.id);
    if (index >= 0) {
      state = [...state]..[index] = message;
      return;
    }

    state = [...state, message];
  }

  /// Sets or clears our reaction to a message.
  ///
  /// Optimistic: the emoji appears on the bubble as it is chosen, because the
  /// round trip is the only thing standing between the tap and the result.
  Future<void> react(String messageId, String? emoji) async {
    final index = state.indexWhere((m) => m.id == messageId);
    if (index < 0) return;

    final previous = state[index];
    state = [...state]..[index] = previous.copyWith(
      myReaction: emoji,
      clearReaction: emoji == null,
    );

    try {
      final updated = await _repository.react(messageId, emoji);
      if (!mounted) return;
      final at = state.indexWhere((m) => m.id == messageId);
      if (at >= 0) state = [...state]..[at] = updated;
    } catch (_) {
      if (!mounted) return;
      final at = state.indexWhere((m) => m.id == messageId);
      if (at >= 0) state = [...state]..[at] = previous;
      rethrow;
    }
  }

  /// Marks our own messages delivered up to a moment.
  ///
  /// Never walks a read message back to delivered: the receipts can arrive out
  /// of order, and losing a blue tick because a late delivery notice turned up
  /// would look like the message un-read itself.
  void applyDelivered(DateTime until) {
    state = [
      for (final message in state)
        if (message.isMine &&
            !message.createdAt.isAfter(until) &&
            message.status == MessageStatus.sent)
          message.copyWith(status: MessageStatus.delivered)
        else
          message,
    ];
  }

  /// Marks our own messages read up to a moment, from a read receipt.
  void applyRead(DateTime until) {
    state = [
      for (final message in state)
        if (message.isMine &&
            !message.createdAt.isAfter(until) &&
            message.status != MessageStatus.read)
          message.copyWith(status: MessageStatus.read)
        else
          message,
    ];
  }

  void _updateStatus(String clientMessageId, MessageStatus status) {
    state = [
      for (final message in state)
        if (message.clientMessageId == clientMessageId)
          message.copyWith(status: status)
        else
          message,
    ];
  }
}

final messagesControllerProvider =
    StateNotifierProvider.family<MessagesController, List<ChatMessage>, String>(
      (ref, conversationId) =>
          MessagesController(ref.watch(chatRepositoryProvider), conversationId),
    );

/// Transient typing state. Never persisted — see mvp.md §28.
final peerTypingProvider = StateProvider.family<bool, String>((ref, _) => false);
