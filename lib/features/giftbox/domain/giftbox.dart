import '../../media/domain/media.dart';
import '../../friends/domain/friend_models.dart';

/// A Giftbox as returned by the map / discover endpoints.
///
/// A Giftbox is never addressed to a particular person: anyone standing inside
/// the access radius may open it. There is likewise no type or category field —
/// it is one or two photos plus an optional caption at an immutable location.
/// See mvp.md §2.2.
class Giftbox {
  const Giftbox({
    required this.id,
    required this.creator,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
    required this.expiresAt,
    required this.distanceMeters,
    required this.canOpen,
    this.media = const [],
    this.caption,
    this.iconId = 'basic',
    this.isPremiumCreator = false,
    this.viewersLocked = false,
    this.isMine = false,
    this.viewCount = 0,
    this.viewers = const [],
  });

  /// A Giftbox carries at least one and at most two photos.
  static const int minMedia = 1;
  static const int maxMedia = 2;

  final String id;
  final GiftboxCreator creator;

  /// Coordinates may be server-obfuscated for boxes the user cannot open yet;
  /// the authoritative coordinate never leaves the backend.
  final double latitude;
  final double longitude;

  final DateTime createdAt;
  final DateTime expiresAt;

  /// Server-computed distance from the requester.
  final int distanceMeters;

  /// Server-computed authorization. The client renders it but the real check
  /// happens again on `POST /giftboxes/{id}/open`.
  final bool canOpen;

  /// One or two photos, in the order they were added.
  final List<Media> media;

  final String? caption;
  final String iconId;
  final bool isPremiumCreator;

  /// The owner may see how many opened it but not which. Only ever true on
  /// your own Giftbox — nobody else is shown the list at all.
  final bool viewersLocked;

  /// True when the current user created this Giftbox.
  final bool isMine;

  /// Reach analytics belong to the creator alone — the API omits them for
  /// everybody else, so these stay at their empty defaults.
  final int viewCount;
  final List<GiftboxViewer> viewers;

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  Duration get remaining => expiresAt.difference(DateTime.now());

  factory Giftbox.fromJson(Map<String, dynamic> json) => Giftbox(
    id: json['id'] as String,
    creator: GiftboxCreator.fromJson(json['creator'] as Map<String, dynamic>),
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    expiresAt: DateTime.parse(json['expiresAt'] as String).toLocal(),
    distanceMeters: json['distanceMeters'] as int? ?? 0,
    canOpen: json['canOpen'] as bool? ?? false,
    media: (json['media'] as List<dynamic>? ?? const [])
        .map((e) => Media.fromJson(e as Map<String, dynamic>))
        .toList(),
    caption: json['caption'] as String?,
    iconId: json['iconId'] as String? ?? 'basic',
    isPremiumCreator: json['isPremiumCreator'] as bool? ?? false,
    viewersLocked: json['viewersLocked'] as bool? ?? false,
    isMine: json['isMine'] as bool? ?? false,
    viewCount: json['viewCount'] as int? ?? 0,
    viewers: (json['viewers'] as List<dynamic>? ?? const [])
        .map((e) => GiftboxViewer.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class GiftboxCreator {
  const GiftboxCreator({
    required this.id,
    required this.username,
    this.displayName,
    this.avatar,
    this.isFriend = false,
    this.state = FriendshipState.none,
  });

  final String id;
  final String username;
  final String? displayName;
  final Media? avatar;
  final bool isFriend;

  /// The whole relationship, so the finder's button can show all four of its
  /// faces rather than only "add" and "added".
  final FriendshipState state;

  factory GiftboxCreator.fromJson(Map<String, dynamic> json) => GiftboxCreator(
    id: json['id'] as String,
    username: json['username'] as String,
    displayName: json['displayName'] as String?,
    avatar: json['avatar'] == null
        ? null
        : Media.fromJson(json['avatar'] as Map<String, dynamic>),
    state: friendshipStateFromWire(json['state'] as String?),
    isFriend: json['isFriend'] as bool? ?? false,
  );
}

/// Someone who opened a Giftbox. Only ever returned to that Giftbox's creator.
/// Somebody who opened a Giftbox.
///
/// [id] and [username] are absent together when [hidden] is true: a free owner
/// is told that somebody opened it and when, and is not told who. The server
/// withholds it rather than the app covering it up, so there is nothing in the
/// response to read around.
class GiftboxViewer {
  const GiftboxViewer({
    required this.openedAt,
    this.id,
    this.username,
    this.displayName,
    this.avatar,
    this.isPremium = false,
    this.hidden = false,
  });

  final String? id;
  final String? username;

  /// The name they chose. The username is the handle underneath it — a
  /// person recognises a face and a name, and reads a handle only to be
  /// sure.
  final String? displayName;
  final DateTime openedAt;
  final Media? avatar;
  final bool isPremium;

  /// True when the server withheld who this is.
  final bool hidden;

  factory GiftboxViewer.fromJson(Map<String, dynamic> json) => GiftboxViewer(
    id: json['id'] as String?,
    username: json['username'] as String?,
    displayName: json['displayName'] as String?,
    openedAt: DateTime.parse(json['openedAt'] as String).toLocal(),
    avatar: json['avatar'] == null
        ? null
        : Media.fromJson(json['avatar'] as Map<String, dynamic>),
    isPremium: json['isPremium'] as bool? ?? false,
    hidden: json['hidden'] as bool? ?? false,
  );
}

/// Server-configured marker artwork. New premium icons must not require a
/// Flutter release, so the catalogue is fetched from `/api/v1/icons/giftbox`.
class GiftboxIcon {
  const GiftboxIcon({
    required this.id,
    required this.name,
    required this.assetUrl,
    this.isPremium = false,
    this.genderScope = 'None',
  });

  final String id;
  final String name;
  final String assetUrl;
  final bool isPremium;
  final String genderScope;

  factory GiftboxIcon.fromJson(Map<String, dynamic> json) => GiftboxIcon(
    id: json['id'] as String,
    name: json['name'] as String,
    assetUrl: json['assetUrl'] as String? ?? '',
    isPremium: json['isPremium'] as bool? ?? false,
    genderScope: json['genderScope'] as String? ?? 'None',
  );
}
