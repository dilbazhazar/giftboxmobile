/// Where a message from someone you do not know ends up.
///
/// The client renders the choice, but the rule is the *recipient's* and lives
/// on the server: `POST /messages` checks the recipient's policy, the
/// friendship, and both block directions before anything is delivered. A
/// client that lies about the policy changes nothing.
enum MessagePolicy {
  /// Anyone reaches the inbox directly.
  everyone('EVERYONE'),

  /// Friends reach the inbox; everyone else lands in requests.
  friendsOnly('FRIENDS_ONLY');

  const MessagePolicy(this.wireValue);

  /// The value the API exchanges, kept stable independently of the Dart name.
  final String wireValue;

  static MessagePolicy fromWire(String? value) =>
      MessagePolicy.values.firstWhere(
        (policy) => policy.wireValue == value,
        orElse: () => MessagePolicy.everyone,
      );
}

/// Lifecycle of a thread between two people.
enum ConversationKind {
  /// A normal conversation: either they are friends, or the recipient accepts
  /// messages from everyone, or a request was accepted.
  direct('DIRECT'),

  /// Waiting on the recipient. Not yet a conversation.
  request('REQUEST'),

  /// The recipient accepted; the thread has become [direct].
  requestAccepted('REQUEST_ACCEPTED'),

  /// The recipient refused. The sender is not told, and cannot retry.
  requestDeclined('REQUEST_DECLINED'),

  /// One side blocked the other.
  blocked('BLOCKED');

  const ConversationKind(this.wireValue);

  final String wireValue;

  static ConversationKind fromWire(String? value) =>
      ConversationKind.values.firstWhere(
        (kind) => kind.wireValue == value,
        orElse: () => ConversationKind.direct,
      );
}
