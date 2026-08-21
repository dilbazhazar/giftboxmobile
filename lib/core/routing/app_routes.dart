abstract final class AppRoutes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const welcome = '/welcome';
  static const completeProfile = '/complete-profile';
  static const locationPermission = '/location-permission';

  // Bottom-navigation branches.
  static const map = '/map';
  static const discover = '/discover';
  static const messages = '/messages';
  static const profile = '/profile';

  // Full-screen routes pushed above the shell.
  static const createGiftbox = '/create';
  static const friends = '/friends';

  /// The same screen, opened on the tab that has something to answer.
  ///
  /// A query parameter rather than a second route, because a push has
  /// only a string to say where it points — there is nowhere to hand a
  /// flag across.
  static const friendRequests = '/friends?tab=requests';
  static const settings = '/settings';
  static const profileSettings = '/settings/profile';
  static const privacySettings = '/settings/privacy';
  static const friendCode = '/profile/friend-code';
  static const premium = '/premium';

  /// Someone else's profile.
  static String person(String id) => '/people/$id';
  static const personPattern = '/people/:id';
  static const notifications = '/notifications';

  static String giftbox(String id) => '/giftbox/$id';
  static const giftboxPattern = '/giftbox/:id';

  static String chat(String id) => '/chat/$id';
  static const chatPattern = '/chat/:id';

  /// A Post, addressed by its author as well as itself. The author is what
  /// lets the screen share like state with the grid it was opened from.
  static String post(String authorId, String id) => '/posts/$authorId/$id';
  static const postPattern = '/posts/:authorId/:id';

  static const createPost = '/posts/new';
}
