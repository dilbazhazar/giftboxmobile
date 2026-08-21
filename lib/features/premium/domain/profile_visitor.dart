import '../../media/domain/media.dart';

/// Somebody who opened your profile.
///
/// The identity fields are nullable together, and [hidden] says why. A free
/// account is told that somebody looked and when, and is not told who — the
/// server never sends it, so there is nothing here to un-blur. The blur in the
/// list is a picture of that absence rather than a cover over an answer.
class ProfileVisitor {
  const ProfileVisitor({
    required this.visits,
    required this.lastViewedAt,
    required this.hidden,
    this.id,
    this.username,
    this.displayName,
    this.avatar,
    this.isPremium = false,
  });

  final String? id;
  final String? username;
  final String? displayName;
  final Media? avatar;
  final bool isPremium;

  /// How many times this person has looked, in total.
  final int visits;

  final DateTime lastViewedAt;

  /// True when the server withheld who this is.
  final bool hidden;

  String get name =>
      displayName?.isNotEmpty == true ? displayName! : (username ?? '');

  factory ProfileVisitor.fromJson(Map<String, dynamic> json) => ProfileVisitor(
    id: json['id'] as String?,
    username: json['username'] as String?,
    displayName: json['displayName'] as String?,
    avatar: json['avatar'] == null
        ? null
        : Media.fromJson(json['avatar'] as Map<String, dynamic>),
    isPremium: json['isPremium'] as bool? ?? false,
    visits: json['visits'] as int? ?? 1,
    lastViewedAt: DateTime.parse(json['lastViewedAt'] as String).toLocal(),
    hidden: json['hidden'] as bool? ?? false,
  );
}

/// Who has been looking, as much of it as the reader may see.
class ProfileVisitors {
  const ProfileVisitors({
    required this.uniqueVisitors,
    required this.totalVisits,
    required this.items,
    required this.hiddenCount,
    required this.locked,
  });

  /// Distinct people, ever.
  final int uniqueVisitors;

  /// Every visit, repeats included.
  final int totalVisits;

  final List<ProfileVisitor> items;

  /// How many more there are beyond [items]. Zero once unlocked.
  final int hiddenCount;

  /// Whether identities are being withheld.
  final bool locked;

  static const empty = ProfileVisitors(
    uniqueVisitors: 0,
    totalVisits: 0,
    items: [],
    hiddenCount: 0,
    locked: true,
  );

  factory ProfileVisitors.fromJson(Map<String, dynamic> json) =>
      ProfileVisitors(
        uniqueVisitors: json['uniqueVisitors'] as int? ?? 0,
        totalVisits: json['totalVisits'] as int? ?? 0,
        items: (json['items'] as List<dynamic>? ?? const [])
            .map((e) => ProfileVisitor.fromJson(e as Map<String, dynamic>))
            .toList(),
        hiddenCount: json['hiddenCount'] as int? ?? 0,
        locked: json['locked'] as bool? ?? true,
      );
}

/// What is left of today, and when it comes back.
class Allowance {
  const Allowance({
    required this.isPremium,
    required this.friendRequestsUsed,
    required this.friendRequestsLimit,
    required this.newConversationsUsed,
    required this.newConversationsLimit,
    required this.openConversations,
    required this.openConversationsLimit,
    required this.resetsAt,
  });

  final bool isPremium;
  final int friendRequestsUsed;
  final int friendRequestsLimit;
  final int newConversationsUsed;
  final int newConversationsLimit;
  final int openConversations;
  final int openConversationsLimit;

  /// An instant, not a wall-clock time. The day turns in Turkey; the reader
  /// may not be there, and should be told when that is for them.
  final DateTime resetsAt;

  int get friendRequestsLeft =>
      (friendRequestsLimit - friendRequestsUsed).clamp(0, friendRequestsLimit);

  factory Allowance.fromJson(Map<String, dynamic> json) => Allowance(
    isPremium: json['isPremium'] as bool? ?? false,
    friendRequestsUsed: json['friendRequestsUsed'] as int? ?? 0,
    friendRequestsLimit: json['friendRequestsLimit'] as int? ?? 0,
    newConversationsUsed: json['newConversationsUsed'] as int? ?? 0,
    newConversationsLimit: json['newConversationsLimit'] as int? ?? 0,
    openConversations: json['openConversations'] as int? ?? 0,
    openConversationsLimit: json['openConversationsLimit'] as int? ?? 0,
    resetsAt: DateTime.parse(json['resetsAt'] as String).toLocal(),
  );
}
