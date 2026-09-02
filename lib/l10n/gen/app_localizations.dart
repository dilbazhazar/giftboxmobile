import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr'),
  ];

  /// No description provided for @appName.
  ///
  /// In tr, this message translates to:
  /// **'Giftbox'**
  String get appName;

  /// No description provided for @onboardingTitle1.
  ///
  /// In tr, this message translates to:
  /// **'Yakınında bir sürpriz var'**
  String get onboardingTitle1;

  /// No description provided for @onboardingBody1.
  ///
  /// In tr, this message translates to:
  /// **'Giftbox harita üzerinde çalışır. Etrafındaki insanların bıraktığı sürprizleri keşfet.'**
  String get onboardingBody1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In tr, this message translates to:
  /// **'Bulunduğun yere bırak'**
  String get onboardingTitle2;

  /// No description provided for @onboardingBody2.
  ///
  /// In tr, this message translates to:
  /// **'Giftbox tam olarak durduğun konuma bırakılır. Konum sonradan değiştirilemez.'**
  String get onboardingBody2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In tr, this message translates to:
  /// **'24 saat sonra kaybolur'**
  String get onboardingTitle3;

  /// No description provided for @onboardingBody3.
  ///
  /// In tr, this message translates to:
  /// **'Her Giftbox 24 saat yaşar. Kaçırırsan bir daha göremezsin.'**
  String get onboardingBody3;

  /// No description provided for @onboardingTitle4.
  ///
  /// In tr, this message translates to:
  /// **'Tanış, sohbet et'**
  String get onboardingTitle4;

  /// No description provided for @onboardingBody4.
  ///
  /// In tr, this message translates to:
  /// **'Açtığın Giftbox\'ın sahibine arkadaşlık isteği gönder veya mesaj at.'**
  String get onboardingBody4;

  /// No description provided for @skip.
  ///
  /// In tr, this message translates to:
  /// **'Atla'**
  String get skip;

  /// No description provided for @next.
  ///
  /// In tr, this message translates to:
  /// **'Devam'**
  String get next;

  /// No description provided for @start.
  ///
  /// In tr, this message translates to:
  /// **'Başla'**
  String get start;

  /// No description provided for @welcomeTagline.
  ///
  /// In tr, this message translates to:
  /// **'Yakınındaki sürprizleri keşfet'**
  String get welcomeTagline;

  /// No description provided for @continueWithGoogle.
  ///
  /// In tr, this message translates to:
  /// **'Google ile devam et'**
  String get continueWithGoogle;

  /// No description provided for @continueWithApple.
  ///
  /// In tr, this message translates to:
  /// **'Apple ile devam et'**
  String get continueWithApple;

  /// No description provided for @continueWithEmail.
  ///
  /// In tr, this message translates to:
  /// **'E-posta ile devam et'**
  String get continueWithEmail;

  /// No description provided for @termsNotice.
  ///
  /// In tr, this message translates to:
  /// **'Devam ederek Kullanım Koşulları ve Gizlilik Politikası\'nı kabul etmiş olursun.'**
  String get termsNotice;

  /// No description provided for @signingIn.
  ///
  /// In tr, this message translates to:
  /// **'Giriş yapılıyor...'**
  String get signingIn;

  /// No description provided for @completeSignUpTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kaydını tamamla'**
  String get completeSignUpTitle;

  /// No description provided for @completeSignUpBody.
  ///
  /// In tr, this message translates to:
  /// **'Son bir adım kaldı. Telefon numaran hesabını güvende tutar ve arkadaşlarının seni bulmasını kolaylaştırır.'**
  String get completeSignUpBody;

  /// No description provided for @phoneNumber.
  ///
  /// In tr, this message translates to:
  /// **'Telefon numarası'**
  String get phoneNumber;

  /// No description provided for @country.
  ///
  /// In tr, this message translates to:
  /// **'Ülke'**
  String get country;

  /// No description provided for @searchCountry.
  ///
  /// In tr, this message translates to:
  /// **'Ülke ara'**
  String get searchCountry;

  /// No description provided for @completeSignUp.
  ///
  /// In tr, this message translates to:
  /// **'KAYDOLMAYI TAMAMLA'**
  String get completeSignUp;

  /// No description provided for @phoneDigitsRequired.
  ///
  /// In tr, this message translates to:
  /// **'{count} haneli numaranı gir'**
  String phoneDigitsRequired(int count);

  /// No description provided for @phoneInvalid.
  ///
  /// In tr, this message translates to:
  /// **'Geçerli bir telefon numarası gir'**
  String get phoneInvalid;

  /// No description provided for @cancelSignUpTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kayıttan vazgeç?'**
  String get cancelSignUpTitle;

  /// No description provided for @cancelSignUpBody.
  ///
  /// In tr, this message translates to:
  /// **'Şimdi çıkarsan hesabın oluşturulmaz ve hiçbir bilgin saklanmaz.'**
  String get cancelSignUpBody;

  /// No description provided for @cancelSignUpConfirm.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get cancelSignUpConfirm;

  /// No description provided for @cancelSignUpKeep.
  ///
  /// In tr, this message translates to:
  /// **'Devam et'**
  String get cancelSignUpKeep;

  /// No description provided for @errorSignInConfiguration.
  ///
  /// In tr, this message translates to:
  /// **'Google girişi yapılandırılmamış. Biraz sonra tekrar dene.'**
  String get errorSignInConfiguration;

  /// No description provided for @errorSignInFailed.
  ///
  /// In tr, this message translates to:
  /// **'Google ile giriş yapılamadı'**
  String get errorSignInFailed;

  /// No description provided for @signedInAs.
  ///
  /// In tr, this message translates to:
  /// **'{email} ile giriş yapıldı'**
  String signedInAs(String email);

  /// No description provided for @fullName.
  ///
  /// In tr, this message translates to:
  /// **'Ad Soyad'**
  String get fullName;

  /// No description provided for @fullNameHint.
  ///
  /// In tr, this message translates to:
  /// **'Adın ve soyadın'**
  String get fullNameHint;

  /// No description provided for @fullNameRequired.
  ///
  /// In tr, this message translates to:
  /// **'Ad ve soyadını gir'**
  String get fullNameRequired;

  /// No description provided for @username.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı adı'**
  String get username;

  /// No description provided for @usernameAvailable.
  ///
  /// In tr, this message translates to:
  /// **'Kullanılabilir'**
  String get usernameAvailable;

  /// No description provided for @usernameTaken.
  ///
  /// In tr, this message translates to:
  /// **'Bu kullanıcı adı alınmış'**
  String get usernameTaken;

  /// No description provided for @usernameInvalid.
  ///
  /// In tr, this message translates to:
  /// **'3-20 karakter; harf, rakam ve alt çizgi'**
  String get usernameInvalid;

  /// No description provided for @usernameHelp.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşların seni bu adla bulur. Sonradan değiştirebilirsin.'**
  String get usernameHelp;

  /// No description provided for @phoneAlreadyRegistered.
  ///
  /// In tr, this message translates to:
  /// **'Bu numara başka bir hesapta kayıtlı'**
  String get phoneAlreadyRegistered;

  /// No description provided for @myProfile.
  ///
  /// In tr, this message translates to:
  /// **'Profilim'**
  String get myProfile;

  /// No description provided for @emailAddress.
  ///
  /// In tr, this message translates to:
  /// **'E-posta adresi'**
  String get emailAddress;

  /// No description provided for @cannotBeChanged.
  ///
  /// In tr, this message translates to:
  /// **'Değiştirilemez'**
  String get cannotBeChanged;

  /// No description provided for @save.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In tr, this message translates to:
  /// **'Kaydedildi'**
  String get saved;

  /// No description provided for @deleteAccount.
  ///
  /// In tr, this message translates to:
  /// **'Hesabımı Sil'**
  String get deleteAccount;

  /// No description provided for @deleteAccountWarningTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hesabın kalıcı olarak silinsin mi?'**
  String get deleteAccountWarningTitle;

  /// No description provided for @deleteAccountWarningBody.
  ///
  /// In tr, this message translates to:
  /// **'Giftbox\'ların, gönderilerin, mesajların ve arkadaşlıkların kalıcı olarak silinir. Bu işlem geri alınamaz.'**
  String get deleteAccountWarningBody;

  /// No description provided for @deleteAccountConfirmHint.
  ///
  /// In tr, this message translates to:
  /// **'Bu işlem geri alınamaz. Silmek istediğinden emin misin?'**
  String get deleteAccountConfirmHint;

  /// No description provided for @deleteAccountContinue.
  ///
  /// In tr, this message translates to:
  /// **'Devam et ve doğrula'**
  String get deleteAccountContinue;

  /// No description provided for @deleteAccountDone.
  ///
  /// In tr, this message translates to:
  /// **'Hesabın silindi'**
  String get deleteAccountDone;

  /// No description provided for @reauthenticationFailed.
  ///
  /// In tr, this message translates to:
  /// **'Doğrulama başarısız. Hesabına ait Google hesabıyla giriş yapmalısın.'**
  String get reauthenticationFailed;

  /// No description provided for @deviceTheme.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz Teması'**
  String get deviceTheme;

  /// No description provided for @deviceLanguage.
  ///
  /// In tr, this message translates to:
  /// **'Cihaz Dili'**
  String get deviceLanguage;

  /// No description provided for @account.
  ///
  /// In tr, this message translates to:
  /// **'Hesap'**
  String get account;

  /// No description provided for @preferences.
  ///
  /// In tr, this message translates to:
  /// **'Tercihler'**
  String get preferences;

  /// No description provided for @reportGiftboxTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bu Giftbox\'ı bildir?'**
  String get reportGiftboxTitle;

  /// No description provided for @reportGiftboxBody.
  ///
  /// In tr, this message translates to:
  /// **'İçerik moderasyon ekibimize iletilir. Bildirimin gizli tutulur.'**
  String get reportGiftboxBody;

  /// No description provided for @reportReasonPrompt.
  ///
  /// In tr, this message translates to:
  /// **'Ne olduğunu seçersen ekibimiz daha hızlı bakar.'**
  String get reportReasonPrompt;

  /// No description provided for @reportReasonSpam.
  ///
  /// In tr, this message translates to:
  /// **'Spam veya yanıltıcı'**
  String get reportReasonSpam;

  /// No description provided for @reportReasonNudity.
  ///
  /// In tr, this message translates to:
  /// **'Müstehcen içerik'**
  String get reportReasonNudity;

  /// No description provided for @reportReasonHarassment.
  ///
  /// In tr, this message translates to:
  /// **'Taciz veya zorbalık'**
  String get reportReasonHarassment;

  /// No description provided for @reportReasonHate.
  ///
  /// In tr, this message translates to:
  /// **'Nefret söylemi'**
  String get reportReasonHate;

  /// No description provided for @reportReasonViolence.
  ///
  /// In tr, this message translates to:
  /// **'Şiddet'**
  String get reportReasonViolence;

  /// No description provided for @reportReasonSelfHarm.
  ///
  /// In tr, this message translates to:
  /// **'Kendine zarar verme'**
  String get reportReasonSelfHarm;

  /// No description provided for @reportReasonIllegal.
  ///
  /// In tr, this message translates to:
  /// **'Yasa dışı içerik'**
  String get reportReasonIllegal;

  /// No description provided for @reportReasonOther.
  ///
  /// In tr, this message translates to:
  /// **'Başka bir sebep'**
  String get reportReasonOther;

  /// No description provided for @reportSelf.
  ///
  /// In tr, this message translates to:
  /// **'Kendi içeriğini bildiremezsin'**
  String get reportSelf;

  /// No description provided for @reportUserTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bu kişiyi bildir'**
  String get reportUserTitle;

  /// No description provided for @reportSent.
  ///
  /// In tr, this message translates to:
  /// **'Bildirimin alındı'**
  String get reportSent;

  /// No description provided for @reportSentBody.
  ///
  /// In tr, this message translates to:
  /// **'İnceleyip gerekli işlemi yapacağız.'**
  String get reportSentBody;

  /// No description provided for @friendRequestSent.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşlık isteği gönderildi'**
  String get friendRequestSent;

  /// No description provided for @friendRequestFailed.
  ///
  /// In tr, this message translates to:
  /// **'İstek gönderilemedi'**
  String get friendRequestFailed;

  /// No description provided for @friendRequestRetry.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar deneyebilirsin.'**
  String get friendRequestRetry;

  /// No description provided for @requestPending.
  ///
  /// In tr, this message translates to:
  /// **'İstek Gönderildi'**
  String get requestPending;

  /// No description provided for @openFullScreen.
  ///
  /// In tr, this message translates to:
  /// **'Görseli tam ekran aç'**
  String get openFullScreen;

  /// No description provided for @closeViewer.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get closeViewer;

  /// No description provided for @timeLeft.
  ///
  /// In tr, this message translates to:
  /// **'{time} kaldı'**
  String timeLeft(String time);

  /// No description provided for @blocked.
  ///
  /// In tr, this message translates to:
  /// **'Engellendi'**
  String get blocked;

  /// No description provided for @messageRequestsSetting.
  ///
  /// In tr, this message translates to:
  /// **'Mesaj Alma İstekleri'**
  String get messageRequestsSetting;

  /// No description provided for @messagePolicyEveryone.
  ///
  /// In tr, this message translates to:
  /// **'Herkes'**
  String get messagePolicyEveryone;

  /// No description provided for @messagePolicyEveryoneDetail.
  ///
  /// In tr, this message translates to:
  /// **'Herkes sana doğrudan mesaj gönderebilir.'**
  String get messagePolicyEveryoneDetail;

  /// No description provided for @messagePolicyFriends.
  ///
  /// In tr, this message translates to:
  /// **'Sadece Arkadaşlar'**
  String get messagePolicyFriends;

  /// No description provided for @messagePolicyFriendsDetail.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşların doğrudan mesaj gönderir, diğerleri istek kutuna düşer.'**
  String get messagePolicyFriendsDetail;

  /// No description provided for @messagePolicyExplainer.
  ///
  /// In tr, this message translates to:
  /// **'Bu ayar, seni tanımayan kişilerin mesajlarının nereye düşeceğini belirler. Her iki durumda da kimse seni rahatsız edemeden önce kararı sen verirsin.'**
  String get messagePolicyExplainer;

  /// No description provided for @tabDirect.
  ///
  /// In tr, this message translates to:
  /// **'Direkt'**
  String get tabDirect;

  /// No description provided for @tabRequests.
  ///
  /// In tr, this message translates to:
  /// **'İstekler'**
  String get tabRequests;

  /// No description provided for @acceptRequest.
  ///
  /// In tr, this message translates to:
  /// **'Kabul Et'**
  String get acceptRequest;

  /// No description provided for @deleteRequest.
  ///
  /// In tr, this message translates to:
  /// **'Sil'**
  String get deleteRequest;

  /// No description provided for @blockUser.
  ///
  /// In tr, this message translates to:
  /// **'Engelle'**
  String get blockUser;

  /// No description provided for @reportUser.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcıyı bildir'**
  String get reportUser;

  /// No description provided for @emptyRequestsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Henüz mesaj isteğin yok'**
  String get emptyRequestsTitle;

  /// No description provided for @emptyRequestsBody.
  ///
  /// In tr, this message translates to:
  /// **'Seni tanımayan kullanıcıların mesajları burada görünecek. Kabul edene kadar sohbete dönüşmez.'**
  String get emptyRequestsBody;

  /// No description provided for @emptyDirectTitle.
  ///
  /// In tr, this message translates to:
  /// **'Henüz mesajın yok'**
  String get emptyDirectTitle;

  /// No description provided for @emptyDirectBody.
  ///
  /// In tr, this message translates to:
  /// **'Bir Giftbox aç, sahibine yaz. Sohbetlerin burada birikir.'**
  String get emptyDirectBody;

  /// No description provided for @requestAccepted.
  ///
  /// In tr, this message translates to:
  /// **'İstek kabul edildi'**
  String get requestAccepted;

  /// No description provided for @requestDeleted.
  ///
  /// In tr, this message translates to:
  /// **'İstek silindi'**
  String get requestDeleted;

  /// No description provided for @userBlockedFeedback.
  ///
  /// In tr, this message translates to:
  /// **'Kullanıcı engellendi'**
  String get userBlockedFeedback;

  /// No description provided for @blockUserTitle.
  ///
  /// In tr, this message translates to:
  /// **'{name} engellensin mi?'**
  String blockUserTitle(String name);

  /// No description provided for @blockUserBody.
  ///
  /// In tr, this message translates to:
  /// **'Sana mesaj gönderemez, arkadaşlık isteği atamaz ve Giftbox\'larını göremez. İstediğin zaman geri alabilirsin.'**
  String get blockUserBody;

  /// No description provided for @requestNotice.
  ///
  /// In tr, this message translates to:
  /// **'Bu bir mesaj isteği. Kabul edersen sohbete dönüşür.'**
  String get requestNotice;

  /// No description provided for @privacy.
  ///
  /// In tr, this message translates to:
  /// **'Gizlilik'**
  String get privacy;

  /// No description provided for @editAvatar.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğrafı Değiştir'**
  String get editAvatar;

  /// No description provided for @removeAvatar.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğrafı Kaldır'**
  String get removeAvatar;

  /// No description provided for @removeAvatarTitle.
  ///
  /// In tr, this message translates to:
  /// **'Profil fotoğrafın kaldırılsın mı?'**
  String get removeAvatarTitle;

  /// No description provided for @removeAvatarBody.
  ///
  /// In tr, this message translates to:
  /// **'Profilinde baş harfin görünür. İstediğin zaman yeni bir fotoğraf yükleyebilirsin.'**
  String get removeAvatarBody;

  /// No description provided for @avatarUpdated.
  ///
  /// In tr, this message translates to:
  /// **'Profil fotoğrafın güncellendi'**
  String get avatarUpdated;

  /// No description provided for @avatarRemoved.
  ///
  /// In tr, this message translates to:
  /// **'Profil fotoğrafın kaldırıldı'**
  String get avatarRemoved;

  /// No description provided for @avatarFailed.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf yüklenemedi'**
  String get avatarFailed;

  /// No description provided for @avatarFailedBody.
  ///
  /// In tr, this message translates to:
  /// **'Bağlantını kontrol edip tekrar deneyebilirsin.'**
  String get avatarFailedBody;

  /// No description provided for @adjustPhoto.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğrafı ayarla'**
  String get adjustPhoto;

  /// No description provided for @adjustPhotoHint.
  ///
  /// In tr, this message translates to:
  /// **'Kaydırarak konumlandır, iki parmakla yakınlaştır.'**
  String get adjustPhotoHint;

  /// No description provided for @zoom.
  ///
  /// In tr, this message translates to:
  /// **'Yakınlaştırma'**
  String get zoom;

  /// No description provided for @editAvatarSemantics.
  ///
  /// In tr, this message translates to:
  /// **'Profil fotoğrafını düzenle'**
  String get editAvatarSemantics;

  /// No description provided for @edit.
  ///
  /// In tr, this message translates to:
  /// **'Düzenle'**
  String get edit;

  /// No description provided for @recropAvatar.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden Kırp'**
  String get recropAvatar;

  /// No description provided for @avatarLoadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf açılamadı'**
  String get avatarLoadFailed;

  /// No description provided for @viewAvatarSemantics.
  ///
  /// In tr, this message translates to:
  /// **'Profil fotoğrafını büyüt'**
  String get viewAvatarSemantics;

  /// No description provided for @chooseFromGallery.
  ///
  /// In tr, this message translates to:
  /// **'Galeriden seç'**
  String get chooseFromGallery;

  /// No description provided for @takePhoto.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf çek'**
  String get takePhoto;

  /// No description provided for @navMap.
  ///
  /// In tr, this message translates to:
  /// **'Harita'**
  String get navMap;

  /// No description provided for @navDiscover.
  ///
  /// In tr, this message translates to:
  /// **'Keşfet'**
  String get navDiscover;

  /// No description provided for @navMessages.
  ///
  /// In tr, this message translates to:
  /// **'Mesajlar'**
  String get navMessages;

  /// No description provided for @navProfile.
  ///
  /// In tr, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// No description provided for @nearbyBannerTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yakınında bir Giftbox var!'**
  String get nearbyBannerTitle;

  /// No description provided for @nearbyBannerDistance.
  ///
  /// In tr, this message translates to:
  /// **'{distance} uzakta'**
  String nearbyBannerDistance(String distance);

  /// No description provided for @tooFar.
  ///
  /// In tr, this message translates to:
  /// **'Çok uzak'**
  String get tooFar;

  /// No description provided for @tooFarBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu Giftbox {distance} uzakta. Sen {radius} yarıçapındakileri açabilirsin.'**
  String tooFarBody(String distance, String radius);

  /// No description provided for @getCloser.
  ///
  /// In tr, this message translates to:
  /// **'Açmak için yaklaşman gerekiyor'**
  String get getCloser;

  /// No description provided for @locationPermissionTitle.
  ///
  /// In tr, this message translates to:
  /// **'Konum izni gerekli'**
  String get locationPermissionTitle;

  /// No description provided for @locationPermissionBody.
  ///
  /// In tr, this message translates to:
  /// **'Giftbox harita tabanlı çalışır. Yakınındaki kutuları görebilmek için konum iznine ihtiyacımız var.'**
  String get locationPermissionBody;

  /// No description provided for @grantPermission.
  ///
  /// In tr, this message translates to:
  /// **'İzin ver'**
  String get grantPermission;

  /// No description provided for @openSettings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarları aç'**
  String get openSettings;

  /// No description provided for @myLocation.
  ///
  /// In tr, this message translates to:
  /// **'Konumum'**
  String get myLocation;

  /// No description provided for @locationPermissionPrimary.
  ///
  /// In tr, this message translates to:
  /// **'Konum iznine izin ver'**
  String get locationPermissionPrimary;

  /// No description provided for @locationPermissionPrivacy.
  ///
  /// In tr, this message translates to:
  /// **'Konumun kimseyle paylaşılmaz. Yalnızca yakınındaki Giftbox\'ları bulmak ve bıraktığın Giftbox\'ı yerleştirmek için kullanılır.'**
  String get locationPermissionPrivacy;

  /// No description provided for @locationServiceDisabled.
  ///
  /// In tr, this message translates to:
  /// **'Cihazının konum servisi kapalı. Açman gerekiyor.'**
  String get locationServiceDisabled;

  /// No description provided for @locationDeniedForever.
  ///
  /// In tr, this message translates to:
  /// **'Konum izni kapalı. Ayarlardan açabilirsin.'**
  String get locationDeniedForever;

  /// No description provided for @skipForNow.
  ///
  /// In tr, this message translates to:
  /// **'Şimdilik geç'**
  String get skipForNow;

  /// No description provided for @locationGranted.
  ///
  /// In tr, this message translates to:
  /// **'İzin verildi'**
  String get locationGranted;

  /// No description provided for @locationNotGranted.
  ///
  /// In tr, this message translates to:
  /// **'İzin verilmedi'**
  String get locationNotGranted;

  /// No description provided for @locationHowToGrant.
  ///
  /// In tr, this message translates to:
  /// **'Android izni kalıcı olarak reddettiyse sistem penceresini bir daha göstermez. Ayarlar → İzinler → Konum yolundan \"Uygulamayı kullanırken\" seçmen gerekiyor.'**
  String get locationHowToGrant;

  /// No description provided for @createGiftboxTitle.
  ///
  /// In tr, this message translates to:
  /// **'Giftbox Bırak'**
  String get createGiftboxTitle;

  /// No description provided for @media.
  ///
  /// In tr, this message translates to:
  /// **'Medya'**
  String get media;

  /// No description provided for @addPhoto.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf ekle'**
  String get addPhoto;

  /// No description provided for @messageOptional.
  ///
  /// In tr, this message translates to:
  /// **'Mesaj (Opsiyonel)'**
  String get messageOptional;

  /// No description provided for @writeSomething.
  ///
  /// In tr, this message translates to:
  /// **'Bir şeyler yaz...'**
  String get writeSomething;

  /// No description provided for @location.
  ///
  /// In tr, this message translates to:
  /// **'Konum'**
  String get location;

  /// No description provided for @currentLocation.
  ///
  /// In tr, this message translates to:
  /// **'Mevcut konumunuz'**
  String get currentLocation;

  /// No description provided for @locationImmutableNotice.
  ///
  /// In tr, this message translates to:
  /// **'Giftbox bulunduğun mevcut konuma bırakılacak. Konum değiştirilemez.'**
  String get locationImmutableNotice;

  /// No description provided for @accessArea.
  ///
  /// In tr, this message translates to:
  /// **'Erişim Alanı'**
  String get accessArea;

  /// No description provided for @accessFree.
  ///
  /// In tr, this message translates to:
  /// **'1 KM (Ücretsiz)'**
  String get accessFree;

  /// No description provided for @accessPremium.
  ///
  /// In tr, this message translates to:
  /// **'30 KM (Premium)'**
  String get accessPremium;

  /// No description provided for @accessAreaInfo.
  ///
  /// In tr, this message translates to:
  /// **'Erişim alanı, Giftbox\'ını kimlerin açabileceğini belirler. Premium ile 30 KM.'**
  String get accessAreaInfo;

  /// No description provided for @dropGiftbox.
  ///
  /// In tr, this message translates to:
  /// **'GIFTBOX BIRAK'**
  String get dropGiftbox;

  /// No description provided for @giftboxDropped.
  ///
  /// In tr, this message translates to:
  /// **'Giftbox bırakıldı!'**
  String get giftboxDropped;

  /// No description provided for @openedBy.
  ///
  /// In tr, this message translates to:
  /// **'Açanlar'**
  String get openedBy;

  /// No description provided for @noViewsYet.
  ///
  /// In tr, this message translates to:
  /// **'Bu Giftbox\'ı henüz kimse açmadı'**
  String get noViewsYet;

  /// No description provided for @myGiftboxes.
  ///
  /// In tr, this message translates to:
  /// **'Giftbox\'larım'**
  String get myGiftboxes;

  /// No description provided for @yourGiftbox.
  ///
  /// In tr, this message translates to:
  /// **'Senin Giftbox\'ın'**
  String get yourGiftbox;

  /// No description provided for @noGiftboxesYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz Giftbox bırakmadın'**
  String get noGiftboxesYet;

  /// No description provided for @noGiftboxesYetBody.
  ///
  /// In tr, this message translates to:
  /// **'Bulunduğun yere bir tane bırak, 24 saat boyunca yakınındakiler açabilsin.'**
  String get noGiftboxesYetBody;

  /// No description provided for @addSecondPhoto.
  ///
  /// In tr, this message translates to:
  /// **'İkinci fotoğraf (opsiyonel)'**
  String get addSecondPhoto;

  /// No description provided for @photoCountHint.
  ///
  /// In tr, this message translates to:
  /// **'En az 1, en fazla 2 fotoğraf. Dikey görseller en iyi görünür.'**
  String get photoCountHint;

  /// No description provided for @removePhoto.
  ///
  /// In tr, this message translates to:
  /// **'Kaldır'**
  String get removePhoto;

  /// No description provided for @friendAdded.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşlık isteği gönderildi'**
  String get friendAdded;

  /// No description provided for @alreadyFriends.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşsınız'**
  String get alreadyFriends;

  /// No description provided for @icon.
  ///
  /// In tr, this message translates to:
  /// **'İkon'**
  String get icon;

  /// No description provided for @nearbyGiftboxes.
  ///
  /// In tr, this message translates to:
  /// **'Yakındaki Giftboxlar'**
  String get nearbyGiftboxes;

  /// No description provided for @droppedAgo.
  ///
  /// In tr, this message translates to:
  /// **'{time} bırakıldı'**
  String droppedAgo(String time);

  /// No description provided for @locked.
  ///
  /// In tr, this message translates to:
  /// **'Kilitli'**
  String get locked;

  /// No description provided for @outOfRange.
  ///
  /// In tr, this message translates to:
  /// **'Erişim alanı dışında'**
  String get outOfRange;

  /// No description provided for @emptyNearbyBody.
  ///
  /// In tr, this message translates to:
  /// **'Biraz dolaş ya da ilk Giftbox\'ı sen bırak.'**
  String get emptyNearbyBody;

  /// No description provided for @giftboxDetail.
  ///
  /// In tr, this message translates to:
  /// **'Giftbox Detayı'**
  String get giftboxDetail;

  /// No description provided for @viewCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} görüntüleme'**
  String viewCount(int count);

  /// No description provided for @sendMessage.
  ///
  /// In tr, this message translates to:
  /// **'Mesaj Gönder'**
  String get sendMessage;

  /// No description provided for @addFriend.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaş Ekle'**
  String get addFriend;

  /// No description provided for @viewProfile.
  ///
  /// In tr, this message translates to:
  /// **'Profili Gör'**
  String get viewProfile;

  /// No description provided for @report.
  ///
  /// In tr, this message translates to:
  /// **'Rapor Et'**
  String get report;

  /// No description provided for @expiresIn.
  ///
  /// In tr, this message translates to:
  /// **'{time} sonra kaybolacak'**
  String expiresIn(String time);

  /// No description provided for @profile.
  ///
  /// In tr, this message translates to:
  /// **'Profil'**
  String get profile;

  /// No description provided for @posts.
  ///
  /// In tr, this message translates to:
  /// **'Gönderi'**
  String get posts;

  /// No description provided for @friends.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaş'**
  String get friends;

  /// No description provided for @giftboxes.
  ///
  /// In tr, this message translates to:
  /// **'Giftbox'**
  String get giftboxes;

  /// No description provided for @friendCode.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaş Kodu'**
  String get friendCode;

  /// No description provided for @shareProfile.
  ///
  /// In tr, this message translates to:
  /// **'Profili Paylaş'**
  String get shareProfile;

  /// No description provided for @editProfile.
  ///
  /// In tr, this message translates to:
  /// **'Profili Düzenle'**
  String get editProfile;

  /// No description provided for @settings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get settings;

  /// No description provided for @messages.
  ///
  /// In tr, this message translates to:
  /// **'Mesajlar'**
  String get messages;

  /// No description provided for @search.
  ///
  /// In tr, this message translates to:
  /// **'Ara'**
  String get search;

  /// No description provided for @typeMessage.
  ///
  /// In tr, this message translates to:
  /// **'Mesaj yaz...'**
  String get typeMessage;

  /// No description provided for @online.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimiçi'**
  String get online;

  /// No description provided for @offline.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı'**
  String get offline;

  /// No description provided for @typing.
  ///
  /// In tr, this message translates to:
  /// **'yazıyor...'**
  String get typing;

  /// No description provided for @lastSeen.
  ///
  /// In tr, this message translates to:
  /// **'Son görülme {time}'**
  String lastSeen(String time);

  /// No description provided for @noMessages.
  ///
  /// In tr, this message translates to:
  /// **'Henüz mesajın yok'**
  String get noMessages;

  /// No description provided for @replyingTo.
  ///
  /// In tr, this message translates to:
  /// **'Yanıtlanıyor'**
  String get replyingTo;

  /// No description provided for @photo.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf'**
  String get photo;

  /// No description provided for @friendsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşlar'**
  String get friendsTitle;

  /// No description provided for @myFriends.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşlarım'**
  String get myFriends;

  /// No description provided for @friendRequests.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaş İstekleri'**
  String get friendRequests;

  /// No description provided for @friendCodeIntro.
  ///
  /// In tr, this message translates to:
  /// **'Bu kodu okutan kişi seni doğrudan bulur.'**
  String get friendCodeIntro;

  /// No description provided for @shareCode.
  ///
  /// In tr, this message translates to:
  /// **'Paylaş'**
  String get shareCode;

  /// No description provided for @copyCode.
  ///
  /// In tr, this message translates to:
  /// **'Kodu kopyala'**
  String get copyCode;

  /// No description provided for @codeCopied.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaş kodun kopyalandı'**
  String get codeCopied;

  /// No description provided for @shareCodeMessage.
  ///
  /// In tr, this message translates to:
  /// **'Giftbox\'ta beni ekle: {code}'**
  String shareCodeMessage(String code);

  /// No description provided for @shareFailed.
  ///
  /// In tr, this message translates to:
  /// **'Paylaşım açılamadı'**
  String get shareFailed;

  /// No description provided for @addFriendByCode.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşlık koduyla ekle'**
  String get addFriendByCode;

  /// No description provided for @accept.
  ///
  /// In tr, this message translates to:
  /// **'Kabul et'**
  String get accept;

  /// No description provided for @reject.
  ///
  /// In tr, this message translates to:
  /// **'Reddet'**
  String get reject;

  /// No description provided for @message.
  ///
  /// In tr, this message translates to:
  /// **'Mesaj'**
  String get message;

  /// No description provided for @themeSystem.
  ///
  /// In tr, this message translates to:
  /// **'Sistem'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In tr, this message translates to:
  /// **'Açık'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In tr, this message translates to:
  /// **'Koyu'**
  String get themeDark;

  /// No description provided for @theme.
  ///
  /// In tr, this message translates to:
  /// **'Tema'**
  String get theme;

  /// No description provided for @language.
  ///
  /// In tr, this message translates to:
  /// **'Dil'**
  String get language;

  /// No description provided for @logout.
  ///
  /// In tr, this message translates to:
  /// **'Çıkış yap'**
  String get logout;

  /// No description provided for @premium.
  ///
  /// In tr, this message translates to:
  /// **'Premium'**
  String get premium;

  /// No description provided for @premiumSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'30 KM erişim, özel ikonlar, gelişmiş analizler'**
  String get premiumSubtitle;

  /// No description provided for @cancel.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get cancel;

  /// No description provided for @friendCodeNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Bu kodla bir hesap bulunamadı'**
  String get friendCodeNotFound;

  /// No description provided for @friendRequestPending.
  ///
  /// In tr, this message translates to:
  /// **'İstek zaten gönderildi'**
  String get friendRequestPending;

  /// No description provided for @friendRequestDeclined.
  ///
  /// In tr, this message translates to:
  /// **'Bu istek yakın zamanda reddedildi'**
  String get friendRequestDeclined;

  /// No description provided for @friendRequestBlocked.
  ///
  /// In tr, this message translates to:
  /// **'Bu kişiye istek gönderemezsin'**
  String get friendRequestBlocked;

  /// No description provided for @more.
  ///
  /// In tr, this message translates to:
  /// **'Daha fazla'**
  String get more;

  /// No description provided for @friendRequestAccepted.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaş eklendi'**
  String get friendRequestAccepted;

  /// No description provided for @friendRequestDeclinedDone.
  ///
  /// In tr, this message translates to:
  /// **'İstek reddedildi'**
  String get friendRequestDeclinedDone;

  /// No description provided for @removeFriend.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşlıktan çıkar'**
  String get removeFriend;

  /// No description provided for @removeFriendTitle.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşlıktan çıkarılsın mı?'**
  String get removeFriendTitle;

  /// No description provided for @removeFriendBody.
  ///
  /// In tr, this message translates to:
  /// **'Birbirinizi listeden kaldıracağız. İstediğinizde tekrar ekleyebilirsiniz.'**
  String get removeFriendBody;

  /// No description provided for @refresh.
  ///
  /// In tr, this message translates to:
  /// **'Yenile'**
  String get refresh;

  /// No description provided for @comingSoon.
  ///
  /// In tr, this message translates to:
  /// **'Yakında'**
  String get comingSoon;

  /// No description provided for @profileUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Bu profil görüntülenemiyor'**
  String get profileUnavailable;

  /// No description provided for @requestSentLabel.
  ///
  /// In tr, this message translates to:
  /// **'İstek gönderildi'**
  String get requestSentLabel;

  /// No description provided for @reply.
  ///
  /// In tr, this message translates to:
  /// **'Yanıtla'**
  String get reply;

  /// No description provided for @deleteConversation.
  ///
  /// In tr, this message translates to:
  /// **'Sohbeti sil'**
  String get deleteConversation;

  /// No description provided for @deleteConversationTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bu sohbet silinsin mi?'**
  String get deleteConversationTitle;

  /// No description provided for @deleteConversationBody.
  ///
  /// In tr, this message translates to:
  /// **'Sadece senden silinir; karşı taraf kendi kopyasını görmeye devam eder.'**
  String get deleteConversationBody;

  /// No description provided for @delete.
  ///
  /// In tr, this message translates to:
  /// **'Sil'**
  String get delete;

  /// No description provided for @messageRequestBadge.
  ///
  /// In tr, this message translates to:
  /// **'mesaj isteği'**
  String get messageRequestBadge;

  /// No description provided for @today.
  ///
  /// In tr, this message translates to:
  /// **'Bugün'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In tr, this message translates to:
  /// **'Dün'**
  String get yesterday;

  /// No description provided for @giftboxesAreFoundOnTheMap.
  ///
  /// In tr, this message translates to:
  /// **'Bu kişinin Giftbox\'ları haritada bulunur. Yakınına gittiğinde açabilirsin.'**
  String get giftboxesAreFoundOnTheMap;

  /// No description provided for @removeFriendShort.
  ///
  /// In tr, this message translates to:
  /// **'Çıkar'**
  String get removeFriendShort;

  /// No description provided for @cannotSendNotFriends.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaş değilsiniz. Bu kullanıcı yalnızca arkadaşlarından gelen mesajları kabul ediyor.'**
  String get cannotSendNotFriends;

  /// No description provided for @cannotSendAwaiting.
  ///
  /// In tr, this message translates to:
  /// **'Mesaj isteğin iletildi. Kabul edilene kadar yeni mesaj gönderemezsin.'**
  String get cannotSendAwaiting;

  /// No description provided for @cannotSendBlocked.
  ///
  /// In tr, this message translates to:
  /// **'Bu kişiyle mesajlaşamazsın.'**
  String get cannotSendBlocked;

  /// No description provided for @onlineStatus.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimiçi görün'**
  String get onlineStatus;

  /// No description provided for @onlineStatusBody.
  ///
  /// In tr, this message translates to:
  /// **'Kapatırsan çevrimiçi görünmezsin ve kimsenin çevrimiçi olduğunu göremezsin.'**
  String get onlineStatusBody;

  /// No description provided for @unmatch.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşmeyi kaldır'**
  String get unmatch;

  /// No description provided for @unmatchTitle.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşme kaldırılsın mı?'**
  String get unmatchTitle;

  /// No description provided for @unmatchBody.
  ///
  /// In tr, this message translates to:
  /// **'Sohbet senden silinir ve bu kişinin sana yazma izni geri alınır. Ayarın \"sadece arkadaşlar\" ise artık sana mesaj gönderemez.'**
  String get unmatchBody;

  /// No description provided for @blockedPeople.
  ///
  /// In tr, this message translates to:
  /// **'Engellenenler'**
  String get blockedPeople;

  /// No description provided for @removedMatches.
  ///
  /// In tr, this message translates to:
  /// **'Kaldırılan eşleşmeler'**
  String get removedMatches;

  /// No description provided for @noBlockedPeople.
  ///
  /// In tr, this message translates to:
  /// **'Engellediğin kimse yok'**
  String get noBlockedPeople;

  /// No description provided for @noBlockedPeopleBody.
  ///
  /// In tr, this message translates to:
  /// **'Birini engellersen burada görünür ve buradan geri alabilirsin.'**
  String get noBlockedPeopleBody;

  /// No description provided for @noRemovedMatches.
  ///
  /// In tr, this message translates to:
  /// **'Kaldırdığın eşleşme yok'**
  String get noRemovedMatches;

  /// No description provided for @noRemovedMatchesBody.
  ///
  /// In tr, this message translates to:
  /// **'Bir sohbetin eşleşmesini kaldırırsan burada görünür ve buradan geri açabilirsin.'**
  String get noRemovedMatchesBody;

  /// No description provided for @unblock.
  ///
  /// In tr, this message translates to:
  /// **'Engeli kaldır'**
  String get unblock;

  /// No description provided for @unblockTitle.
  ///
  /// In tr, this message translates to:
  /// **'Engel kaldırılsın mı?'**
  String get unblockTitle;

  /// No description provided for @unblockBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu kişi seni tekrar görebilir ve mesaj ayarına göre sana yazabilir. Arkadaşlığınız geri gelmez.'**
  String get unblockBody;

  /// No description provided for @unblocked.
  ///
  /// In tr, this message translates to:
  /// **'Engel kaldırıldı'**
  String get unblocked;

  /// No description provided for @rematch.
  ///
  /// In tr, this message translates to:
  /// **'Geri aç'**
  String get rematch;

  /// No description provided for @rematchTitle.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşme geri açılsın mı?'**
  String get rematchTitle;

  /// No description provided for @rematchBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu kişi sana tekrar mesaj gönderebilir. Sohbet gelen kutuna döner.'**
  String get rematchBody;

  /// No description provided for @rematched.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşme geri açıldı'**
  String get rematched;

  /// No description provided for @blockedAndRemoved.
  ///
  /// In tr, this message translates to:
  /// **'Engellenenler ve kaldırılan eşleşmeler'**
  String get blockedAndRemoved;

  /// No description provided for @blockedAndRemovedBody.
  ///
  /// In tr, this message translates to:
  /// **'Listeyi gör, engeli kaldır, eşleşmeyi geri aç'**
  String get blockedAndRemovedBody;

  /// No description provided for @post.
  ///
  /// In tr, this message translates to:
  /// **'Gönderi'**
  String get post;

  /// No description provided for @newPost.
  ///
  /// In tr, this message translates to:
  /// **'Yeni gönderi'**
  String get newPost;

  /// No description provided for @share.
  ///
  /// In tr, this message translates to:
  /// **'Paylaş'**
  String get share;

  /// No description provided for @postShared.
  ///
  /// In tr, this message translates to:
  /// **'Gönderi paylaşıldı'**
  String get postShared;

  /// No description provided for @postDeleted.
  ///
  /// In tr, this message translates to:
  /// **'Gönderi silindi'**
  String get postDeleted;

  /// No description provided for @deletePost.
  ///
  /// In tr, this message translates to:
  /// **'Gönderiyi sil'**
  String get deletePost;

  /// No description provided for @deletePostTitle.
  ///
  /// In tr, this message translates to:
  /// **'Gönderi silinsin mi?'**
  String get deletePostTitle;

  /// No description provided for @deletePostBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu gönderi ve beğenileri kalıcı olarak kaldırılır. Bu işlem geri alınamaz.'**
  String get deletePostBody;

  /// No description provided for @postOptions.
  ///
  /// In tr, this message translates to:
  /// **'Gönderi'**
  String get postOptions;

  /// No description provided for @openPost.
  ///
  /// In tr, this message translates to:
  /// **'Gönderiyi aç'**
  String get openPost;

  /// No description provided for @noPostsYet.
  ///
  /// In tr, this message translates to:
  /// **'Henüz gönderi yok'**
  String get noPostsYet;

  /// No description provided for @noPostsYetBody.
  ///
  /// In tr, this message translates to:
  /// **'Paylaştığın fotoğraflar profilinde burada durur.'**
  String get noPostsYetBody;

  /// No description provided for @noPostsYetTheirs.
  ///
  /// In tr, this message translates to:
  /// **'Henüz gönderi paylaşmamış'**
  String get noPostsYetTheirs;

  /// No description provided for @shareFirstPost.
  ///
  /// In tr, this message translates to:
  /// **'İlk gönderini paylaş'**
  String get shareFirstPost;

  /// No description provided for @postUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Gönderi bulunamadı'**
  String get postUnavailable;

  /// No description provided for @postUnavailableBody.
  ///
  /// In tr, this message translates to:
  /// **'Silinmiş, kaldırılmış ya da görme iznin olmayan bir gönderi.'**
  String get postUnavailableBody;

  /// No description provided for @reportPostTitle.
  ///
  /// In tr, this message translates to:
  /// **'Gönderiyi bildir'**
  String get reportPostTitle;

  /// No description provided for @like.
  ///
  /// In tr, this message translates to:
  /// **'Beğen'**
  String get like;

  /// No description provided for @unlike.
  ///
  /// In tr, this message translates to:
  /// **'Beğeniyi geri al'**
  String get unlike;

  /// No description provided for @cropPhoto.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğrafı kırp'**
  String get cropPhoto;

  /// No description provided for @cropPhotoHint.
  ///
  /// In tr, this message translates to:
  /// **'Kaydırarak konumlandır, sıkıştırarak yakınlaştır. Tüm gönderiler aynı 4:5 çerçevede paylaşılır.'**
  String get cropPhotoHint;

  /// No description provided for @photoAccessDenied.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraflara erişilemedi'**
  String get photoAccessDenied;

  /// No description provided for @postPhotoHint.
  ///
  /// In tr, this message translates to:
  /// **'En fazla 10 fotoğraf. Her biri 4:5 olarak kırpılır.'**
  String get postPhotoHint;

  /// No description provided for @reorderPhotosHint.
  ///
  /// In tr, this message translates to:
  /// **'Sıralamak için fotoğrafı basılı tutup sürükle.'**
  String get reorderPhotosHint;

  /// No description provided for @captionHint.
  ///
  /// In tr, this message translates to:
  /// **'Bir açıklama yaz...'**
  String get captionHint;

  /// No description provided for @postDailyLimitReached.
  ///
  /// In tr, this message translates to:
  /// **'Günlük {limit} gönderi sınırına ulaştın. Yarın devam edebilirsin.'**
  String postDailyLimitReached(int limit);

  /// No description provided for @postAspectInvalid.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf 4:5 çerçevede değil. Tekrar kırpmayı dene.'**
  String get postAspectInvalid;

  /// No description provided for @postTooFast.
  ///
  /// In tr, this message translates to:
  /// **'Çok hızlı paylaşıyorsun. Biraz bekle.'**
  String get postTooFast;

  /// No description provided for @hapticFeedback.
  ///
  /// In tr, this message translates to:
  /// **'Titreşimli geri bildirim'**
  String get hapticFeedback;

  /// No description provided for @hapticFeedbackBody.
  ///
  /// In tr, this message translates to:
  /// **'Dokunduğunda telefon hafifçe karşılık verir.'**
  String get hapticFeedbackBody;

  /// No description provided for @tapSound.
  ///
  /// In tr, this message translates to:
  /// **'Dokunma sesi'**
  String get tapSound;

  /// No description provided for @tapSoundBody.
  ///
  /// In tr, this message translates to:
  /// **'Dokunduğunda kısa bir ses çalar.'**
  String get tapSoundBody;

  /// No description provided for @giftboxRingHint.
  ///
  /// In tr, this message translates to:
  /// **'{count} giftbox burada. Birine dokun ya da halkada parmağını gezdirip bırak.'**
  String giftboxRingHint(int count);

  /// No description provided for @bio.
  ///
  /// In tr, this message translates to:
  /// **'Biyografi'**
  String get bio;

  /// No description provided for @bioHint.
  ///
  /// In tr, this message translates to:
  /// **'Kısa bir şey yaz'**
  String get bioHint;

  /// No description provided for @notificationsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bildirimler'**
  String get notificationsTitle;

  /// No description provided for @noNotifications.
  ///
  /// In tr, this message translates to:
  /// **'Henüz bildirim yok'**
  String get noNotifications;

  /// No description provided for @noNotificationsBody.
  ///
  /// In tr, this message translates to:
  /// **'Biri seni eklediğinde, gönderini beğendiğinde ya da giftbox\'ını açtığında burada görürsün.'**
  String get noNotificationsBody;

  /// No description provided for @notifiedFriendRequest.
  ///
  /// In tr, this message translates to:
  /// **'sana arkadaşlık isteği gönderdi.'**
  String get notifiedFriendRequest;

  /// No description provided for @notifiedFriendAccepted.
  ///
  /// In tr, this message translates to:
  /// **'arkadaşlık isteğini kabul etti 🎉'**
  String get notifiedFriendAccepted;

  /// No description provided for @notifiedMessageRequest.
  ///
  /// In tr, this message translates to:
  /// **'sana bir mesaj isteği gönderdi.'**
  String get notifiedMessageRequest;

  /// No description provided for @notifiedPostLiked.
  ///
  /// In tr, this message translates to:
  /// **'gönderini beğendi.'**
  String get notifiedPostLiked;

  /// No description provided for @notifiedGiftboxOpened.
  ///
  /// In tr, this message translates to:
  /// **'giftbox\'ını açtı 🎁'**
  String get notifiedGiftboxOpened;

  /// No description provided for @notifiedSomething.
  ///
  /// In tr, this message translates to:
  /// **'bir şey yaptı.'**
  String get notifiedSomething;

  /// No description provided for @twoPeople.
  ///
  /// In tr, this message translates to:
  /// **'{first} ve {second}'**
  String twoPeople(Object first, Object second);

  /// No description provided for @oneAndOthers.
  ///
  /// In tr, this message translates to:
  /// **'{first} ve {count} diğer kişi'**
  String oneAndOthers(Object first, int count);

  /// No description provided for @twoAndOthers.
  ///
  /// In tr, this message translates to:
  /// **'{first}, {second} ve {count} diğer kişi'**
  String twoAndOthers(Object first, Object second, int count);

  /// No description provided for @pendingFriendRequests.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşlık İstekleri'**
  String get pendingFriendRequests;

  /// No description provided for @pendingFriendRequestsBody.
  ///
  /// In tr, this message translates to:
  /// **'{first} + {count} diğer'**
  String pendingFriendRequestsBody(Object first, int count);

  /// No description provided for @lastSevenDays.
  ///
  /// In tr, this message translates to:
  /// **'Son 7 gün'**
  String get lastSevenDays;

  /// No description provided for @earlier.
  ///
  /// In tr, this message translates to:
  /// **'Daha önce'**
  String get earlier;

  /// No description provided for @inAppSound.
  ///
  /// In tr, this message translates to:
  /// **'Uygulama İçi Bildirim Sesi'**
  String get inAppSound;

  /// No description provided for @inAppSoundBody.
  ///
  /// In tr, this message translates to:
  /// **'Yeni bir bildirim geldiğinde ve listeler yenilendiğinde kısa bir ses çalar.'**
  String get inAppSoundBody;

  /// No description provided for @retry.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar dene'**
  String get retry;

  /// No description provided for @errorGeneric.
  ///
  /// In tr, this message translates to:
  /// **'Bir şeyler ters gitti'**
  String get errorGeneric;

  /// No description provided for @notifications.
  ///
  /// In tr, this message translates to:
  /// **'Bildirimler'**
  String get notifications;

  /// No description provided for @premiumTagline.
  ///
  /// In tr, this message translates to:
  /// **'ile Şehrin Hakimi Ol'**
  String get premiumTagline;

  /// No description provided for @premiumClose.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get premiumClose;

  /// No description provided for @premiumFree.
  ///
  /// In tr, this message translates to:
  /// **'Ücretsiz'**
  String get premiumFree;

  /// No description provided for @premiumBenefitRadius.
  ///
  /// In tr, this message translates to:
  /// **'{km} km yarıçap ile şehrin hakimi ol'**
  String premiumBenefitRadius(int km);

  /// No description provided for @premiumBenefitRadiusBody.
  ///
  /// In tr, this message translates to:
  /// **'Ücretsiz sürümde 1 km. Premium ile şehrin öbür ucundaki giftbox\'a da ulaşırsın.'**
  String get premiumBenefitRadiusBody;

  /// No description provided for @premiumBenefitBadge.
  ///
  /// In tr, this message translates to:
  /// **'Profiline premium rozeti ekle'**
  String get premiumBenefitBadge;

  /// No description provided for @premiumBenefitBadgeBody.
  ///
  /// In tr, this message translates to:
  /// **'Adının yanında, göründüğün her yerde.'**
  String get premiumBenefitBadgeBody;

  /// No description provided for @premiumBenefitUnlimited.
  ///
  /// In tr, this message translates to:
  /// **'Sınırsız mesaj ve sınırsız arkadaşlık isteği'**
  String get premiumBenefitUnlimited;

  /// No description provided for @premiumBenefitUnlimitedBody.
  ///
  /// In tr, this message translates to:
  /// **'Günlük sınır yok.'**
  String get premiumBenefitUnlimitedBody;

  /// No description provided for @premiumBenefitCoins.
  ///
  /// In tr, this message translates to:
  /// **'Günlük ödüller 2 katı'**
  String get premiumBenefitCoins;

  /// No description provided for @premiumBenefitCoinsBody.
  ///
  /// In tr, this message translates to:
  /// **'GiftCoin Topla\'daki her günün ödülü ikiye katlanır.'**
  String get premiumBenefitCoinsBody;

  /// No description provided for @premiumBenefitVisitors.
  ///
  /// In tr, this message translates to:
  /// **'Profilini görüntüleyenleri ve giftbox\'ını kimin açtığını gör'**
  String get premiumBenefitVisitors;

  /// No description provided for @premiumBenefitVisitorsBody.
  ///
  /// In tr, this message translates to:
  /// **'İsimleriyle ve saatiyle.'**
  String get premiumBenefitVisitorsBody;

  /// No description provided for @premiumValueFreeRadius.
  ///
  /// In tr, this message translates to:
  /// **'1 km'**
  String get premiumValueFreeRadius;

  /// No description provided for @premiumValuePremiumRadius.
  ///
  /// In tr, this message translates to:
  /// **'{km} km'**
  String premiumValuePremiumRadius(int km);

  /// No description provided for @premiumValueLimited.
  ///
  /// In tr, this message translates to:
  /// **'Günde 5 kişi'**
  String get premiumValueLimited;

  /// No description provided for @premiumValueUnlimited.
  ///
  /// In tr, this message translates to:
  /// **'Sınırsız'**
  String get premiumValueUnlimited;

  /// No description provided for @premiumValueSingle.
  ///
  /// In tr, this message translates to:
  /// **'1×'**
  String get premiumValueSingle;

  /// No description provided for @premiumValueNone.
  ///
  /// In tr, this message translates to:
  /// **'Yok'**
  String get premiumValueNone;

  /// No description provided for @premiumPlanWeekly.
  ///
  /// In tr, this message translates to:
  /// **'Haftalık'**
  String get premiumPlanWeekly;

  /// No description provided for @premiumPlanMonthly.
  ///
  /// In tr, this message translates to:
  /// **'Aylık'**
  String get premiumPlanMonthly;

  /// No description provided for @premiumPlanYearly.
  ///
  /// In tr, this message translates to:
  /// **'Yıllık'**
  String get premiumPlanYearly;

  /// No description provided for @premiumPopular.
  ///
  /// In tr, this message translates to:
  /// **'En çok tercih edilen'**
  String get premiumPopular;

  /// No description provided for @premiumSave.
  ///
  /// In tr, this message translates to:
  /// **'%{percent} indirim'**
  String premiumSave(int percent);

  /// No description provided for @premiumPerWeek.
  ///
  /// In tr, this message translates to:
  /// **'haftalık {price}'**
  String premiumPerWeek(Object price);

  /// No description provided for @premiumInsteadOf.
  ///
  /// In tr, this message translates to:
  /// **'{price} yerine'**
  String premiumInsteadOf(Object price);

  /// No description provided for @premiumCta.
  ///
  /// In tr, this message translates to:
  /// **'Şimdi Premium\'a Geç'**
  String get premiumCta;

  /// No description provided for @premiumRenewNote.
  ///
  /// In tr, this message translates to:
  /// **'Abonelik dönem sonunda otomatik yenilenir. Dilediğin an mağaza ayarlarından iptal edebilirsin.'**
  String get premiumRenewNote;

  /// No description provided for @premiumRestore.
  ///
  /// In tr, this message translates to:
  /// **'Satın alımları geri yükle'**
  String get premiumRestore;

  /// No description provided for @premiumTerms.
  ///
  /// In tr, this message translates to:
  /// **'Kullanım Koşulları'**
  String get premiumTerms;

  /// No description provided for @premiumPrivacy.
  ///
  /// In tr, this message translates to:
  /// **'Gizlilik'**
  String get premiumPrivacy;

  /// No description provided for @premiumRestoreNone.
  ///
  /// In tr, this message translates to:
  /// **'Geri yüklenecek bir satın alım bulunamadı.'**
  String get premiumRestoreNone;

  /// No description provided for @premiumWelcome.
  ///
  /// In tr, this message translates to:
  /// **'Artık şehrin hakimisin'**
  String get premiumWelcome;

  /// No description provided for @premiumWelcomeBody.
  ///
  /// In tr, this message translates to:
  /// **'Premium açıldı. Yarıçapın {km} km.'**
  String premiumWelcomeBody(int km);

  /// No description provided for @premiumActive.
  ///
  /// In tr, this message translates to:
  /// **'Premium aktif'**
  String get premiumActive;

  /// No description provided for @premiumManage.
  ///
  /// In tr, this message translates to:
  /// **'Aboneliği yönet'**
  String get premiumManage;

  /// No description provided for @visitors.
  ///
  /// In tr, this message translates to:
  /// **'Profilime bakanlar'**
  String get visitors;

  /// No description provided for @visitorsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz kimse bakmadı'**
  String get visitorsEmpty;

  /// No description provided for @visitorsEmptyBody.
  ///
  /// In tr, this message translates to:
  /// **'Biri profilini açtığında burada görürsün.'**
  String get visitorsEmptyBody;

  /// No description provided for @visitorsUnique.
  ///
  /// In tr, this message translates to:
  /// **'{count} kişi'**
  String visitorsUnique(int count);

  /// No description provided for @visitorsTotal.
  ///
  /// In tr, this message translates to:
  /// **'{count} ziyaret'**
  String visitorsTotal(int count);

  /// No description provided for @visitorsLockedMore.
  ///
  /// In tr, this message translates to:
  /// **'+{count} kişi daha'**
  String visitorsLockedMore(int count);

  /// No description provided for @visitorsUnlock.
  ///
  /// In tr, this message translates to:
  /// **'Hepsini görmek için Premium\'a geç'**
  String get visitorsUnlock;

  /// No description provided for @visitorsVisitCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} kez baktı'**
  String visitorsVisitCount(int count);

  /// No description provided for @visitorsHiddenName.
  ///
  /// In tr, this message translates to:
  /// **'Gizli'**
  String get visitorsHiddenName;

  /// No description provided for @giftboxViewers.
  ///
  /// In tr, this message translates to:
  /// **'Giftbox\'ını açanlar'**
  String get giftboxViewers;

  /// No description provided for @giftboxViewersLocked.
  ///
  /// In tr, this message translates to:
  /// **'Kimlerin açtığını görmek için Premium\'a geç'**
  String get giftboxViewersLocked;

  /// No description provided for @giftboxViewersEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Bu giftbox\'ı henüz kimse açmadı'**
  String get giftboxViewersEmpty;

  /// No description provided for @openedAt.
  ///
  /// In tr, this message translates to:
  /// **'{time} açtı'**
  String openedAt(Object time);

  /// No description provided for @limitFriendRequests.
  ///
  /// In tr, this message translates to:
  /// **'Günlük arkadaşlık isteği hakkın doldu'**
  String get limitFriendRequests;

  /// No description provided for @limitFriendRequestsBody.
  ///
  /// In tr, this message translates to:
  /// **'Ücretsiz sürümde günde {limit} istek gönderebilirsin. Premium ile sınır yok.'**
  String limitFriendRequestsBody(int limit);

  /// No description provided for @limitConversationsDaily.
  ///
  /// In tr, this message translates to:
  /// **'Günlük hakkını doldurdun'**
  String get limitConversationsDaily;

  /// No description provided for @limitConversationsDailyBody.
  ///
  /// In tr, this message translates to:
  /// **'Ücretsiz sürümde günde {limit} kişiyle sohbet edebilirsin. Yazıştığın kişilere yazmaya devam edebilirsin.'**
  String limitConversationsDailyBody(int limit);

  /// No description provided for @goPremium.
  ///
  /// In tr, this message translates to:
  /// **'Premium\'a Geç'**
  String get goPremium;

  /// No description provided for @later.
  ///
  /// In tr, this message translates to:
  /// **'Daha sonra'**
  String get later;

  /// No description provided for @limitResetsIn.
  ///
  /// In tr, this message translates to:
  /// **'Yenilenmesine {duration} kaldı'**
  String limitResetsIn(Object duration);

  /// No description provided for @limitConversationsLeft.
  ///
  /// In tr, this message translates to:
  /// **'{used}/{limit} kişi'**
  String limitConversationsLeft(int used, int limit);

  /// No description provided for @unlockWithPremium.
  ///
  /// In tr, this message translates to:
  /// **'Premium ile {radius} yarıçapta aç'**
  String unlockWithPremium(Object radius);

  /// No description provided for @photoAccessTitle.
  ///
  /// In tr, this message translates to:
  /// **'Galeriye erişim gerekiyor'**
  String get photoAccessTitle;

  /// No description provided for @photoAccessBody.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraflarını buradan seçebilmek için Giftbox\'ın galerine bakabilmesi gerekiyor. Ayarlardan izin verebilirsin.'**
  String get photoAccessBody;

  /// No description provided for @addCaption.
  ///
  /// In tr, this message translates to:
  /// **'Bir açıklama ekle...'**
  String get addCaption;

  /// No description provided for @recents.
  ///
  /// In tr, this message translates to:
  /// **'Son Kaydedilenler'**
  String get recents;

  /// No description provided for @pickerNext.
  ///
  /// In tr, this message translates to:
  /// **'İleri'**
  String get pickerNext;

  /// No description provided for @dropAction.
  ///
  /// In tr, this message translates to:
  /// **'Bırak'**
  String get dropAction;

  /// No description provided for @fullScreen.
  ///
  /// In tr, this message translates to:
  /// **'Tam ekran'**
  String get fullScreen;

  /// No description provided for @dailyRewards.
  ///
  /// In tr, this message translates to:
  /// **'GiftCoin Topla'**
  String get dailyRewards;

  /// No description provided for @dailyRewardsSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'7 gün üst üste giriş yap — bir gün kaçırırsan seri başa döner'**
  String get dailyRewardsSubtitle;

  /// No description provided for @dailyRewardsDay.
  ///
  /// In tr, this message translates to:
  /// **'{day}. Gün'**
  String dailyRewardsDay(int day);

  /// No description provided for @dailyRewardsClaim.
  ///
  /// In tr, this message translates to:
  /// **'{amount} GiftCoin Topla'**
  String dailyRewardsClaim(int amount);

  /// No description provided for @dailyRewardsClaimed.
  ///
  /// In tr, this message translates to:
  /// **'Bugünkü ödülünü aldın'**
  String get dailyRewardsClaimed;

  /// No description provided for @dailyRewardsNext.
  ///
  /// In tr, this message translates to:
  /// **'Sonraki ödüle {duration}'**
  String dailyRewardsNext(Object duration);

  /// No description provided for @dailyRewardsStreak.
  ///
  /// In tr, this message translates to:
  /// **'{day}/7 gün'**
  String dailyRewardsStreak(int day);

  /// No description provided for @dailyRewardsPremiumLocked.
  ///
  /// In tr, this message translates to:
  /// **'Premium\'a geçerek günlük ekstra GiftCoin topla'**
  String get dailyRewardsPremiumLocked;

  /// No description provided for @dailyRewardsGot.
  ///
  /// In tr, this message translates to:
  /// **'+{amount} GiftCoin'**
  String dailyRewardsGot(int amount);

  /// No description provided for @giftCoinBalance.
  ///
  /// In tr, this message translates to:
  /// **'{amount} GiftCoin'**
  String giftCoinBalance(int amount);

  /// No description provided for @dailyRewardsNextShort.
  ///
  /// In tr, this message translates to:
  /// **'Sonraki ödül'**
  String get dailyRewardsNextShort;

  /// No description provided for @buyGiftCoins.
  ///
  /// In tr, this message translates to:
  /// **'GiftCoin Al'**
  String get buyGiftCoins;

  /// No description provided for @buyGiftCoinsSubtitle.
  ///
  /// In tr, this message translates to:
  /// **'Bakiyene ekle, istediğin zaman kullan'**
  String get buyGiftCoinsSubtitle;

  /// No description provided for @giftCoinProductNote.
  ///
  /// In tr, this message translates to:
  /// **'Tek seferlik satın alımdır. Yüklenen GiftCoin\'ler hesabında kalır, süresi dolmaz ve otomatik yenilenmez.'**
  String get giftCoinProductNote;

  /// No description provided for @restorePurchases.
  ///
  /// In tr, this message translates to:
  /// **'Satın alımları geri yükle'**
  String get restorePurchases;

  /// No description provided for @purchasePending.
  ///
  /// In tr, this message translates to:
  /// **'Satın alma işlemi hazırlanıyor…'**
  String get purchasePending;

  /// No description provided for @purchaseSoon.
  ///
  /// In tr, this message translates to:
  /// **'Satın alma yakında açılacak'**
  String get purchaseSoon;

  /// No description provided for @purchaseSoonBody.
  ///
  /// In tr, this message translates to:
  /// **'GiftCoin paketleri mağaza bağlantısı tamamlandığında alınabilecek.'**
  String get purchaseSoonBody;

  /// No description provided for @popular.
  ///
  /// In tr, this message translates to:
  /// **'POPÜLER'**
  String get popular;

  /// No description provided for @cameraUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Kameraya ulaşılamıyor. Ayarlardan izin verebilirsin.'**
  String get cameraUnavailable;

  /// No description provided for @cameraFlash.
  ///
  /// In tr, this message translates to:
  /// **'Flaş'**
  String get cameraFlash;

  /// No description provided for @cameraFlip.
  ///
  /// In tr, this message translates to:
  /// **'Kamerayı çevir'**
  String get cameraFlip;

  /// No description provided for @genderQuestion.
  ///
  /// In tr, this message translates to:
  /// **'Sen kimsin?'**
  String get genderQuestion;

  /// No description provided for @genderQuestionBody.
  ///
  /// In tr, this message translates to:
  /// **'GiftBox\'ları haritada ve Keşfet\'te kime göstereceğimizi buna göre belirliyoruz.'**
  String get genderQuestionBody;

  /// No description provided for @genderOnce.
  ///
  /// In tr, this message translates to:
  /// **'Bu seçim bir kez yapılır ve sonradan değiştirilemez.'**
  String get genderOnce;

  /// No description provided for @gender.
  ///
  /// In tr, this message translates to:
  /// **'Cinsiyet'**
  String get gender;

  /// No description provided for @genderFemale.
  ///
  /// In tr, this message translates to:
  /// **'Kadın'**
  String get genderFemale;

  /// No description provided for @genderMale.
  ///
  /// In tr, this message translates to:
  /// **'Erkek'**
  String get genderMale;

  /// No description provided for @genderRequired.
  ///
  /// In tr, this message translates to:
  /// **'Devam etmek için bir seçim yap'**
  String get genderRequired;

  /// No description provided for @genderAlreadySet.
  ///
  /// In tr, this message translates to:
  /// **'Bu hesap için cinsiyet zaten belirlenmiş.'**
  String get genderAlreadySet;

  /// No description provided for @filterAll.
  ///
  /// In tr, this message translates to:
  /// **'Tümü'**
  String get filterAll;

  /// No description provided for @discoverTitle.
  ///
  /// In tr, this message translates to:
  /// **'Keşfet'**
  String get discoverTitle;

  /// No description provided for @discoverIntroTitle.
  ///
  /// In tr, this message translates to:
  /// **'Diğer şehirlerdeki GiftBox\'ları açmaya hazır mısın?'**
  String get discoverIntroTitle;

  /// No description provided for @discoverIntroBody.
  ///
  /// In tr, this message translates to:
  /// **'Haritanın ulaşamadığı her yerden, rastgele.'**
  String get discoverIntroBody;

  /// No description provided for @discoverIntroCost.
  ///
  /// In tr, this message translates to:
  /// **'Açılan her GiftBox için {amount} GiftCoin harcanır ve kaydırmaya başladığın an bakiyenden otomatik olarak düşer.'**
  String discoverIntroCost(int amount);

  /// No description provided for @discoverStart.
  ///
  /// In tr, this message translates to:
  /// **'Kaydırmaya Başla'**
  String get discoverStart;

  /// No description provided for @discoverEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Tüm GiftBox\'ları gördün'**
  String get discoverEmpty;

  /// No description provided for @discoverEmptyBody.
  ///
  /// In tr, this message translates to:
  /// **'Şehrinde ve diğer illerde yeni bir GiftBox bırakıldığı zaman tekrar kaydırmaya başlayabilirsin.'**
  String get discoverEmptyBody;

  /// No description provided for @discoverInsufficient.
  ///
  /// In tr, this message translates to:
  /// **'GiftCoin bakiyen yetmiyor'**
  String get discoverInsufficient;

  /// No description provided for @discoverInsufficientBody.
  ///
  /// In tr, this message translates to:
  /// **'Kaydırmaya devam etmek için {amount} GiftCoin gerekiyor.'**
  String discoverInsufficientBody(int amount);

  /// No description provided for @discoverSwipeHint.
  ///
  /// In tr, this message translates to:
  /// **'Sonraki için yukarı kaydır'**
  String get discoverSwipeHint;

  /// No description provided for @distanceAway.
  ///
  /// In tr, this message translates to:
  /// **'{distance} uzakta'**
  String distanceAway(String distance);

  /// No description provided for @reportReasonMisleadingGender.
  ///
  /// In tr, this message translates to:
  /// **'Yanıltıcı cinsiyet tercihi'**
  String get reportReasonMisleadingGender;

  /// No description provided for @reportReasonCopyright.
  ///
  /// In tr, this message translates to:
  /// **'Telif hakkı ihlali'**
  String get reportReasonCopyright;

  /// No description provided for @discoverBack.
  ///
  /// In tr, this message translates to:
  /// **'Haritaya dön'**
  String get discoverBack;

  /// No description provided for @manageSubscription.
  ///
  /// In tr, this message translates to:
  /// **'Aboneliğimi Yönet'**
  String get manageSubscription;

  /// No description provided for @manageSubscriptionTitle.
  ///
  /// In tr, this message translates to:
  /// **'Aboneliğin'**
  String get manageSubscriptionTitle;

  /// No description provided for @subscriptionPlanWeekly.
  ///
  /// In tr, this message translates to:
  /// **'Haftalık Premium'**
  String get subscriptionPlanWeekly;

  /// No description provided for @subscriptionPlanMonthly.
  ///
  /// In tr, this message translates to:
  /// **'Aylık Premium'**
  String get subscriptionPlanMonthly;

  /// No description provided for @subscriptionPlanYearly.
  ///
  /// In tr, this message translates to:
  /// **'Yıllık Premium'**
  String get subscriptionPlanYearly;

  /// No description provided for @subscriptionRenews.
  ///
  /// In tr, this message translates to:
  /// **'Yenilenme: {date}'**
  String subscriptionRenews(String date);

  /// No description provided for @subscriptionEnds.
  ///
  /// In tr, this message translates to:
  /// **'Bitiş: {date}'**
  String subscriptionEnds(String date);

  /// No description provided for @subscriptionAutoRenewOn.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik yenileme açık'**
  String get subscriptionAutoRenewOn;

  /// No description provided for @subscriptionAutoRenewOff.
  ///
  /// In tr, this message translates to:
  /// **'Otomatik yenileme kapalı'**
  String get subscriptionAutoRenewOff;

  /// No description provided for @subscriptionSandbox.
  ///
  /// In tr, this message translates to:
  /// **'TestFlight (Sandbox) aboneliği'**
  String get subscriptionSandbox;

  /// No description provided for @subscriptionNone.
  ///
  /// In tr, this message translates to:
  /// **'Aktif aboneliğin yok'**
  String get subscriptionNone;

  /// No description provided for @subscriptionNoneBody.
  ///
  /// In tr, this message translates to:
  /// **'Premium\'a geçtiğinde aboneliğini buradan görebilir ve yönetebilirsin.'**
  String get subscriptionNoneBody;

  /// No description provided for @subscriptionManageInStore.
  ///
  /// In tr, this message translates to:
  /// **'App Store\'da Yönet'**
  String get subscriptionManageInStore;

  /// No description provided for @subscriptionManageNote.
  ///
  /// In tr, this message translates to:
  /// **'İptal, plan değişikliği ve ödeme bilgileri App Store\'da yönetilir. Apple aboneliği bizim değil senin hesabına bağlar; bu yüzden bu düğme seni oraya götürür.'**
  String get subscriptionManageNote;

  /// No description provided for @purchaseFailed.
  ///
  /// In tr, this message translates to:
  /// **'Satın alma tamamlanamadı'**
  String get purchaseFailed;

  /// No description provided for @purchaseFailedBody.
  ///
  /// In tr, this message translates to:
  /// **'Ödeme alınmadı. Tekrar deneyebilirsin.'**
  String get purchaseFailedBody;

  /// No description provided for @purchaseOwnedElsewhere.
  ///
  /// In tr, this message translates to:
  /// **'Bu abonelik başka bir Giftbox hesabına bağlı.'**
  String get purchaseOwnedElsewhere;

  /// No description provided for @purchaseOwnedElsewhereBody.
  ///
  /// In tr, this message translates to:
  /// **'Aynı Apple hesabıyla alınan bir abonelik yalnızca tek bir Giftbox hesabında geçerli olur. O hesapla giriş yap ya da başka bir Apple hesabı kullan.'**
  String get purchaseOwnedElsewhereBody;

  /// No description provided for @restoreDone.
  ///
  /// In tr, this message translates to:
  /// **'Satın alımlar geri yüklendi'**
  String get restoreDone;

  /// No description provided for @restoreNothing.
  ///
  /// In tr, this message translates to:
  /// **'Geri yüklenecek satın alım bulunamadı'**
  String get restoreNothing;

  /// No description provided for @coinsCredited.
  ///
  /// In tr, this message translates to:
  /// **'{amount} GiftCoin yüklendi'**
  String coinsCredited(int amount);

  /// No description provided for @premiumCurrentPlan.
  ///
  /// In tr, this message translates to:
  /// **'MEVCUT PLAN'**
  String get premiumCurrentPlan;

  /// No description provided for @premiumSwitchPlan.
  ///
  /// In tr, this message translates to:
  /// **'Plana Geç'**
  String get premiumSwitchPlan;

  /// No description provided for @premiumYourPlan.
  ///
  /// In tr, this message translates to:
  /// **'Mevcut Planın'**
  String get premiumYourPlan;

  /// No description provided for @myPlan.
  ///
  /// In tr, this message translates to:
  /// **'Planım'**
  String get myPlan;

  /// No description provided for @planFree.
  ///
  /// In tr, this message translates to:
  /// **'Free'**
  String get planFree;

  /// No description provided for @planPremium.
  ///
  /// In tr, this message translates to:
  /// **'Premium'**
  String get planPremium;

  /// No description provided for @termsOfUse.
  ///
  /// In tr, this message translates to:
  /// **'Kullanım Koşulları'**
  String get termsOfUse;

  /// No description provided for @privacyPolicy.
  ///
  /// In tr, this message translates to:
  /// **'Gizlilik Politikası'**
  String get privacyPolicy;

  /// No description provided for @about.
  ///
  /// In tr, this message translates to:
  /// **'Hakkında'**
  String get about;

  /// No description provided for @support.
  ///
  /// In tr, this message translates to:
  /// **'Destek'**
  String get support;

  /// No description provided for @supportBody.
  ///
  /// In tr, this message translates to:
  /// **'Yardım, SSS ve iletişim'**
  String get supportBody;

  /// No description provided for @phoneNumberOptional.
  ///
  /// In tr, this message translates to:
  /// **'Telefon numarası (isteğe bağlı)'**
  String get phoneNumberOptional;

  /// No description provided for @deleteGiftboxTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bu GiftBox silinsin mi?'**
  String get deleteGiftboxTitle;

  /// No description provided for @deleteGiftboxBody.
  ///
  /// In tr, this message translates to:
  /// **'Haritadan ve profilinden kalıcı olarak kalkar. Bu işlem geri alınamaz.'**
  String get deleteGiftboxBody;

  /// No description provided for @giftboxDeleted.
  ///
  /// In tr, this message translates to:
  /// **'GiftBox silindi'**
  String get giftboxDeleted;

  /// No description provided for @birthDate.
  ///
  /// In tr, this message translates to:
  /// **'Doğum tarihi'**
  String get birthDate;

  /// No description provided for @birthDateHint.
  ///
  /// In tr, this message translates to:
  /// **'GG.AA.YYYY'**
  String get birthDateHint;

  /// No description provided for @birthDatePick.
  ///
  /// In tr, this message translates to:
  /// **'Takvimden seç'**
  String get birthDatePick;

  /// No description provided for @birthDateInvalid.
  ///
  /// In tr, this message translates to:
  /// **'Geçerli bir tarih gir'**
  String get birthDateInvalid;

  /// No description provided for @birthDateTooYoung.
  ///
  /// In tr, this message translates to:
  /// **'GiftBox 18 yaş ve üzeri içindir'**
  String get birthDateTooYoung;

  /// No description provided for @birthDateLocked.
  ///
  /// In tr, this message translates to:
  /// **'Doğum tarihi bir kez girilir ve sonradan değiştirilemez'**
  String get birthDateLocked;

  /// No description provided for @kvkkConsent.
  ///
  /// In tr, this message translates to:
  /// **'Kişisel Verilerin Korunması Kanunu Aydınlatma Metni\'ni okudum ve kabul ediyorum.'**
  String get kvkkConsent;

  /// No description provided for @kvkkNotice.
  ///
  /// In tr, this message translates to:
  /// **'Aydınlatma Metni'**
  String get kvkkNotice;

  /// No description provided for @kvkkRequired.
  ///
  /// In tr, this message translates to:
  /// **'Devam etmek için aydınlatma metnini kabul etmelisin'**
  String get kvkkRequired;

  /// No description provided for @watchAdEarn.
  ///
  /// In tr, this message translates to:
  /// **'Reklam izle · {amount} GiftCoin kazan'**
  String watchAdEarn(int amount);

  /// No description provided for @watchAdCountdown.
  ///
  /// In tr, this message translates to:
  /// **'İzleme hakkının yenilenmesine {time} kaldı'**
  String watchAdCountdown(String time);

  /// No description provided for @watchAdUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Şu anda gösterilecek reklam yok, birazdan tekrar dene'**
  String get watchAdUnavailable;

  /// No description provided for @watchAdIncomplete.
  ///
  /// In tr, this message translates to:
  /// **'Reklam tamamlanmadı, hakkın düşmedi'**
  String get watchAdIncomplete;

  /// No description provided for @watchAdLimit.
  ///
  /// In tr, this message translates to:
  /// **'Bugünlük izleme hakkın doldu'**
  String get watchAdLimit;

  /// No description provided for @streakDay.
  ///
  /// In tr, this message translates to:
  /// **'{day}. gün'**
  String streakDay(int day);

  /// No description provided for @watchAdPending.
  ///
  /// In tr, this message translates to:
  /// **'Ödülün birazdan hesabına geçecek'**
  String get watchAdPending;

  /// No description provided for @linkProfileMissing.
  ///
  /// In tr, this message translates to:
  /// **'Hesap bulunamadı'**
  String get linkProfileMissing;

  /// No description provided for @linkProfileMissingBody.
  ///
  /// In tr, this message translates to:
  /// **'Bu kod artık bir hesaba açılmıyor. Kod değişmiş ya da hesap kapanmış olabilir.'**
  String get linkProfileMissingBody;

  /// No description provided for @referralTitle.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşını Getir'**
  String get referralTitle;

  /// No description provided for @referralHeadline.
  ///
  /// In tr, this message translates to:
  /// **'{amount} GiftCoin\'e kadar kazan!'**
  String referralHeadline(int amount);

  /// No description provided for @referralHow.
  ///
  /// In tr, this message translates to:
  /// **'nasıl kazanırım?'**
  String get referralHow;

  /// No description provided for @referralUsed.
  ///
  /// In tr, this message translates to:
  /// **'{count} kişi katıldı'**
  String referralUsed(int count);

  /// No description provided for @referralRemaining.
  ///
  /// In tr, this message translates to:
  /// **'{count} hakkın kaldı'**
  String referralRemaining(int count);

  /// No description provided for @referralShare.
  ///
  /// In tr, this message translates to:
  /// **'Kodu Paylaş'**
  String get referralShare;

  /// No description provided for @referralCopied.
  ///
  /// In tr, this message translates to:
  /// **'Kod kopyalandı'**
  String get referralCopied;

  /// No description provided for @referralShareText.
  ///
  /// In tr, this message translates to:
  /// **'GiftBox\'a gel! Kayıt olurken referans kodumu gir, ikimiz de kazanalım — sana {amount} GiftCoin. Kod: {code} {link}'**
  String referralShareText(int amount, String code, String link);

  /// No description provided for @referralStepShare.
  ///
  /// In tr, this message translates to:
  /// **'Kodunu arkadaşınla paylaş.'**
  String get referralStepShare;

  /// No description provided for @referralStepEnter.
  ///
  /// In tr, this message translates to:
  /// **'Arkadaşın kayıt olurken kodu girsin — ona hemen {amount} GiftCoin.'**
  String referralStepEnter(int amount);

  /// No description provided for @referralStepEarn.
  ///
  /// In tr, this message translates to:
  /// **'Her katılan için sana {amount} GiftCoin, en fazla {max} kişiye kadar.'**
  String referralStepEarn(int amount, int max);

  /// No description provided for @referralLegalJoin.
  ///
  /// In tr, this message translates to:
  /// **'ve'**
  String get referralLegalJoin;

  /// No description provided for @referralLegalTail.
  ///
  /// In tr, this message translates to:
  /// **'kampanya için de geçerlidir.'**
  String get referralLegalTail;

  /// No description provided for @referralField.
  ///
  /// In tr, this message translates to:
  /// **'Referans Kodu'**
  String get referralField;

  /// No description provided for @referralFieldHint.
  ///
  /// In tr, this message translates to:
  /// **'İsteğe bağlı'**
  String get referralFieldHint;

  /// No description provided for @referralFieldBody.
  ///
  /// In tr, this message translates to:
  /// **'Bir arkadaşının kodu varsa buraya yaz: sana {invitee}, ona {referrer} GiftCoin.'**
  String referralFieldBody(int invitee, int referrer);

  /// No description provided for @referralInvalid.
  ///
  /// In tr, this message translates to:
  /// **'Bu kod bir hesaba ait değil'**
  String get referralInvalid;

  /// No description provided for @referralExhausted.
  ///
  /// In tr, this message translates to:
  /// **'Bu kodun hakkı dolmuş'**
  String get referralExhausted;

  /// No description provided for @notifReferral.
  ///
  /// In tr, this message translates to:
  /// **'senin kodunla üye oldu'**
  String get notifReferral;

  /// No description provided for @referralSettingsBody.
  ///
  /// In tr, this message translates to:
  /// **'Kodunu paylaş, ikiniz de GiftCoin kazanın'**
  String get referralSettingsBody;

  /// No description provided for @notifPromptTitle.
  ///
  /// In tr, this message translates to:
  /// **'GiftBox\'lardan Geri Kalma'**
  String get notifPromptTitle;

  /// No description provided for @notifPromptBody.
  ///
  /// In tr, this message translates to:
  /// **'Yakınına bırakılan kutulardan, mesajlardan ve kazandığın ödüllerden haberdar olmak için bildirimlere izin ver.'**
  String get notifPromptBody;

  /// No description provided for @notifPromptAllow.
  ///
  /// In tr, this message translates to:
  /// **'İzin Ver'**
  String get notifPromptAllow;

  /// No description provided for @promptDismiss.
  ///
  /// In tr, this message translates to:
  /// **'Yoksay'**
  String get promptDismiss;

  /// No description provided for @referralPromptTitle.
  ///
  /// In tr, this message translates to:
  /// **'GiftCoin Kazanma Şansı'**
  String get referralPromptTitle;

  /// No description provided for @referralPromptBody.
  ///
  /// In tr, this message translates to:
  /// **'Hâlâ {count} arkadaşını davet ederek GiftCoin kazanabilirsin.'**
  String referralPromptBody(int count);

  /// No description provided for @referralPromptInvite.
  ///
  /// In tr, this message translates to:
  /// **'Davet Et'**
  String get referralPromptInvite;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
