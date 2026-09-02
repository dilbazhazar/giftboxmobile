// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Giftbox';

  @override
  String get onboardingTitle1 => 'There\'s a surprise nearby';

  @override
  String get onboardingBody1 =>
      'Giftbox lives on the map. Discover what people around you left behind.';

  @override
  String get onboardingTitle2 => 'Drop it where you stand';

  @override
  String get onboardingBody2 =>
      'A Giftbox is dropped at your exact current location. It can never be moved.';

  @override
  String get onboardingTitle3 => 'Gone in 24 hours';

  @override
  String get onboardingBody3 =>
      'Every Giftbox lives for 24 hours. Miss it and it\'s gone for good.';

  @override
  String get onboardingTitle4 => 'Meet and chat';

  @override
  String get onboardingBody4 =>
      'Send a friend request or a message to whoever left the Giftbox you opened.';

  @override
  String get skip => 'Skip';

  @override
  String get next => 'Next';

  @override
  String get start => 'Get started';

  @override
  String get welcomeTagline => 'Discover surprises around you';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get continueWithApple => 'Continue with Apple';

  @override
  String get continueWithEmail => 'Continue with email';

  @override
  String get termsNotice =>
      'By continuing you accept the Terms of Use and Privacy Policy.';

  @override
  String get signingIn => 'Signing in...';

  @override
  String get completeSignUpTitle => 'Complete your sign-up';

  @override
  String get completeSignUpBody =>
      'One last step. Your phone number keeps your account secure and makes it easier for friends to find you.';

  @override
  String get phoneNumber => 'Phone number';

  @override
  String get country => 'Country';

  @override
  String get searchCountry => 'Search country';

  @override
  String get completeSignUp => 'COMPLETE SIGN-UP';

  @override
  String phoneDigitsRequired(int count) {
    return 'Enter your $count-digit number';
  }

  @override
  String get phoneInvalid => 'Enter a valid phone number';

  @override
  String get cancelSignUpTitle => 'Discard sign-up?';

  @override
  String get cancelSignUpBody =>
      'If you leave now no account is created and nothing is kept.';

  @override
  String get cancelSignUpConfirm => 'Discard';

  @override
  String get cancelSignUpKeep => 'Keep going';

  @override
  String get errorSignInConfiguration =>
      'Google sign-in is not configured yet. Try again shortly.';

  @override
  String get errorSignInFailed => 'Could not sign in with Google';

  @override
  String signedInAs(String email) {
    return 'Signed in as $email';
  }

  @override
  String get fullName => 'Full name';

  @override
  String get fullNameHint => 'Your first and last name';

  @override
  String get fullNameRequired => 'Enter your first and last name';

  @override
  String get username => 'Username';

  @override
  String get usernameAvailable => 'Available';

  @override
  String get usernameTaken => 'That username is taken';

  @override
  String get usernameInvalid =>
      '3-20 characters; letters, digits and underscore';

  @override
  String get usernameHelp =>
      'Friends find you by this name. You can change it later.';

  @override
  String get phoneAlreadyRegistered =>
      'That number is already registered to another account';

  @override
  String get myProfile => 'My profile';

  @override
  String get emailAddress => 'Email address';

  @override
  String get cannotBeChanged => 'Cannot be changed';

  @override
  String get save => 'Save';

  @override
  String get saved => 'Saved';

  @override
  String get deleteAccount => 'Delete my account';

  @override
  String get deleteAccountWarningTitle => 'Permanently delete your account?';

  @override
  String get deleteAccountWarningBody =>
      'Your Giftboxes, posts, messages and friendships are permanently deleted. This cannot be undone.';

  @override
  String get deleteAccountConfirmHint =>
      'This cannot be undone. Are you sure you want to delete it?';

  @override
  String get deleteAccountContinue => 'Continue and verify';

  @override
  String get deleteAccountDone => 'Your account has been deleted';

  @override
  String get reauthenticationFailed =>
      'Verification failed. Sign in with the Google account that owns this profile.';

  @override
  String get deviceTheme => 'Device theme';

  @override
  String get deviceLanguage => 'Device language';

  @override
  String get account => 'Account';

  @override
  String get preferences => 'Preferences';

  @override
  String get reportGiftboxTitle => 'Report this Giftbox?';

  @override
  String get reportGiftboxBody =>
      'The content goes to our moderation team. Your report stays private.';

  @override
  String get reportReasonPrompt =>
      'Telling us what is wrong gets it looked at sooner.';

  @override
  String get reportReasonSpam => 'Spam or misleading';

  @override
  String get reportReasonNudity => 'Nudity or sexual content';

  @override
  String get reportReasonHarassment => 'Harassment or bullying';

  @override
  String get reportReasonHate => 'Hate speech';

  @override
  String get reportReasonViolence => 'Violence';

  @override
  String get reportReasonSelfHarm => 'Self-harm';

  @override
  String get reportReasonIllegal => 'Illegal content';

  @override
  String get reportReasonOther => 'Something else';

  @override
  String get reportSelf => 'You cannot report your own content';

  @override
  String get reportUserTitle => 'Report this person';

  @override
  String get reportSent => 'Report received';

  @override
  String get reportSentBody => 'We will review it and take action if needed.';

  @override
  String get friendRequestSent => 'Friend request sent';

  @override
  String get friendRequestFailed => 'Request could not be sent';

  @override
  String get friendRequestRetry => 'You can try again.';

  @override
  String get requestPending => 'Request sent';

  @override
  String get openFullScreen => 'Open image full screen';

  @override
  String get closeViewer => 'Close';

  @override
  String timeLeft(String time) {
    return '$time left';
  }

  @override
  String get blocked => 'Blocked';

  @override
  String get messageRequestsSetting => 'Message requests';

  @override
  String get messagePolicyEveryone => 'Everyone';

  @override
  String get messagePolicyEveryoneDetail => 'Anyone can message you directly.';

  @override
  String get messagePolicyFriends => 'Friends only';

  @override
  String get messagePolicyFriendsDetail =>
      'Friends message you directly, everyone else lands in requests.';

  @override
  String get messagePolicyExplainer =>
      'This decides where messages from people you do not know end up. Either way you decide before anyone can reach you.';

  @override
  String get tabDirect => 'Direct';

  @override
  String get tabRequests => 'Requests';

  @override
  String get acceptRequest => 'Accept';

  @override
  String get deleteRequest => 'Delete';

  @override
  String get blockUser => 'Block';

  @override
  String get reportUser => 'Report user';

  @override
  String get emptyRequestsTitle => 'No message requests yet';

  @override
  String get emptyRequestsBody =>
      'Messages from people who do not know you appear here. Nothing becomes a conversation until you accept.';

  @override
  String get emptyDirectTitle => 'No messages yet';

  @override
  String get emptyDirectBody =>
      'Open a Giftbox and write to whoever left it. Your conversations collect here.';

  @override
  String get requestAccepted => 'Request accepted';

  @override
  String get requestDeleted => 'Request deleted';

  @override
  String get userBlockedFeedback => 'User blocked';

  @override
  String blockUserTitle(String name) {
    return 'Block $name?';
  }

  @override
  String get blockUserBody =>
      'They cannot message you, send a friend request, or see your Giftboxes. You can undo this any time.';

  @override
  String get requestNotice =>
      'This is a message request. Accepting turns it into a conversation.';

  @override
  String get privacy => 'Privacy';

  @override
  String get editAvatar => 'Change photo';

  @override
  String get removeAvatar => 'Remove photo';

  @override
  String get removeAvatarTitle => 'Remove your profile photo?';

  @override
  String get removeAvatarBody =>
      'Your initial will show instead. You can upload a new photo any time.';

  @override
  String get avatarUpdated => 'Profile photo updated';

  @override
  String get avatarRemoved => 'Profile photo removed';

  @override
  String get avatarFailed => 'Photo could not be uploaded';

  @override
  String get avatarFailedBody => 'Check your connection and try again.';

  @override
  String get adjustPhoto => 'Adjust photo';

  @override
  String get adjustPhotoHint => 'Drag to position, pinch to zoom.';

  @override
  String get zoom => 'Zoom';

  @override
  String get editAvatarSemantics => 'Edit profile photo';

  @override
  String get edit => 'Edit';

  @override
  String get recropAvatar => 'Crop again';

  @override
  String get avatarLoadFailed => 'That photo could not be opened';

  @override
  String get viewAvatarSemantics => 'View profile photo';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get navMap => 'Map';

  @override
  String get navDiscover => 'Discover';

  @override
  String get navMessages => 'Messages';

  @override
  String get navProfile => 'Profile';

  @override
  String get nearbyBannerTitle => 'There\'s a Giftbox nearby!';

  @override
  String nearbyBannerDistance(String distance) {
    return '$distance away';
  }

  @override
  String get tooFar => 'Too far';

  @override
  String tooFarBody(String distance, String radius) {
    return 'This Giftbox is $distance away. You can open the ones within $radius.';
  }

  @override
  String get getCloser => 'Move closer to open it';

  @override
  String get locationPermissionTitle => 'Location permission needed';

  @override
  String get locationPermissionBody =>
      'Giftbox is map-based. We need your location to show boxes around you.';

  @override
  String get grantPermission => 'Grant permission';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get myLocation => 'My location';

  @override
  String get locationPermissionPrimary => 'Allow location access';

  @override
  String get locationPermissionPrivacy =>
      'Your location is never shared. It is only used to find Giftboxes near you and to place the one you drop.';

  @override
  String get locationServiceDisabled =>
      'Location services are turned off on your device.';

  @override
  String get locationDeniedForever =>
      'Location access is off. You can enable it in Settings.';

  @override
  String get skipForNow => 'Not now';

  @override
  String get locationGranted => 'Granted';

  @override
  String get locationNotGranted => 'Not granted';

  @override
  String get locationHowToGrant =>
      'Once Android has permanently denied it, the system dialog never appears again. Choose \"While using the app\" under Settings → Permissions → Location.';

  @override
  String get createGiftboxTitle => 'Drop a Giftbox';

  @override
  String get media => 'Media';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get messageOptional => 'Message (Optional)';

  @override
  String get writeSomething => 'Write something...';

  @override
  String get location => 'Location';

  @override
  String get currentLocation => 'Your current location';

  @override
  String get locationImmutableNotice =>
      'The Giftbox will be dropped at your current location. The location cannot be changed.';

  @override
  String get accessArea => 'Access area';

  @override
  String get accessFree => '1 KM (Free)';

  @override
  String get accessPremium => '30 KM (Premium)';

  @override
  String get accessAreaInfo =>
      'The access area defines who can open your Giftbox. Premium unlocks 30 KM.';

  @override
  String get dropGiftbox => 'DROP GIFTBOX';

  @override
  String get giftboxDropped => 'Giftbox dropped!';

  @override
  String get openedBy => 'Opened by';

  @override
  String get noViewsYet => 'Nobody has opened this Giftbox yet';

  @override
  String get myGiftboxes => 'My Giftboxes';

  @override
  String get yourGiftbox => 'Your Giftbox';

  @override
  String get noGiftboxesYet => 'You haven\'t dropped a Giftbox yet';

  @override
  String get noGiftboxesYetBody =>
      'Leave one where you are and people nearby can open it for 24 hours.';

  @override
  String get addSecondPhoto => 'Second photo (optional)';

  @override
  String get photoCountHint =>
      'One photo minimum, two maximum. Portrait images look best.';

  @override
  String get removePhoto => 'Remove';

  @override
  String get friendAdded => 'Friend request sent';

  @override
  String get alreadyFriends => 'Friends';

  @override
  String get icon => 'Icon';

  @override
  String get nearbyGiftboxes => 'Nearby Giftboxes';

  @override
  String droppedAgo(String time) {
    return 'Dropped $time';
  }

  @override
  String get locked => 'Locked';

  @override
  String get outOfRange => 'Out of access range';

  @override
  String get emptyNearbyBody =>
      'Walk around a bit, or drop the first one yourself.';

  @override
  String get giftboxDetail => 'Giftbox';

  @override
  String viewCount(int count) {
    return '$count views';
  }

  @override
  String get sendMessage => 'Message';

  @override
  String get addFriend => 'Add friend';

  @override
  String get viewProfile => 'Profile';

  @override
  String get report => 'Report';

  @override
  String expiresIn(String time) {
    return 'disappears in $time';
  }

  @override
  String get profile => 'Profile';

  @override
  String get posts => 'Posts';

  @override
  String get friends => 'Friends';

  @override
  String get giftboxes => 'Giftboxes';

  @override
  String get friendCode => 'Friend code';

  @override
  String get shareProfile => 'Share profile';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get settings => 'Settings';

  @override
  String get messages => 'Messages';

  @override
  String get search => 'Search';

  @override
  String get typeMessage => 'Type a message...';

  @override
  String get online => 'Online';

  @override
  String get offline => 'Offline';

  @override
  String get typing => 'typing...';

  @override
  String lastSeen(String time) {
    return 'Last seen $time';
  }

  @override
  String get noMessages => 'No messages yet';

  @override
  String get replyingTo => 'Replying to';

  @override
  String get photo => 'Photo';

  @override
  String get friendsTitle => 'Friends';

  @override
  String get myFriends => 'My friends';

  @override
  String get friendRequests => 'Requests';

  @override
  String get friendCodeIntro =>
      'Anyone who scans this finds you straight away.';

  @override
  String get shareCode => 'Share';

  @override
  String get copyCode => 'Copy code';

  @override
  String get codeCopied => 'Friend code copied';

  @override
  String shareCodeMessage(String code) {
    return 'Add me on Giftbox: $code';
  }

  @override
  String get shareFailed => 'The share sheet could not be opened';

  @override
  String get addFriendByCode => 'Add by friend code';

  @override
  String get accept => 'Accept';

  @override
  String get reject => 'Reject';

  @override
  String get message => 'Message';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get theme => 'Theme';

  @override
  String get language => 'Language';

  @override
  String get logout => 'Log out';

  @override
  String get premium => 'Premium';

  @override
  String get premiumSubtitle =>
      '30 KM access, exclusive icons, advanced analytics';

  @override
  String get cancel => 'Cancel';

  @override
  String get friendCodeNotFound => 'No account matches that code';

  @override
  String get friendRequestPending => 'The request is already sent';

  @override
  String get friendRequestDeclined => 'That request was recently declined';

  @override
  String get friendRequestBlocked => 'You cannot send a request to this person';

  @override
  String get more => 'More';

  @override
  String get friendRequestAccepted => 'Friend added';

  @override
  String get friendRequestDeclinedDone => 'Request declined';

  @override
  String get removeFriend => 'Remove friend';

  @override
  String get removeFriendTitle => 'Remove this friend?';

  @override
  String get removeFriendBody =>
      'You will both come off each other’s lists. Either of you can add the other again.';

  @override
  String get refresh => 'Refresh';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get profileUnavailable => 'This profile is not available';

  @override
  String get requestSentLabel => 'Request sent';

  @override
  String get reply => 'Reply';

  @override
  String get deleteConversation => 'Delete chat';

  @override
  String get deleteConversationTitle => 'Delete this chat?';

  @override
  String get deleteConversationBody =>
      'It is removed for you only; the other person keeps their copy.';

  @override
  String get delete => 'Delete';

  @override
  String get messageRequestBadge => 'message request';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get giftboxesAreFoundOnTheMap =>
      'Their Giftboxes are found on the map. Walk close enough and you can open one.';

  @override
  String get removeFriendShort => 'Remove';

  @override
  String get cannotSendNotFriends =>
      'You are not friends. This person only accepts messages from friends.';

  @override
  String get cannotSendAwaiting =>
      'Your request has been sent. You can write again once it is accepted.';

  @override
  String get cannotSendBlocked => 'You cannot message this person.';

  @override
  String get onlineStatus => 'Show when online';

  @override
  String get onlineStatusBody =>
      'Turn this off and nobody sees you online — and you stop seeing anyone else.';

  @override
  String get unmatch => 'Unmatch';

  @override
  String get unmatchTitle => 'Remove this match?';

  @override
  String get unmatchBody =>
      'The chat is removed for you and this person loses permission to write. If your setting is \"friends only\" they can no longer message you.';

  @override
  String get blockedPeople => 'Blocked';

  @override
  String get removedMatches => 'Removed matches';

  @override
  String get noBlockedPeople => 'You have not blocked anyone';

  @override
  String get noBlockedPeopleBody =>
      'Block someone and they appear here, where you can undo it.';

  @override
  String get noRemovedMatches => 'No removed matches';

  @override
  String get noRemovedMatchesBody =>
      'Remove a match and it appears here, where you can let them back in.';

  @override
  String get unblock => 'Unblock';

  @override
  String get unblockTitle => 'Unblock this person?';

  @override
  String get unblockBody =>
      'They will be able to see you again, and to message you if your settings allow it. Your friendship does not come back.';

  @override
  String get unblocked => 'Unblocked';

  @override
  String get rematch => 'Restore';

  @override
  String get rematchTitle => 'Restore this match?';

  @override
  String get rematchBody =>
      'This person will be able to message you again, and the chat returns to your inbox.';

  @override
  String get rematched => 'Match restored';

  @override
  String get blockedAndRemoved => 'Blocked and removed';

  @override
  String get blockedAndRemovedBody => 'See the list, unblock, restore a match';

  @override
  String get post => 'Post';

  @override
  String get newPost => 'New post';

  @override
  String get share => 'Share';

  @override
  String get postShared => 'Post shared';

  @override
  String get postDeleted => 'Post deleted';

  @override
  String get deletePost => 'Delete post';

  @override
  String get deletePostTitle => 'Delete this post?';

  @override
  String get deletePostBody =>
      'The post and its likes are permanently removed. This cannot be undone.';

  @override
  String get postOptions => 'Post';

  @override
  String get openPost => 'Open post';

  @override
  String get noPostsYet => 'No posts yet';

  @override
  String get noPostsYetBody =>
      'The photos you share live here, on your profile.';

  @override
  String get noPostsYetTheirs => 'No posts yet';

  @override
  String get shareFirstPost => 'Share your first post';

  @override
  String get postUnavailable => 'Post not found';

  @override
  String get postUnavailableBody =>
      'It was deleted, taken down, or you do not have access to it.';

  @override
  String get reportPostTitle => 'Report post';

  @override
  String get like => 'Like';

  @override
  String get unlike => 'Undo like';

  @override
  String get cropPhoto => 'Crop photo';

  @override
  String get cropPhotoHint =>
      'Drag to position, pinch to zoom. Every post is shared in the same 4:5 frame.';

  @override
  String get photoAccessDenied => 'Could not reach your photos';

  @override
  String get postPhotoHint => 'Up to 10 photos. Each is cropped to 4:5.';

  @override
  String get reorderPhotosHint => 'Press and hold a photo to reorder.';

  @override
  String get captionHint => 'Write a caption...';

  @override
  String postDailyLimitReached(int limit) {
    return 'You have reached the daily limit of $limit posts. You can carry on tomorrow.';
  }

  @override
  String get postAspectInvalid =>
      'That photo is not in the 4:5 frame. Try cropping it again.';

  @override
  String get postTooFast => 'You are posting too fast. Give it a moment.';

  @override
  String get hapticFeedback => 'Haptic feedback';

  @override
  String get hapticFeedbackBody =>
      'The phone answers lightly when you touch something.';

  @override
  String get tapSound => 'Tap sound';

  @override
  String get tapSoundBody => 'A short sound plays when you touch something.';

  @override
  String giftboxRingHint(int count) {
    return '$count Giftboxes here. Tap one, or drag around the ring and let go.';
  }

  @override
  String get bio => 'Bio';

  @override
  String get bioHint => 'Say something short';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get noNotifications => 'Nothing yet';

  @override
  String get noNotificationsBody =>
      'When someone adds you, likes a post or opens your Giftbox, it shows up here.';

  @override
  String get notifiedFriendRequest => 'sent you a friend request.';

  @override
  String get notifiedFriendAccepted => 'accepted your friend request 🎉';

  @override
  String get notifiedMessageRequest => 'sent you a message request.';

  @override
  String get notifiedPostLiked => 'liked your post.';

  @override
  String get notifiedGiftboxOpened => 'opened your Giftbox 🎁';

  @override
  String get notifiedSomething => 'did something.';

  @override
  String twoPeople(Object first, Object second) {
    return '$first and $second';
  }

  @override
  String oneAndOthers(Object first, int count) {
    return '$first and $count others';
  }

  @override
  String twoAndOthers(Object first, Object second, int count) {
    return '$first, $second and $count others';
  }

  @override
  String get pendingFriendRequests => 'Friend Requests';

  @override
  String pendingFriendRequestsBody(Object first, int count) {
    return '$first + $count others';
  }

  @override
  String get lastSevenDays => 'Last 7 days';

  @override
  String get earlier => 'Earlier';

  @override
  String get inAppSound => 'In-app notification sound';

  @override
  String get inAppSoundBody =>
      'A short sound plays when a notification arrives and when a list refreshes.';

  @override
  String get retry => 'Retry';

  @override
  String get errorGeneric => 'Something went wrong';

  @override
  String get notifications => 'Notifications';

  @override
  String get premiumTagline => 'Rule the City';

  @override
  String get premiumClose => 'Close';

  @override
  String get premiumFree => 'Free';

  @override
  String premiumBenefitRadius(int km) {
    return 'Rule the city with a $km km radius';
  }

  @override
  String get premiumBenefitRadiusBody =>
      '1 km on the free plan. With Premium you reach a Giftbox on the other side of town.';

  @override
  String get premiumBenefitBadge => 'Add a premium badge to your profile';

  @override
  String get premiumBenefitBadgeBody =>
      'Beside your name, everywhere you appear.';

  @override
  String get premiumBenefitUnlimited =>
      'Unlimited messages and friend requests';

  @override
  String get premiumBenefitUnlimitedBody => 'No daily cap.';

  @override
  String get premiumBenefitCoins => 'Double daily rewards';

  @override
  String get premiumBenefitCoinsBody =>
      'Every day of the reward run pays out twice.';

  @override
  String get premiumBenefitVisitors =>
      'See who viewed your profile and who opened your Giftboxes';

  @override
  String get premiumBenefitVisitorsBody => 'With names, and with times.';

  @override
  String get premiumValueFreeRadius => '1 km';

  @override
  String premiumValuePremiumRadius(int km) {
    return '$km km';
  }

  @override
  String get premiumValueLimited => '5 people a day';

  @override
  String get premiumValueUnlimited => 'Unlimited';

  @override
  String get premiumValueSingle => '1×';

  @override
  String get premiumValueNone => 'No';

  @override
  String get premiumPlanWeekly => 'Weekly';

  @override
  String get premiumPlanMonthly => 'Monthly';

  @override
  String get premiumPlanYearly => 'Yearly';

  @override
  String get premiumPopular => 'Most popular';

  @override
  String premiumSave(int percent) {
    return 'Save $percent%';
  }

  @override
  String premiumPerWeek(Object price) {
    return '$price a week';
  }

  @override
  String premiumInsteadOf(Object price) {
    return 'instead of $price';
  }

  @override
  String get premiumCta => 'Go Premium';

  @override
  String get premiumRenewNote =>
      'Renews automatically at the end of each period. Cancel any time from your store settings.';

  @override
  String get premiumRestore => 'Restore purchases';

  @override
  String get premiumTerms => 'Terms of Use';

  @override
  String get premiumPrivacy => 'Privacy';

  @override
  String get premiumRestoreNone => 'No purchases to restore.';

  @override
  String get premiumWelcome => 'You rule the city now';

  @override
  String premiumWelcomeBody(int km) {
    return 'Premium is on. Your radius is $km km.';
  }

  @override
  String get premiumActive => 'Premium active';

  @override
  String get premiumManage => 'Manage subscription';

  @override
  String get visitors => 'Profile visitors';

  @override
  String get visitorsEmpty => 'Nobody yet';

  @override
  String get visitorsEmptyBody =>
      'When someone opens your profile you will see them here.';

  @override
  String visitorsUnique(int count) {
    return '$count people';
  }

  @override
  String visitorsTotal(int count) {
    return '$count visits';
  }

  @override
  String visitorsLockedMore(int count) {
    return '+$count more';
  }

  @override
  String get visitorsUnlock => 'Go Premium to see everyone';

  @override
  String visitorsVisitCount(int count) {
    return 'looked $count times';
  }

  @override
  String get visitorsHiddenName => 'Hidden';

  @override
  String get giftboxViewers => 'Who opened your Giftbox';

  @override
  String get giftboxViewersLocked => 'Go Premium to see who opened it';

  @override
  String get giftboxViewersEmpty => 'Nobody has opened this Giftbox yet';

  @override
  String openedAt(Object time) {
    return 'opened $time';
  }

  @override
  String get limitFriendRequests => 'You are out of friend requests for today';

  @override
  String limitFriendRequestsBody(int limit) {
    return 'The free plan sends $limit a day. Premium has no limit.';
  }

  @override
  String get limitConversationsDaily => 'You are out of people for today';

  @override
  String limitConversationsDailyBody(int limit) {
    return 'The free plan talks to $limit people a day. You can keep writing to the ones you already have.';
  }

  @override
  String get goPremium => 'Go Premium';

  @override
  String get later => 'Later';

  @override
  String limitResetsIn(Object duration) {
    return 'Renews in $duration';
  }

  @override
  String limitConversationsLeft(int used, int limit) {
    return '$used/$limit people';
  }

  @override
  String unlockWithPremium(Object radius) {
    return 'Open anything within $radius with Premium';
  }

  @override
  String get photoAccessTitle => 'Photo access is needed';

  @override
  String get photoAccessBody =>
      'To choose photos here, Giftbox needs to see your library. You can allow it from Settings.';

  @override
  String get addCaption => 'Add a caption...';

  @override
  String get recents => 'Recents';

  @override
  String get pickerNext => 'Next';

  @override
  String get dropAction => 'Drop';

  @override
  String get fullScreen => 'Full screen';

  @override
  String get dailyRewards => 'Collect GiftCoins';

  @override
  String get dailyRewardsSubtitle =>
      'Seven days running — miss one and the run starts again';

  @override
  String dailyRewardsDay(int day) {
    return 'Day $day';
  }

  @override
  String dailyRewardsClaim(int amount) {
    return 'Claim $amount GiftCoins';
  }

  @override
  String get dailyRewardsClaimed => 'You have taken today\'s';

  @override
  String dailyRewardsNext(Object duration) {
    return 'Next reward in $duration';
  }

  @override
  String dailyRewardsStreak(int day) {
    return 'day $day of 7';
  }

  @override
  String get dailyRewardsPremiumLocked =>
      'Go Premium to collect extra GiftCoins every day';

  @override
  String dailyRewardsGot(int amount) {
    return '+$amount GiftCoins';
  }

  @override
  String giftCoinBalance(int amount) {
    return '$amount GiftCoins';
  }

  @override
  String get dailyRewardsNextShort => 'Next reward';

  @override
  String get buyGiftCoins => 'Get GiftCoins';

  @override
  String get buyGiftCoinsSubtitle =>
      'Added to your balance, used whenever you like';

  @override
  String get giftCoinProductNote =>
      'A one-time purchase. GiftCoins stay on your account, never expire and do not renew.';

  @override
  String get restorePurchases => 'Restore purchases';

  @override
  String get purchasePending => 'Preparing the purchase…';

  @override
  String get purchaseSoon => 'Purchases are not open yet';

  @override
  String get purchaseSoonBody =>
      'GiftCoin packs become buyable once the store connection is finished.';

  @override
  String get popular => 'POPULAR';

  @override
  String get cameraUnavailable =>
      'The camera is not available. You can allow it from Settings.';

  @override
  String get cameraFlash => 'Flash';

  @override
  String get cameraFlip => 'Switch camera';

  @override
  String get genderQuestion => 'Who are you?';

  @override
  String get genderQuestionBody =>
      'It decides who your Giftboxes are shown to, on the map and in Discover.';

  @override
  String get genderOnce => 'Chosen once. It cannot be changed afterwards.';

  @override
  String get gender => 'Gender';

  @override
  String get genderFemale => 'Woman';

  @override
  String get genderMale => 'Man';

  @override
  String get genderRequired => 'Choose one to continue';

  @override
  String get genderAlreadySet => 'This account has already answered.';

  @override
  String get filterAll => 'All';

  @override
  String get discoverTitle => 'Discover';

  @override
  String get discoverIntroTitle => 'Ready to open Giftboxes in other cities?';

  @override
  String get discoverIntroBody =>
      'From everywhere the map cannot reach, at random.';

  @override
  String discoverIntroCost(int amount) {
    return 'Every Giftbox you open costs $amount GiftCoins, taken from your balance the moment you start swiping.';
  }

  @override
  String get discoverStart => 'Start swiping';

  @override
  String get discoverEmpty => 'You have seen every Giftbox';

  @override
  String get discoverEmptyBody =>
      'When somebody leaves a new one, in your city or another, you can start swiping again.';

  @override
  String get discoverInsufficient => 'Not enough GiftCoins';

  @override
  String discoverInsufficientBody(int amount) {
    return 'Another swipe costs $amount GiftCoins.';
  }

  @override
  String get discoverSwipeHint => 'Swipe up for the next one';

  @override
  String distanceAway(String distance) {
    return '$distance away';
  }

  @override
  String get reportReasonMisleadingGender => 'Misleading gender';

  @override
  String get reportReasonCopyright => 'Copyright infringement';

  @override
  String get discoverBack => 'Back to the map';

  @override
  String get manageSubscription => 'Manage my subscription';

  @override
  String get manageSubscriptionTitle => 'Your subscription';

  @override
  String get subscriptionPlanWeekly => 'Premium Weekly';

  @override
  String get subscriptionPlanMonthly => 'Premium Monthly';

  @override
  String get subscriptionPlanYearly => 'Premium Yearly';

  @override
  String subscriptionRenews(String date) {
    return 'Renews: $date';
  }

  @override
  String subscriptionEnds(String date) {
    return 'Ends: $date';
  }

  @override
  String get subscriptionAutoRenewOn => 'Auto-renew is on';

  @override
  String get subscriptionAutoRenewOff => 'Auto-renew is off';

  @override
  String get subscriptionSandbox => 'TestFlight (sandbox) subscription';

  @override
  String get subscriptionNone => 'No active subscription';

  @override
  String get subscriptionNoneBody =>
      'When you go premium, this is where you will see and manage it.';

  @override
  String get subscriptionManageInStore => 'Manage in the App Store';

  @override
  String get subscriptionManageNote =>
      'Cancelling, changing plan and payment details are managed in the App Store. Apple ties the subscription to your account, not ours — which is why this button takes you there.';

  @override
  String get purchaseFailed => 'The purchase did not complete';

  @override
  String get purchaseFailedBody => 'Nothing was charged. You can try again.';

  @override
  String get purchaseOwnedElsewhere =>
      'This subscription belongs to another Giftbox account.';

  @override
  String get purchaseOwnedElsewhereBody =>
      'A subscription bought with one Apple account can only be active on one Giftbox account. Sign in with that account, or use a different Apple account.';

  @override
  String get restoreDone => 'Purchases restored';

  @override
  String get restoreNothing => 'Nothing to restore was found';

  @override
  String coinsCredited(int amount) {
    return '$amount GiftCoins added';
  }

  @override
  String get premiumCurrentPlan => 'YOUR PLAN';

  @override
  String get premiumSwitchPlan => 'Switch plan';

  @override
  String get premiumYourPlan => 'Your current plan';

  @override
  String get myPlan => 'My Plan';

  @override
  String get planFree => 'Free';

  @override
  String get planPremium => 'Premium';

  @override
  String get termsOfUse => 'Terms of Use';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get about => 'About';

  @override
  String get support => 'Support';

  @override
  String get supportBody => 'Help, FAQ and contact';

  @override
  String get phoneNumberOptional => 'Phone number (optional)';

  @override
  String get deleteGiftboxTitle => 'Delete this GiftBox?';

  @override
  String get deleteGiftboxBody =>
      'It is removed from the map and your profile for good. This cannot be undone.';

  @override
  String get giftboxDeleted => 'GiftBox deleted';

  @override
  String get birthDate => 'Date of birth';

  @override
  String get birthDateHint => 'DD.MM.YYYY';

  @override
  String get birthDatePick => 'Pick from calendar';

  @override
  String get birthDateInvalid => 'Enter a valid date';

  @override
  String get birthDateTooYoung => 'GiftBox is for people aged 18 and over';

  @override
  String get birthDateLocked => 'Entered once, and not editable afterwards';

  @override
  String get kvkkConsent =>
      'I have read and accept the Personal Data Protection Notice.';

  @override
  String get kvkkNotice => 'Personal Data Protection Notice';

  @override
  String get kvkkRequired => 'You must accept the notice to continue';

  @override
  String watchAdEarn(int amount) {
    return 'Watch an ad · earn $amount GiftCoins';
  }

  @override
  String watchAdCountdown(String time) {
    return '$time until your ads reset';
  }

  @override
  String get watchAdUnavailable =>
      'No ad available right now, try again shortly';

  @override
  String get watchAdIncomplete =>
      'The ad was not finished, your right was not used';

  @override
  String get watchAdLimit => 'You have watched all of today\'s ads';

  @override
  String streakDay(int day) {
    return 'Day $day';
  }

  @override
  String get watchAdPending => 'Your reward will land in a moment';

  @override
  String get linkProfileMissing => 'Account not found';

  @override
  String get linkProfileMissingBody =>
      'This code no longer opens an account. It may have changed, or the account may be gone.';

  @override
  String get referralTitle => 'Bring a Friend';

  @override
  String referralHeadline(int amount) {
    return 'Earn up to $amount GiftCoins!';
  }

  @override
  String get referralHow => 'how do I earn?';

  @override
  String referralUsed(int count) {
    return '$count joined';
  }

  @override
  String referralRemaining(int count) {
    return '$count left';
  }

  @override
  String get referralShare => 'Share the Code';

  @override
  String get referralCopied => 'Code copied';

  @override
  String referralShareText(int amount, String code, String link) {
    return 'Come to GiftBox! Enter my referral code when you sign up and we both earn — $amount GiftCoins for you. Code: $code $link';
  }

  @override
  String get referralStepShare => 'Share your code with a friend.';

  @override
  String referralStepEnter(int amount) {
    return 'They enter it while signing up — $amount GiftCoins for them, right away.';
  }

  @override
  String referralStepEarn(int amount, int max) {
    return '$amount GiftCoins for you per person who joins, up to $max people.';
  }

  @override
  String get referralLegalJoin => 'and the';

  @override
  String get referralLegalTail => 'apply to this campaign too.';

  @override
  String get referralField => 'Referral Code';

  @override
  String get referralFieldHint => 'Optional';

  @override
  String referralFieldBody(int invitee, int referrer) {
    return 'Have a friend’s code? Enter it here: $invitee GiftCoins for you, $referrer for them.';
  }

  @override
  String get referralInvalid => 'This code does not belong to an account';

  @override
  String get referralExhausted => 'This code has no uses left';

  @override
  String get notifReferral => 'signed up with your code';

  @override
  String get referralSettingsBody =>
      'Share your code, both of you earn GiftCoins';

  @override
  String get notifPromptTitle => 'Don’t Miss Your GiftBoxes';

  @override
  String get notifPromptBody =>
      'Allow notifications to hear about boxes dropped near you, your messages and the rewards you earn.';

  @override
  String get notifPromptAllow => 'Allow';

  @override
  String get promptDismiss => 'Not Now';

  @override
  String get referralPromptTitle => 'A Chance to Earn GiftCoins';

  @override
  String referralPromptBody(int count) {
    return 'You can still invite $count more friends and earn GiftCoins.';
  }

  @override
  String get referralPromptInvite => 'Invite';
}
