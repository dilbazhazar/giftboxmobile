/// Backend errors arrive as RFC7807 Problem Details with a stable `code`.
/// The UI maps [code] to a localized message; [message] is only a fallback.
class AppException implements Exception {
  const AppException({
    required this.code,
    this.message,
    this.statusCode,
    this.traceId,
  });

  final String code;
  final String? message;
  final int? statusCode;
  final String? traceId;

  static const network = AppException(code: 'NETWORK_ERROR');
  static const unauthorized = AppException(
    code: 'UNAUTHORIZED',
    statusCode: 401,
  );
  static const unknown = AppException(code: 'UNKNOWN_ERROR');

  @override
  String toString() => 'AppException($code, status: $statusCode)';
}

/// Well-known backend error codes referenced by the UI.
abstract final class AppErrorCodes {
  static const giftboxOutOfRange = 'GIFTBOX_OUT_OF_RANGE';
  static const giftboxExpired = 'GIFTBOX_EXPIRED';
  static const giftboxNotFound = 'GIFTBOX_NOT_FOUND';
  static const rateLimited = 'RATE_LIMITED';
  static const blocked = 'USER_BLOCKED';
  static const messageNotAllowed = 'MESSAGE_NOT_ALLOWED';

  /// The user backed out of the provider flow. Not an error to surface.
  static const signInCanceled = 'SIGN_IN_CANCELED';

  /// Client ids / SHA-1 / consent screen do not line up. Worth showing
  /// explicitly, because it otherwise looks like a silent failure.
  static const signInConfiguration = 'SIGN_IN_CONFIGURATION';

  static const signInFailed = 'SIGN_IN_FAILED';

  /// The identity is valid but no Giftbox account exists for it yet.
  static const registrationRequired = 'REGISTRATION_REQUIRED';

  /// Uniqueness constraints. One phone number, one handle, one account.
  static const phoneAlreadyRegistered = 'PHONE_ALREADY_REGISTERED';
  static const usernameTaken = 'USERNAME_TAKEN';

  /// Deleting an account requires proving ownership again.
  static const reauthenticationFailed = 'REAUTHENTICATION_FAILED';

  /// A live relationship already exists between the two users, so a second
  /// request would be a duplicate.
  static const friendRequestExists = 'FRIEND_REQUEST_EXISTS';
  static const userNotFound = 'USER_NOT_FOUND';
  static const friendRequestDeclined = 'FRIEND_REQUEST_DECLINED';
  static const alreadyFriends = 'ALREADY_FRIENDS';

  /// The question an account answers once. A second answer is refused by the
  /// server, so the app never offers one.
  static const genderAlreadySet = 'GENDER_ALREADY_SET';

  /// Not enough GiftCoins for the swipe. The way out is the shop, not a
  /// retry, so this is the one balance error worth its own screen.
  static const giftCoinsInsufficient = 'GIFTCOINS_INSUFFICIENT';

  /// The receipt did not verify, or named a product the store has never
  /// heard of. Both are dead ends the user cannot retry out of.
  static const purchaseInvalid = 'PURCHASE_INVALID';
  static const purchaseUnknownProduct = 'PURCHASE_UNKNOWN_PRODUCT';

  /// The same Apple subscription restored onto a different Giftbox account.
  /// First claim wins.
  static const purchaseOwnedElsewhere = 'PURCHASE_OWNED_ELSEWHERE';

  /// Discover was asked for something the map already reaches. Only ever a
  /// stale card in somebody's hand; the app re-deals rather than explaining.
  static const discoverTooClose = 'DISCOVER_TOO_CLOSE';
}
