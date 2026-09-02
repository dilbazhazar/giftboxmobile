import '../../media/domain/media.dart';
import 'gender.dart';

/// The authenticated user as exposed by the API. Never contains email/phone of
/// *other* users — only the current session owner sees their own contact data.
class AppUser {
  const AppUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.friendCode,
    this.email,
    this.phoneNumber,
    this.avatar,
    this.bio,
    this.isPremium = false,
    this.postCount = 0,
    this.friendCount = 0,
    this.giftboxCount = 0,
    this.sharesPresence = true,
    this.gender,
    this.birthDate,
    this.provider,
  });

  final String id;
  final String username;
  final String displayName;
  final String friendCode;

  /// Own contact details. These are never returned for other profiles.
  final String? email;

  /// E.164, e.g. `+905551234567`. Collected during registration.
  final String? phoneNumber;

  /// The profile photo, whatever it is currently backed by.
  final Media? avatar;

  /// A line under the name, at most [maxBioLength] characters.
  final String? bio;

  /// Short on purpose: the bio sits beside the photo and above the grid, and
  /// a paragraph there pushes the person's actual work off the screen. The
  /// server enforces the same number.
  static const int maxBioLength = 20;

  /// Server-derived entitlement. The client only renders it — it never sends
  /// this value back as authority for radius or icon access.
  final bool isPremium;

  final int postCount;
  final int friendCount;
  final int giftboxCount;

  /// Whether this account's online status is shared.
  ///
  /// Symmetric: with it off you are not shown as online and you are not told
  /// about anyone else. The server enforces both halves; the client honours
  /// the second one too so a stale event cannot slip through.
  final bool sharesPresence;

  /// Which half of the map this account is listed under.
  ///
  /// Null means nobody has asked yet — an account older than the question.
  /// The router treats that as a thing to be answered before the map opens,
  /// rather than guessing, because a guess written down looks exactly like an
  /// answer afterwards.
  final Gender? gender;

  /// Given once, at registration, and never asked again.
  ///
  /// Shown in the profile because a person should be able to see what the app
  /// holds about them, and not editable there because an age gate somebody can
  /// edit their way past is not a gate. Changing it is a support request.
  ///
  /// Null for accounts older than the question, the same way [gender] is.
  final DateTime? birthDate;

  /// Which door the account came through — 'GOOGLE' or 'APPLE'. Needed the
  /// one time something must be proven again: deletion reopens this door.
  final String? provider;

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as String,
    username: json['username'] as String,
    displayName: json['displayName'] as String? ?? json['username'] as String,
    friendCode: json['friendCode'] as String? ?? '',
    email: json['email'] as String?,
    phoneNumber: json['phoneNumber'] as String?,
    avatar: json['avatar'] == null
        ? null
        : Media.fromJson(json['avatar'] as Map<String, dynamic>),
    bio: json['bio'] as String?,
    isPremium: json['isPremium'] as bool? ?? false,
    postCount: json['postCount'] as int? ?? 0,
    friendCount: json['friendCount'] as int? ?? 0,
    giftboxCount: json['giftboxCount'] as int? ?? 0,
    sharesPresence: json['sharesPresence'] as bool? ?? true,
    gender: Gender.fromWire(json['gender'] as String?),
    birthDate: DateTime.tryParse(json['birthDate'] as String? ?? ''),
    provider: json['provider'] as String?,
  );

  AppUser copyWith({
    String? displayName,
    String? bio,
    Media? avatar,
    String? phoneNumber,
    bool? isPremium,
    Gender? gender,
  }) => AppUser(
    id: id,
    username: username,
    displayName: displayName ?? this.displayName,
    friendCode: friendCode,
    email: email,
    phoneNumber: phoneNumber ?? this.phoneNumber,
    avatar: avatar ?? this.avatar,
    bio: bio ?? this.bio,
    isPremium: isPremium ?? this.isPremium,
    postCount: postCount,
    friendCount: friendCount,
    giftboxCount: giftboxCount,
    sharesPresence: sharesPresence,
    gender: gender ?? this.gender,
    birthDate: birthDate,
    provider: provider,
  );
}
