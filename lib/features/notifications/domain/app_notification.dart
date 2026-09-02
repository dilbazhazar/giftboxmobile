import 'package:flutter/foundation.dart';

import '../../media/domain/media.dart';

/// What happened.
///
/// The server sends the type and the ids; the sentence is written here,
/// because only the client knows what language the reader reads.
enum NotificationKind {
  friendRequest('FRIENDREQUEST'),
  friendAccepted('FRIENDACCEPTED'),
  messageRequest('MESSAGEREQUEST'),
  postLiked('POSTLIKED'),
  giftboxOpened('GIFTBOXOPENED'),
  referralJoined('REFERRALJOINED'),

  /// A kind this build does not know. An older app must show something
  /// sensible when the server learns a new one, not crash or drop the row.
  unknown('');

  const NotificationKind(this.wireValue);

  final String wireValue;

  static NotificationKind fromWire(String? value) =>
      NotificationKind.values.firstWhere(
        (kind) => kind.wireValue == value,
        orElse: () => NotificationKind.unknown,
      );
}

@immutable
class NotificationActor {
  const NotificationActor({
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

  factory NotificationActor.fromJson(Map<String, dynamic> json) =>
      NotificationActor(
        id: json['id'] as String,
        username: json['username'] as String? ?? '',
        displayName: json['displayName'] as String?,
        avatar: json['avatar'] == null
            ? null
            : Media.fromJson(json['avatar'] as Map<String, dynamic>),
        isPremium: json['isPremium'] as bool? ?? false,
      );
}

/// One line in the list.
///
/// Several events can arrive as one line — twenty-four likes on one photo are
/// one thing that happened to the reader, not twenty-four things.
@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.actors,
    required this.actorCount,
    required this.createdAt,
    required this.isUnread,
    this.targetId,
    this.targetPreview,
  });

  final String id;
  final NotificationKind kind;

  /// The most recent few faces, newest first.
  final List<NotificationActor> actors;

  /// How many people there were altogether, which is what "and 22 others"
  /// counts.
  final int actorCount;

  final DateTime createdAt;
  final bool isUnread;

  /// The Post, Giftbox or conversation it happened to.
  final String? targetId;

  /// The thumbnail shown on the right, where the thing has a picture.
  final Media? targetPreview;

  NotificationActor? get actor => actors.isEmpty ? null : actors.first;

  /// How many are hidden behind the named ones.
  int get othersCount => actorCount - actors.length;

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String,
        kind: NotificationKind.fromWire(json['type'] as String?),
        actors: (json['actors'] as List<dynamic>? ?? const [])
            .map((e) => NotificationActor.fromJson(e as Map<String, dynamic>))
            .toList(),
        actorCount: json['actorCount'] as int? ?? 0,
        createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
        isUnread: json['isUnread'] as bool? ?? false,
        targetId: json['targetId'] as String?,
        targetPreview: json['targetPreview'] == null
            ? null
            : Media.fromJson(json['targetPreview'] as Map<String, dynamic>),
      );

  @override
  bool operator ==(Object other) => other is AppNotification && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

@immutable
class NotificationPage {
  const NotificationPage({
    required this.items,
    this.nextCursor,
    this.unreadCount = 0,
  });

  final List<AppNotification> items;
  final String? nextCursor;
  final int unreadCount;

  bool get hasMore => nextCursor != null;

  factory NotificationPage.fromJson(Map<String, dynamic> json) =>
      NotificationPage(
        items: (json['items'] as List<dynamic>? ?? const [])
            .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
            .toList(),
        nextCursor: json['nextCursor'] as String?,
        unreadCount: json['unreadCount'] as int? ?? 0,
      );
}

/// Which day's heading a line belongs under.
enum NotificationDay { today, yesterday, thisWeek, earlier }

extension NotificationDayOf on AppNotification {
  NotificationDay dayRelativeTo(DateTime now) {
    final midnight = DateTime(now.year, now.month, now.day);
    final age = midnight.difference(
      DateTime(createdAt.year, createdAt.month, createdAt.day),
    );

    if (age.inDays <= 0) return NotificationDay.today;
    if (age.inDays == 1) return NotificationDay.yesterday;
    if (age.inDays <= 7) return NotificationDay.thisWeek;
    return NotificationDay.earlier;
  }
}
