import '../../media/domain/media.dart';
import 'message_policy.dart';

enum MessageStatus { sending, sent, delivered, read, failed }

/// The three the server can actually produce.
///
/// `voice` used to be a fourth. Nothing on either side could create one: the
/// server's enum is Text, Image, System, and the composer's microphone was a
/// dead button. It survived as a value the wire parser could never return,
/// with a mic icon and a "Voice message" line waiting behind it — scaffolding
/// for a feature nobody had started, which reads to everybody else as a
/// feature that exists and is broken.
enum MessageKind { text, image, system }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.createdAt,
    required this.isMine,
    this.clientMessageId,
    this.text,
    this.imageUrl,
    this.media,
    this.kind = MessageKind.text,
    this.status = MessageStatus.sent,
    this.replyTo,
    this.myReaction,
    this.theirReaction,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final DateTime createdAt;
  final bool isMine;

  /// Client-generated idempotency key — required so a retry after a dropped
  /// socket never produces a duplicate message server-side.
  final String? clientMessageId;

  final String? text;
  final String? imageUrl;

  /// The attached image, once media comes from the API rather than a URL.
  final Media? media;

  final MessageKind kind;
  final MessageStatus status;
  final ChatMessage? replyTo;

  /// The emoji you left on this message, if any.
  final String? myReaction;

  /// The one the other person left. In a one-to-one chat there is at most one
  /// of each, so two fields say everything a list would.
  final String? theirReaction;

  bool get hasReactions => myReaction != null || theirReaction != null;

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: json['id'] as String,
    conversationId: json['conversationId'] as String,
    senderId: json['senderId'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    isMine: json['isMine'] as bool? ?? false,
    clientMessageId: json['clientMessageId'] as String?,
    text: json['text'] as String?,
    imageUrl: null,
    media: json['media'] == null
        ? null
        : Media.fromJson(json['media'] as Map<String, dynamic>),
    kind: _kindFromWire(json['kind'] as String?),
    status: _statusFromWire(json['status'] as String?),
    replyTo: json['replyTo'] == null
        ? null
        : ChatMessage.fromJson(json['replyTo'] as Map<String, dynamic>),
    myReaction: _reaction(json['reactions'], mine: true),
    theirReaction: _reaction(json['reactions'], mine: false),
  );

  /// Picks one side's emoji out of the wire's reaction list.
  static String? _reaction(Object? raw, {required bool mine}) {
    if (raw is! List) return null;
    for (final entry in raw) {
      if (entry is! Map) continue;
      if ((entry['isMine'] as bool? ?? false) == mine) {
        return entry['emoji'] as String?;
      }
    }
    return null;
  }

  static MessageKind _kindFromWire(String? value) => switch (value) {
    'IMAGE' => MessageKind.image,
    'SYSTEM' => MessageKind.system,
    _ => MessageKind.text,
  };

  static MessageStatus _statusFromWire(String? value) => switch (value) {
    'READ' => MessageStatus.read,
    'DELIVERED' => MessageStatus.delivered,
    _ => MessageStatus.sent,
  };

  ChatMessage copyWith({
    MessageStatus? status,
    String? id,
    String? myReaction,
    bool clearReaction = false,
  }) => ChatMessage(
    id: id ?? this.id,
    conversationId: conversationId,
    senderId: senderId,
    createdAt: createdAt,
    isMine: isMine,
    clientMessageId: clientMessageId,
    text: text,
    imageUrl: imageUrl,
    media: media,
    kind: kind,
    status: status ?? this.status,
    replyTo: replyTo,
    myReaction: clearReaction ? null : (myReaction ?? this.myReaction),
    theirReaction: theirReaction,
  );
}

class Conversation {
  const Conversation({
    required this.id,
    required this.peer,
    required this.lastMessagePreview,
    required this.lastMessageAt,
    this.unreadCount = 0,
    this.lastMessageKind = MessageKind.text,
    this.lastMessageIsMine = false,
    this.lastMessageStatus = MessageStatus.sent,
    this.kind = ConversationKind.direct,
    this.canSend = true,
    this.sendBlockedReason,
  });

