/// Environment configuration.
///
/// Values are compile-time overridable so CI (Codemagic) can point a build at
/// staging or production without a code change:
///
/// ```
/// flutter build ipa --dart-define=API_BASE_URL=https://backend-cti.dropgiftbox.com
/// ```
enum AppEnvironment { development, staging, production }

abstract final class AppConfig {
  static const String _envName = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static AppEnvironment get environment => switch (_envName) {
    'production' => AppEnvironment.production,
    'staging' => AppEnvironment.staging,
    _ => AppEnvironment.development,
  };

  /// REST API host.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://backend-cti.dropgiftbox.com',
  );

  /// SignalR / WebSocket host (separate origin from the REST API).
  static const String realtimeBaseUrl = String.fromEnvironment(
    'REALTIME_BASE_URL',
    defaultValue: 'https://backend-ws.dropgiftbox.com',
  );

  static const String apiVersionPrefix = '/api/v1';

  static String get apiUrl => '$apiBaseUrl$apiVersionPrefix';

  /// SignalR chat hub endpoint.
  static String get chatHubUrl => '$realtimeBaseUrl/hubs/chat';

  /// Friends, messages and posts are still served from in-memory fixtures:
  /// those endpoints do not exist yet. Giftboxes, media and auth have their
  /// own flags and are already live.
  static const bool useMockData = bool.fromEnvironment(
    'USE_MOCK_DATA',
    defaultValue: true,
  );

  /// Giftboxes, the map and media come from the API.
  static const bool useLiveGiftboxes = bool.fromEnvironment(
    'USE_LIVE_GIFTBOXES',
    defaultValue: true,
  );

  /// Friends, conversations and the realtime hub come from the API.
  static const bool useLiveSocial = bool.fromEnvironment(
    'USE_LIVE_SOCIAL',
    defaultValue: true,
  );

  /// Authentication is live independently of the rest: the backend verifies
  /// the Google ID token, owns the account and issues our own JWTs. Sign-in is
  /// real even while the map is still fixtures.
  static const bool useLiveAuth = bool.fromEnvironment(
    'USE_LIVE_AUTH',
    defaultValue: true,
  );

  /// Google Sign-In client identifiers, taken from the Firebase project
  /// `giftbox-8c960`. These are public identifiers, not secrets — they are
  /// already shipped inside google-services.json and GoogleService-Info.plist.
  ///
  /// The *server* client id is the one the backend validates the ID token
  /// against; getting it wrong is the classic "sign-in silently fails" cause.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '332167450914-1avmavrmk1s3ld8u60kpr8op9ake0eui.apps.googleusercontent.com',
  );

  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue:
        '332167450914-n3bd58k0vefmfmeqo9267t6abhjnm1t6.apps.googleusercontent.com',
  );

  /// Cloudflare Images account hash — a *public* identifier that appears in
  /// every delivery URL. The API token is a separate secret and stays on the
  /// backend; it must never be compiled into the app.
  static const String cloudflareAccountHash = String.fromEnvironment(
    'CF_ACCOUNT_HASH',
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
}
