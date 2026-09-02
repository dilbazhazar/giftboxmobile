namespace Giftbox.Application.Errors;

/// <summary>
/// Stable error codes shared with the client. The client never parses
/// messages — it switches on these.
/// </summary>
public static class ErrorCodes
{
    public const string RegistrationRequired = "REGISTRATION_REQUIRED";
    public const string InvalidIdToken = "INVALID_ID_TOKEN";
    public const string PhoneAlreadyRegistered = "PHONE_ALREADY_REGISTERED";
    public const string UsernameTaken = "USERNAME_TAKEN";
    public const string UsernameInvalid = "USERNAME_INVALID";
    public const string PhoneInvalid = "PHONE_INVALID";
    public const string DisplayNameInvalid = "DISPLAY_NAME_INVALID";
    public const string BioTooLong = "BIO_TOO_LONG";
    public const string DeviceTokenInvalid = "DEVICE_TOKEN_INVALID";
    public const string AccountAlreadyExists = "ACCOUNT_ALREADY_EXISTS";
    public const string InvalidRefreshToken = "INVALID_REFRESH_TOKEN";
    public const string Unauthorized = "UNAUTHORIZED";
    public const string UserNotFound = "USER_NOT_FOUND";
    public const string UserSuspended = "USER_SUSPENDED";
    public const string RateLimited = "RATE_LIMITED";

    public const string GiftboxNotFound = "GIFTBOX_NOT_FOUND";
    public const string GiftboxExpired = "GIFTBOX_EXPIRED";
    public const string GiftboxOutOfRange = "GIFTBOX_OUT_OF_RANGE";
    public const string GiftboxMediaCount = "GIFTBOX_MEDIA_COUNT";
    public const string CaptionTooLong = "CAPTION_TOO_LONG";
    public const string InvalidCoordinates = "INVALID_COORDINATES";

    public const string FriendRequestExists = "FRIEND_REQUEST_EXISTS";
    public const string FriendRequestNotFound = "FRIEND_REQUEST_NOT_FOUND";
    public const string FriendRequestSelf = "FRIEND_REQUEST_SELF";
    public const string FriendRequestDeclined = "FRIEND_REQUEST_DECLINED";
    public const string AlreadyFriends = "ALREADY_FRIENDS";
    public const string NotFriends = "NOT_FRIENDS";
    public const string UserBlocked = "USER_BLOCKED";

    public const string ConversationNotFound = "CONVERSATION_NOT_FOUND";
    public const string MessageEmpty = "MESSAGE_EMPTY";
    public const string MessageTooLong = "MESSAGE_TOO_LONG";
    public const string MessageSelf = "MESSAGE_SELF";
    public const string ClientMessageIdInvalid = "CLIENT_MESSAGE_ID_INVALID";
    public const string MessagePolicyInvalid = "MESSAGE_POLICY_INVALID";
    public const string MessageNotFound = "MESSAGE_NOT_FOUND";
    public const string MessageNotAllowed = "MESSAGE_NOT_ALLOWED";
    public const string ReactionInvalid = "REACTION_INVALID";

    public const string ReportTargetInvalid = "REPORT_TARGET_INVALID";
    public const string ReportReasonInvalid = "REPORT_REASON_INVALID";
    public const string ReportNoteTooLong = "REPORT_NOTE_TOO_LONG";
    public const string ReportSelf = "REPORT_SELF";

    public const string GenderInvalid = "GENDER_INVALID";
    public const string GenderAlreadySet = "GENDER_ALREADY_SET";
    public const string GenderRequired = "GENDER_REQUIRED";

    public const string AdLimitReached = "AD_LIMIT_REACHED";
    public const string AdNotFound = "AD_NOT_FOUND";
    public const string AdTooFast = "AD_TOO_FAST";
    public const string AdNotVerified = "AD_NOT_VERIFIED";

    public const string BanReasonRequired = "BAN_REASON_REQUIRED";
    public const string ReportNotFound = "REPORT_NOT_FOUND";
    public const string AnnouncementInvalid = "ANNOUNCEMENT_INVALID";
    public const string ReferralSettingsInvalid = "REFERRAL_SETTINGS_INVALID";

