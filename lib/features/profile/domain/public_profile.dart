import '../../friends/domain/friend_models.dart';
import '../../media/domain/media.dart';

/// Someone else's profile, as anyone is allowed to see it.
///
/// Deliberately not [Friend] with extra fields: this is what the server sends
/// for a stranger, and it carries no email and no phone number precisely
/// because those are not part of a public profile.
class PublicProfile {
  const PublicProfile({
    required this.id,
    required this.username,
    required this.displayName,
    required this.state,
    this.avatar,
    this.bio,
    this.isPremium = false,
    this.friendCount = 0,
    this.giftboxCount = 0,
    this.postCount = 0,
  });

  final String id;
  final String username;
  final String displayName;
  final Media? avatar;
  final String? bio;
  final bool isPremium;

  /// Where the two of you stand, told from the caller's side.
  final FriendshipState state;

  final int friendCount;

  /// How many Giftboxes they have out right now.
  final int giftboxCount;

  final int postCount;

  factory PublicProfile.fromJson(Map<String, dynamic> json) => PublicProfile(
    id: json['id'] as String,
    username: json['username'] as String? ?? '',
    displayName:
        json['displayName'] as String? ?? json['username'] as String? ?? '',
    avatar: json['avatar'] == null
        ? null
        : Media.fromJson(json['avatar'] as Map<String, dynamic>),
    bio: json['bio'] as String?,
    isPremium: json['isPremium'] as bool? ?? false,
    state: friendshipStateFromWire(json['state'] as String?),
    friendCount: json['friendCount'] as int? ?? 0,
    giftboxCount: json['giftboxCount'] as int? ?? 0,
    postCount: json['postCount'] as int? ?? 0,
  );

  PublicProfile copyWith({FriendshipState? state}) => PublicProfile(
    id: id,
    username: username,
    displayName: displayName,
    avatar: avatar,
    bio: bio,
    isPremium: isPremium,
    state: state ?? this.state,
    friendCount: friendCount,
    giftboxCount: giftboxCount,
    postCount: postCount,
  );
}
