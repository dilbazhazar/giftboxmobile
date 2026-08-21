import '../../media/domain/media.dart';

enum FriendshipState {
  none,
  pendingOutgoing,
  pendingIncoming,
  friends,
  blocked,
}

class Friend {
  const Friend({
    required this.id,
    required this.username,
    required this.displayName,
    this.avatar,
    this.state = FriendshipState.friends,
    this.isOnline = false,
    this.mutualCount = 0,
    this.isPremium = false,
  });

  final String id;
  final String username;
  final String displayName;
  final Media? avatar;
  final FriendshipState state;
  final bool isOnline;
  final int mutualCount;
  final bool isPremium;

  factory Friend.fromJson(Map<String, dynamic> json) => Friend(
    id: json['id'] as String,
    username: json['username'] as String? ?? '',
    displayName:
        json['displayName'] as String? ?? json['username'] as String? ?? '',
    avatar: json['avatar'] == null
        ? null
        : Media.fromJson(json['avatar'] as Map<String, dynamic>),
    state: friendshipStateFromWire(json['state'] as String?),
    isOnline: json['isOnline'] as bool? ?? false,
    mutualCount: json['mutualCount'] as int? ?? 0,
    isPremium: json['isPremium'] as bool? ?? false,
  );

  Friend copyWith({bool? isOnline, FriendshipState? state}) => Friend(
    id: id,
    username: username,
    displayName: displayName,
    avatar: avatar,
    state: state ?? this.state,
    isOnline: isOnline ?? this.isOnline,
    mutualCount: mutualCount,
    isPremium: isPremium,
  );
}

FriendshipState friendshipStateFromWire(String? value) => switch (value) {
  'OUTGOING_PENDING' => FriendshipState.pendingOutgoing,
  'INCOMING_PENDING' => FriendshipState.pendingIncoming,
  'ACCEPTED' => FriendshipState.friends,
  'BLOCKED' => FriendshipState.blocked,
  _ => FriendshipState.none,
};
