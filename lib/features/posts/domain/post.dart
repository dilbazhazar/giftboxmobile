import 'package:flutter/foundation.dart';

import '../../media/domain/media.dart';

/// The one shape every Post is stored and shown in.
///
/// Fixed rather than free, and fixed at 4:5 rather than square, for the reason
/// Instagram settled on the same frame: a grid of mixed aspect ratios reads as
/// broken instead of varied, and a feed that changes height between posts
/// makes the scroll feel unsteady. The crop happens before the upload, and the
/// server checks the result — a rule the client alone enforces is a rule an
/// attacker does not have to follow.
abstract final class PostFormat {
  static const double aspectRatio = 4 / 5;

  /// 1080x1350 — what the frame comes to at the width phones deliver.
  static const int outputWidth = 1080;
  static const int outputHeight = 1350;

  static const int minMedia = 1;
  static const int maxMedia = 10;
  static const int maxCaptionLength = 2200;

  /// How many Posts one account may publish in a rolling day. Mirrors the
  /// server's rule so the message can name the number; the server's copy is
  /// the one that decides.
  static const int dailyLimit = 50;

  /// The grid is square while the photo is not, so tiles centre-crop. That is
  /// the trade Instagram makes too: a uniform grid is worth losing the top and
  /// bottom slivers of a thumbnail.
  static const double gridAspectRatio = 1;
}

/// Whoever published a Post, as much of them as the card needs.
@immutable
class PostAuthor {
  const PostAuthor({
    required this.id,
    required this.username,
    this.displayName,
    this.avatar,
    this.isPremium = false,
  });

  final String id;
  final String username;
  final String? displayName;
  final Media? avatar;
  final bool isPremium;

  String get name => displayName?.isNotEmpty == true ? displayName! : username;

  factory PostAuthor.fromJson(Map<String, dynamic> json) => PostAuthor(
    id: json['id'] as String,
    username: json['username'] as String? ?? '',
    displayName: json['displayName'] as String?,
    avatar: json['avatar'] == null
        ? null
        : Media.fromJson(json['avatar'] as Map<String, dynamic>),
    isPremium: json['isPremium'] as bool? ?? false,
  );
}

/// Profile-bound, permanent content.
///
/// A Post is NOT a Giftbox: it has no location, no radius and no 24-hour
/// lifetime. One is found in the world, the other is kept.
@immutable
class Post {
  const Post({
    required this.id,
    required this.author,
    required this.media,
    required this.createdAt,
    this.caption,
    this.likeCount = 0,
    this.likedByMe = false,
    this.isMine = false,
  });

  final String id;
  final PostAuthor author;

  /// One to ten photos, in the order the author chose.
  final List<Media> media;

  final DateTime createdAt;
  final String? caption;
  final int likeCount;

  /// Answered by the server. A heart that stays filled only until the app is
  /// reinstalled is not a record of anything.
  final bool likedByMe;

  final bool isMine;

  Media? get cover => media.isEmpty ? null : media.first;
  bool get hasCarousel => media.length > 1;

  Post copyWith({int? likeCount, bool? likedByMe}) => Post(
    id: id,
    author: author,
    media: media,
    createdAt: createdAt,
    caption: caption,
    likeCount: likeCount ?? this.likeCount,
    likedByMe: likedByMe ?? this.likedByMe,
    isMine: isMine,
  );

  factory Post.fromJson(Map<String, dynamic> json) => Post(
    id: json['id'] as String,
    author: PostAuthor.fromJson(json['author'] as Map<String, dynamic>),
    media: (json['media'] as List<dynamic>? ?? const [])
        .map((e) => Media.fromJson(e as Map<String, dynamic>))
        .toList(),
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    caption: json['caption'] as String?,
    likeCount: json['likeCount'] as int? ?? 0,
    likedByMe: json['likedByMe'] as bool? ?? false,
    isMine: json['isMine'] as bool? ?? false,
  );

  @override
  bool operator ==(Object other) => other is Post && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// One page of a wall, plus where the next one starts.
@immutable
class PostPage {
  const PostPage({required this.items, this.nextCursor});

  final List<Post> items;
  final String? nextCursor;

  bool get hasMore => nextCursor != null;

  factory PostPage.fromJson(Map<String, dynamic> json) => PostPage(
    items: (json['items'] as List<dynamic>? ?? const [])
        .map((e) => Post.fromJson(e as Map<String, dynamic>))
        .toList(),
    nextCursor: json['nextCursor'] as String?,
  );
}
