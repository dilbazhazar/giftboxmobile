abstract final class AppRoutes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const welcome = '/welcome';
  static const completeProfile = '/complete-profile';
  static const locationPermission = '/location-permission';

  /// Asked once, of accounts older than the question. Registration collects
  /// it now, so nobody signing up today ever reaches this.
  static const genderQuestion = '/who';

  // Bottom-navigation branches.
  static const map = '/map';
  static const discover = '/discover';
  static const messages = '/messages';
  static const profile = '/profile';

  /// The four branches of the shell.
  static const shellTabs = {map, discover, messages, profile};

  /// Whether a route is a tab rather than a screen to stack.
  ///
  /// A branch of the bottom-navigation shell has to be switched to with
  /// `go`, never `push`: pushing one puts a second shell on top of the first
  /// and the tab bar underneath stops responding, which reads as the whole
  /// app freezing. Anything arriving from outside — a tapped notification, a
  /// scanned link — has only a string to work with, so the decision lives
  /// here where every such caller can ask.
  static bool isShellTab(String route) => shellTabs.contains(route);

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
  static const referral = '/settings/referral';
  static const premium = '/premium';

  /// The subscription, as the server knows it, and the door to Apple's
  /// controls. TestFlight's sandbox subscriptions show here too.
  static const manageSubscription = '/premium/manage';

  /// The seven-day run. Its own screen rather than a sheet, because it is
  /// a board and a board needs room.
  static const dailyRewards = '/rewards';

  /// The shop. Its own screen rather than a sheet inside the run,
  /// because a page that takes money has to carry its own terms.
  static const buyGiftCoins = '/rewards/buy';

  /// Who has looked at the reader's own profile. Never anybody
  /// else's — the feature is that it is private to the person being
  /// looked at, and a route that took an id would undo that.
  static const visitors = '/profile/visitors';

  /// Someone else's profile.
  static String person(String id) => '/people/$id';
  static const personPattern = '/people/:id';
  static const notifications = '/notifications';

  static String giftbox(String id) => '/giftbox/$id';
  static const giftboxPattern = '/giftbox/:id';

  /// Everyone who opened one. Only its owner is ever routed here.
  static String giftboxViewers(String id) => '/giftbox/$id/viewers';
  static const giftboxViewersPattern = '/giftbox/:id/viewers';

  static String chat(String id) => '/chat/$id';
  static const chatPattern = '/chat/:id';

  /// A Post, addressed by its author as well as itself. The author is what
  /// lets the screen share like state with the grid it was opened from.
  static String post(String authorId, String id) => '/posts/$authorId/$id';
  static const postPattern = '/posts/:authorId/:id';

  static const createPost = '/posts/new';
}