    public const string ReauthRequired = "REAUTH_REQUIRED";
    public const string ReauthMismatch = "REAUTH_MISMATCH";

    public const string ReferralInvalid = "REFERRAL_INVALID";
    public const string ReferralExhausted = "REFERRAL_EXHAUSTED";

    public const string BirthDateInvalid = "BIRTHDATE_INVALID";
    public const string BirthDateTooYoung = "BIRTHDATE_TOO_YOUNG";

    public const string GiftCoinsInsufficient = "GIFTCOINS_INSUFFICIENT";

    // One code for every way a receipt can fail to verify, on purpose: a
    // server that says which check a forgery failed is a debugging aid for
    // the forger.
    public const string PurchaseInvalid = "PURCHASE_INVALID";
    public const string PurchaseUnknownProduct = "PURCHASE_UNKNOWN_PRODUCT";
    public const string PurchaseOwnedElsewhere = "PURCHASE_OWNED_ELSEWHERE";
    public const string DiscoverNoneLeft = "DISCOVER_NONE_LEFT";
    public const string DiscoverTooClose = "DISCOVER_TOO_CLOSE";

    public const string PostNotFound = "POST_NOT_FOUND";
    public const string PostMediaCount = "POST_MEDIA_COUNT";
    public const string PostAspectInvalid = "POST_ASPECT_INVALID";
    public const string PostDailyLimit = "POST_DAILY_LIMIT";
    public const string PostCaptionTooLong = "POST_CAPTION_TOO_LONG";

    public const string MediaNotFound = "MEDIA_NOT_FOUND";
    public const string MediaTypeInvalid = "MEDIA_TYPE_INVALID";
    public const string MediaTooLarge = "MEDIA_TOO_LARGE";
    public const string MediaAlreadyUploaded = "MEDIA_ALREADY_UPLOADED";
    public const string MediaUnsupported = "MEDIA_UNSUPPORTED";

    // What a free account runs out of. Each is a separate code because each
    // needs a different sentence and a different way out: one waits for
    // midnight, one waits for the reader to end a conversation, and one is not
    // about the reader at all.
    public const string FriendRequestDailyLimit = "FRIEND_REQUEST_DAILY_LIMIT";
    public const string ConversationDailyLimit = "CONVERSATION_DAILY_LIMIT";
    public const string PremiumRequired = "PREMIUM_REQUIRED";
    public const string RewardAlreadyClaimed = "REWARD_ALREADY_CLAIMED";
}

/// <summary>
/// An expected failure with a client-facing code, as opposed to a bug.
/// </summary>
public sealed class AppException : Exception
{
    public AppException(string code, int statusCode, string? detail = null)
        : base(detail ?? code)
    {
        Code = code;
        StatusCode = statusCode;
    }

    public string Code { get; }
    public int StatusCode { get; }

    public static AppException NotFound(string code, string? detail = null) =>
        new(code, StatusCodes404, detail);

    public static AppException Conflict(string code, string? detail = null) =>
        new(code, StatusCodes409, detail);

    public static AppException BadRequest(string code, string? detail = null) =>
        new(code, StatusCodes400, detail);

    public static AppException Unauthorized(string code, string? detail = null) =>
        new(code, StatusCodes401, detail);

    /// <summary>Authenticated, identified, and still not allowed.</summary>
    public static AppException Forbidden(string code, string? detail = null) =>
        new(code, StatusCodes403, detail);

    /// <summary>
    /// Allowed, but not this often.
    /// </summary>
    /// <remarks>
    /// Separate from the rate limiter in front of the endpoint: that one
    /// protects the server from bursts, this one is a product rule counted in
    /// the database, and a rule the user should be told about in words.
    /// </remarks>
    public static AppException TooManyRequests(string code, string? detail = null) =>
        new(code, StatusCodes429, detail);

    private const int StatusCodes400 = 400;
    private const int StatusCodes401 = 401;
    private const int StatusCodes403 = 403;
    private const int StatusCodes404 = 404;
    private const int StatusCodes409 = 409;
    private const int StatusCodes429 = 429;
}