  final String id;
  final ChatPeer peer;
  final String lastMessagePreview;
  final DateTime lastMessageAt;
  final int unreadCount;
  final MessageKind lastMessageKind;
  final bool lastMessageIsMine;
  final MessageStatus lastMessageStatus;

  /// Whether this is a real conversation or still an unanswered request.
  final ConversationKind kind;

  /// Whether the composer should be there at all.
  ///
  /// The server's answer, re-read every time the thread is opened. A stranger
  /// gets one message request and then waits; someone who only accepts
  /// friends stops accepting the moment the friendship ends; a block ends it
  /// in both directions.
  final bool canSend;

  /// Why not, when [canSend] is false: `BLOCKED`, `DECLINED` or
  /// `AWAITING_ACCEPT`.
  final String? sendBlockedReason;

  bool get isRequest => kind == ConversationKind.request;

  factory Conversation.fromJson(Map<String, dynamic> json) => Conversation(
    id: json['id'] as String,
    peer: ChatPeer.fromJson(json['peer'] as Map<String, dynamic>),
    lastMessagePreview: json['lastMessagePreview'] as String? ?? '',
    lastMessageAt: DateTime.parse(json['lastMessageAt'] as String).toLocal(),
    unreadCount: json['unreadCount'] as int? ?? 0,
    lastMessageKind: ChatMessage._kindFromWire(
      json['lastMessageKind'] as String?,
    ),
    lastMessageIsMine: json['lastMessageIsMine'] as bool? ?? false,
    lastMessageStatus: ChatMessage._statusFromWire(
      json['lastMessageStatus'] as String?,
    ),
    kind: ConversationKind.fromWire(json['kind'] as String?),
    canSend: json['canSend'] as bool? ?? true,
    sendBlockedReason: json['sendBlockedReason'] as String?,
  );

  Conversation copyWith({ConversationKind? kind, int? unreadCount}) =>
      Conversation(
        id: id,
        peer: peer,
        lastMessagePreview: lastMessagePreview,
        lastMessageAt: lastMessageAt,
        unreadCount: unreadCount ?? this.unreadCount,
        lastMessageKind: lastMessageKind,
        lastMessageIsMine: lastMessageIsMine,
        lastMessageStatus: lastMessageStatus,
        kind: kind ?? this.kind,
        canSend: canSend,
        sendBlockedReason: sendBlockedReason,
      );
}

class ChatPeer {
  const ChatPeer({
    required this.id,
    required this.username,
    required this.displayName,
    this.avatar,
    this.isOnline = false,
    this.lastSeenAt,
    this.isPremium = false,
  });

  final String id;
  final String username;
  final String displayName;
  final Media? avatar;
  final bool isOnline;
  final DateTime? lastSeenAt;
  final bool isPremium;

  factory ChatPeer.fromJson(Map<String, dynamic> json) => ChatPeer(
    id: json['id'] as String,
    username: json['username'] as String? ?? '',
    displayName: json['displayName'] as String? ?? json['username'] as String? ?? '',
    avatar: json['avatar'] == null
        ? null
        : Media.fromJson(json['avatar'] as Map<String, dynamic>),
    isOnline: json['isOnline'] as bool? ?? false,
    lastSeenAt: json['lastSeenAt'] == null
        ? null
        : DateTime.parse(json['lastSeenAt'] as String).toLocal(),
    isPremium: json['isPremium'] as bool? ?? false,
  );

  ChatPeer copyWith({bool? isOnline}) => ChatPeer(
    id: id,
    username: username,
    displayName: displayName,
    avatar: avatar,
    isOnline: isOnline ?? this.isOnline,
    lastSeenAt: lastSeenAt,
    isPremium: isPremium,
  );
}
