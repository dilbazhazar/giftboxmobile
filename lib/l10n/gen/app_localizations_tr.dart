// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appName => 'Giftbox';

  @override
  String get onboardingTitle1 => 'Yakınında bir sürpriz var';

  @override
  String get onboardingBody1 =>
      'Giftbox harita üzerinde çalışır. Etrafındaki insanların bıraktığı sürprizleri keşfet.';

  @override
  String get onboardingTitle2 => 'Bulunduğun yere bırak';

  @override
  String get onboardingBody2 =>
      'Giftbox tam olarak durduğun konuma bırakılır. Konum sonradan değiştirilemez.';

  @override
  String get onboardingTitle3 => '24 saat sonra kaybolur';

  @override
  String get onboardingBody3 =>
      'Her Giftbox 24 saat yaşar. Kaçırırsan bir daha göremezsin.';

  @override
  String get onboardingTitle4 => 'Tanış, sohbet et';

  @override
  String get onboardingBody4 =>
      'Açtığın Giftbox\'ın sahibine arkadaşlık isteği gönder veya mesaj at.';

  @override
  String get skip => 'Atla';

  @override
  String get next => 'Devam';

  @override
  String get start => 'Başla';

  @override
  String get welcomeTagline => 'Yakınındaki sürprizleri keşfet';

  @override
  String get continueWithGoogle => 'Google ile devam et';

  @override
  String get continueWithApple => 'Apple ile devam et';

  @override
  String get continueWithEmail => 'E-posta ile devam et';

  @override
  String get termsNotice =>
      'Devam ederek Kullanım Koşulları ve Gizlilik Politikası\'nı kabul etmiş olursun.';

  @override
  String get signingIn => 'Giriş yapılıyor...';

  @override
  String get completeSignUpTitle => 'Kaydını tamamla';

  @override
  String get completeSignUpBody =>
      'Son bir adım kaldı. Telefon numaran hesabını güvende tutar ve arkadaşlarının seni bulmasını kolaylaştırır.';

  @override
  String get phoneNumber => 'Telefon numarası';

  @override
  String get country => 'Ülke';

  @override
  String get searchCountry => 'Ülke ara';

  @override
  String get completeSignUp => 'KAYDOLMAYI TAMAMLA';

  @override
  String phoneDigitsRequired(int count) {
    return '$count haneli numaranı gir';
  }

  @override
  String get phoneInvalid => 'Geçerli bir telefon numarası gir';

  @override
  String get cancelSignUpTitle => 'Kayıttan vazgeç?';

  @override
  String get cancelSignUpBody =>
      'Şimdi çıkarsan hesabın oluşturulmaz ve hiçbir bilgin saklanmaz.';

  @override
  String get cancelSignUpConfirm => 'Vazgeç';

  @override
  String get cancelSignUpKeep => 'Devam et';

  @override
  String get errorSignInConfiguration =>
      'Google girişi yapılandırılmamış. Biraz sonra tekrar dene.';

  @override
  String get errorSignInFailed => 'Google ile giriş yapılamadı';

  @override
  String signedInAs(String email) {
    return '$email ile giriş yapıldı';
  }

  @override
  String get fullName => 'Ad Soyad';

  @override
  String get fullNameHint => 'Adın ve soyadın';

  @override
  String get fullNameRequired => 'Ad ve soyadını gir';

  @override
  String get username => 'Kullanıcı adı';

  @override
  String get usernameAvailable => 'Kullanılabilir';

  @override
  String get usernameTaken => 'Bu kullanıcı adı alınmış';

  @override
  String get usernameInvalid => '3-20 karakter; harf, rakam ve alt çizgi';

  @override
  String get usernameHelp =>
      'Arkadaşların seni bu adla bulur. Sonradan değiştirebilirsin.';

  @override
  String get phoneAlreadyRegistered => 'Bu numara başka bir hesapta kayıtlı';

  @override
  String get myProfile => 'Profilim';

  @override
  String get emailAddress => 'E-posta adresi';

  @override
  String get cannotBeChanged => 'Değiştirilemez';

  @override
  String get save => 'Kaydet';

  @override
  String get saved => 'Kaydedildi';

  @override
  String get deleteAccount => 'Hesabımı Sil';

  @override
  String get deleteAccountWarningTitle => 'Hesabın kalıcı olarak silinsin mi?';

  @override
  String get deleteAccountWarningBody =>
      'Giftbox\'ların, gönderilerin, mesajların ve arkadaşlıkların kalıcı olarak silinir. Bu işlem geri alınamaz.';

  @override
  String get deleteAccountConfirmHint =>
      'Bu işlem geri alınamaz. Silmek istediğinden emin misin?';

  @override
  String get deleteAccountContinue => 'Devam et ve doğrula';

  @override
  String get deleteAccountDone => 'Hesabın silindi';

  @override
  String get reauthenticationFailed =>
      'Doğrulama başarısız. Hesabına ait Google hesabıyla giriş yapmalısın.';

  @override
  String get deviceTheme => 'Cihaz Teması';

  @override
  String get deviceLanguage => 'Cihaz Dili';

  @override
  String get account => 'Hesap';

  @override
  String get preferences => 'Tercihler';

  @override
  String get reportGiftboxTitle => 'Bu Giftbox\'ı bildir?';

  @override
  String get reportGiftboxBody =>
      'İçerik moderasyon ekibimize iletilir. Bildirimin gizli tutulur.';

  @override
  String get reportReasonPrompt =>
      'Ne olduğunu seçersen ekibimiz daha hızlı bakar.';

  @override
  String get reportReasonSpam => 'Spam veya yanıltıcı';

  @override
  String get reportReasonNudity => 'Müstehcen içerik';

  @override
  String get reportReasonHarassment => 'Taciz veya zorbalık';

  @override
  String get reportReasonHate => 'Nefret söylemi';

  @override
  String get reportReasonViolence => 'Şiddet';

  @override
  String get reportReasonSelfHarm => 'Kendine zarar verme';

  @override
  String get reportReasonIllegal => 'Yasa dışı içerik';

  @override
  String get reportReasonOther => 'Başka bir sebep';

  @override
  String get reportSelf => 'Kendi içeriğini bildiremezsin';

  @override
  String get reportUserTitle => 'Bu kişiyi bildir';

  @override
  String get reportSent => 'Bildirimin alındı';

  @override
  String get reportSentBody => 'İnceleyip gerekli işlemi yapacağız.';

  @override
  String get friendRequestSent => 'Arkadaşlık isteği gönderildi';

  @override
  String get friendRequestFailed => 'İstek gönderilemedi';

  @override
  String get friendRequestRetry => 'Tekrar deneyebilirsin.';

  @override
  String get requestPending => 'İstek Gönderildi';

  @override
  String get openFullScreen => 'Görseli tam ekran aç';

  @override
  String get closeViewer => 'Kapat';

  @override
  String timeLeft(String time) {
    return '$time kaldı';
  }

  @override
  String get blocked => 'Engellendi';

  @override
  String get messageRequestsSetting => 'Mesaj Alma İstekleri';

  @override
  String get messagePolicyEveryone => 'Herkes';

  @override
  String get messagePolicyEveryoneDetail =>
      'Herkes sana doğrudan mesaj gönderebilir.';

  @override
  String get messagePolicyFriends => 'Sadece Arkadaşlar';

  @override
  String get messagePolicyFriendsDetail =>
      'Arkadaşların doğrudan mesaj gönderir, diğerleri istek kutuna düşer.';

  @override
  String get messagePolicyExplainer =>
      'Bu ayar, seni tanımayan kişilerin mesajlarının nereye düşeceğini belirler. Her iki durumda da kimse seni rahatsız edemeden önce kararı sen verirsin.';

  @override
  String get tabDirect => 'Direkt';

  @override
  String get tabRequests => 'İstekler';

  @override
  String get acceptRequest => 'Kabul Et';

  @override
  String get deleteRequest => 'Sil';

  @override
  String get blockUser => 'Engelle';

  @override
  String get reportUser => 'Kullanıcıyı bildir';

  @override
  String get emptyRequestsTitle => 'Henüz mesaj isteğin yok';

  @override
  String get emptyRequestsBody =>
      'Seni tanımayan kullanıcıların mesajları burada görünecek. Kabul edene kadar sohbete dönüşmez.';

  @override
  String get emptyDirectTitle => 'Henüz mesajın yok';

  @override
  String get emptyDirectBody =>
      'Bir Giftbox aç, sahibine yaz. Sohbetlerin burada birikir.';

  @override
  String get requestAccepted => 'İstek kabul edildi';

  @override
  String get requestDeleted => 'İstek silindi';

  @override
  String get userBlockedFeedback => 'Kullanıcı engellendi';

  @override
  String blockUserTitle(String name) {
    return '$name engellensin mi?';
  }

  @override
  String get blockUserBody =>
      'Sana mesaj gönderemez, arkadaşlık isteği atamaz ve Giftbox\'larını göremez. İstediğin zaman geri alabilirsin.';

  @override
  String get requestNotice =>
      'Bu bir mesaj isteği. Kabul edersen sohbete dönüşür.';

  @override
  String get privacy => 'Gizlilik';

  @override
  String get editAvatar => 'Fotoğrafı Değiştir';

  @override
  String get removeAvatar => 'Fotoğrafı Kaldır';

  @override
  String get removeAvatarTitle => 'Profil fotoğrafın kaldırılsın mı?';

  @override
  String get removeAvatarBody =>
      'Profilinde baş harfin görünür. İstediğin zaman yeni bir fotoğraf yükleyebilirsin.';

  @override
  String get avatarUpdated => 'Profil fotoğrafın güncellendi';

  @override
  String get avatarRemoved => 'Profil fotoğrafın kaldırıldı';

  @override
  String get avatarFailed => 'Fotoğraf yüklenemedi';

  @override
  String get avatarFailedBody =>
      'Bağlantını kontrol edip tekrar deneyebilirsin.';

  @override
  String get adjustPhoto => 'Fotoğrafı ayarla';

  @override
  String get adjustPhotoHint =>
      'Kaydırarak konumlandır, iki parmakla yakınlaştır.';

  @override
  String get zoom => 'Yakınlaştırma';

  @override
  String get editAvatarSemantics => 'Profil fotoğrafını düzenle';

  @override
  String get edit => 'Düzenle';

  @override
  String get recropAvatar => 'Yeniden Kırp';

  @override
  String get avatarLoadFailed => 'Fotoğraf açılamadı';

  @override
  String get viewAvatarSemantics => 'Profil fotoğrafını büyüt';

  @override
  String get chooseFromGallery => 'Galeriden seç';

  @override
  String get takePhoto => 'Fotoğraf çek';

  @override
  String get navMap => 'Harita';

  @override
  String get navDiscover => 'Keşfet';

  @override
  String get navMessages => 'Mesajlar';

  @override
  String get navProfile => 'Profil';

  @override
  String get nearbyBannerTitle => 'Yakınında bir Giftbox var!';

  @override
  String nearbyBannerDistance(String distance) {
    return '$distance uzakta';
  }

  @override
  String get tooFar => 'Çok uzak';

  @override
  String tooFarBody(String distance, String radius) {
    return 'Bu Giftbox $distance uzakta. Sen $radius yarıçapındakileri açabilirsin.';
  }

  @override
  String get getCloser => 'Açmak için yaklaşman gerekiyor';

  @override
  String get locationPermissionTitle => 'Konum izni gerekli';

  @override
  String get locationPermissionBody =>
      'Giftbox harita tabanlı çalışır. Yakınındaki kutuları görebilmek için konum iznine ihtiyacımız var.';

  @override
  String get grantPermission => 'İzin ver';

  @override
  String get openSettings => 'Ayarları aç';

  @override
  String get myLocation => 'Konumum';

  @override
  String get locationPermissionPrimary => 'Konum iznine izin ver';

  @override
  String get locationPermissionPrivacy =>
      'Konumun kimseyle paylaşılmaz. Yalnızca yakınındaki Giftbox\'ları bulmak ve bıraktığın Giftbox\'ı yerleştirmek için kullanılır.';

  @override
  String get locationServiceDisabled =>
      'Cihazının konum servisi kapalı. Açman gerekiyor.';

  @override
  String get locationDeniedForever =>
      'Konum izni kapalı. Ayarlardan açabilirsin.';

  @override
  String get skipForNow => 'Şimdilik geç';

  @override
  String get locationGranted => 'İzin verildi';

  @override
  String get locationNotGranted => 'İzin verilmedi';

  @override
  String get locationHowToGrant =>
      'Android izni kalıcı olarak reddettiyse sistem penceresini bir daha göstermez. Ayarlar → İzinler → Konum yolundan \"Uygulamayı kullanırken\" seçmen gerekiyor.';

  @override
  String get createGiftboxTitle => 'Giftbox Bırak';

  @override
  String get media => 'Medya';

  @override
  String get addPhoto => 'Fotoğraf ekle';

  @override
  String get messageOptional => 'Mesaj (Opsiyonel)';

  @override
  String get writeSomething => 'Bir şeyler yaz...';

  @override
  String get location => 'Konum';

  @override
  String get currentLocation => 'Mevcut konumunuz';

  @override
  String get locationImmutableNotice =>
      'Giftbox bulunduğun mevcut konuma bırakılacak. Konum değiştirilemez.';

  @override
  String get accessArea => 'Erişim Alanı';

  @override
  String get accessFree => '1 KM (Ücretsiz)';

  @override
  String get accessPremium => '30 KM (Premium)';

  @override
  String get accessAreaInfo =>
      'Erişim alanı, Giftbox\'ını kimlerin açabileceğini belirler. Premium ile 30 KM.';

  @override
  String get dropGiftbox => 'GIFTBOX BIRAK';

  @override
  String get giftboxDropped => 'Giftbox bırakıldı!';

  @override
  String get openedBy => 'Açanlar';

  @override
  String get noViewsYet => 'Bu Giftbox\'ı henüz kimse açmadı';

  @override
  String get myGiftboxes => 'Giftbox\'larım';

  @override
  String get yourGiftbox => 'Senin Giftbox\'ın';

  @override
  String get noGiftboxesYet => 'Henüz Giftbox bırakmadın';

  @override
  String get noGiftboxesYetBody =>
      'Bulunduğun yere bir tane bırak, 24 saat boyunca yakınındakiler açabilsin.';

  @override
  String get addSecondPhoto => 'İkinci fotoğraf (opsiyonel)';

  @override
  String get photoCountHint =>
      'En az 1, en fazla 2 fotoğraf. Dikey görseller en iyi görünür.';

  @override
  String get removePhoto => 'Kaldır';

  @override
  String get friendAdded => 'Arkadaşlık isteği gönderildi';

  @override
  String get alreadyFriends => 'Arkadaşsınız';

  @override
  String get icon => 'İkon';

  @override
  String get nearbyGiftboxes => 'Yakındaki Giftboxlar';

  @override
  String droppedAgo(String time) {
    return '$time bırakıldı';
  }

  @override
  String get locked => 'Kilitli';

  @override
  String get outOfRange => 'Erişim alanı dışında';

  @override
  String get emptyNearbyBody => 'Biraz dolaş ya da ilk Giftbox\'ı sen bırak.';

  @override
  String get giftboxDetail => 'Giftbox Detayı';

  @override
  String viewCount(int count) {
    return '$count görüntüleme';
  }

  @override
  String get sendMessage => 'Mesaj Gönder';

  @override
  String get addFriend => 'Arkadaş Ekle';

  @override
  String get viewProfile => 'Profili Gör';

  @override
  String get report => 'Rapor Et';

  @override
  String expiresIn(String time) {
    return '$time sonra kaybolacak';
  }

  @override
  String get profile => 'Profil';

  @override
  String get posts => 'Gönderi';

  @override
  String get friends => 'Arkadaş';

  @override
  String get giftboxes => 'Giftbox';

  @override
  String get friendCode => 'Arkadaş Kodu';

  @override
  String get shareProfile => 'Profili Paylaş';

  @override
  String get editProfile => 'Profili Düzenle';

  @override
  String get settings => 'Ayarlar';

  @override
  String get messages => 'Mesajlar';

  @override
  String get search => 'Ara';

  @override
  String get typeMessage => 'Mesaj yaz...';

  @override
  String get online => 'Çevrimiçi';

  @override
  String get offline => 'Çevrimdışı';

  @override
  String get typing => 'yazıyor...';

  @override
  String lastSeen(String time) {
    return 'Son görülme $time';
  }

  @override
  String get noMessages => 'Henüz mesajın yok';

  @override
  String get replyingTo => 'Yanıtlanıyor';

  @override
  String get photo => 'Fotoğraf';

  @override
  String get friendsTitle => 'Arkadaşlar';

  @override
  String get myFriends => 'Arkadaşlarım';

  @override
  String get friendRequests => 'Arkadaş İstekleri';

  @override
  String get friendCodeIntro => 'Bu kodu okutan kişi seni doğrudan bulur.';

  @override
  String get shareCode => 'Paylaş';

  @override
  String get copyCode => 'Kodu kopyala';

  @override
  String get codeCopied => 'Arkadaş kodun kopyalandı';

  @override
  String shareCodeMessage(String code) {
    return 'Giftbox\'ta beni ekle: $code';
  }

  @override
  String get shareFailed => 'Paylaşım açılamadı';

  @override
  String get addFriendByCode => 'Arkadaşlık koduyla ekle';

  @override
  String get accept => 'Kabul et';

  @override
  String get reject => 'Reddet';

  @override
  String get message => 'Mesaj';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get theme => 'Tema';

  @override
  String get language => 'Dil';

  @override
  String get logout => 'Çıkış yap';

  @override
  String get premium => 'Premium';

  @override
  String get premiumSubtitle =>
      '30 KM erişim, özel ikonlar, gelişmiş analizler';

  @override
  String get cancel => 'Vazgeç';

  @override
  String get friendCodeNotFound => 'Bu kodla bir hesap bulunamadı';

  @override
  String get friendRequestPending => 'İstek zaten gönderildi';

  @override
  String get friendRequestDeclined => 'Bu istek yakın zamanda reddedildi';

  @override
  String get friendRequestBlocked => 'Bu kişiye istek gönderemezsin';

  @override
  String get more => 'Daha fazla';

  @override
  String get friendRequestAccepted => 'Arkadaş eklendi';

  @override
  String get friendRequestDeclinedDone => 'İstek reddedildi';

  @override
  String get removeFriend => 'Arkadaşlıktan çıkar';

  @override
  String get removeFriendTitle => 'Arkadaşlıktan çıkarılsın mı?';

  @override
  String get removeFriendBody =>
      'Birbirinizi listeden kaldıracağız. İstediğinizde tekrar ekleyebilirsiniz.';

  @override
  String get refresh => 'Yenile';

  @override
  String get comingSoon => 'Yakında';

  @override
  String get profileUnavailable => 'Bu profil görüntülenemiyor';

  @override
  String get requestSentLabel => 'İstek gönderildi';

  @override
  String get reply => 'Yanıtla';

  @override
  String get deleteConversation => 'Sohbeti sil';

  @override
  String get deleteConversationTitle => 'Bu sohbet silinsin mi?';

  @override
  String get deleteConversationBody =>
      'Sadece senden silinir; karşı taraf kendi kopyasını görmeye devam eder.';

  @override
  String get delete => 'Sil';

  @override
  String get messageRequestBadge => 'mesaj isteği';

  @override
  String get today => 'Bugün';

  @override
  String get yesterday => 'Dün';

  @override
  String get giftboxesAreFoundOnTheMap =>
      'Bu kişinin Giftbox\'ları haritada bulunur. Yakınına gittiğinde açabilirsin.';

  @override
  String get removeFriendShort => 'Çıkar';

  @override
  String get cannotSendNotFriends =>
      'Arkadaş değilsiniz. Bu kullanıcı yalnızca arkadaşlarından gelen mesajları kabul ediyor.';

  @override
  String get cannotSendAwaiting =>
      'Mesaj isteğin iletildi. Kabul edilene kadar yeni mesaj gönderemezsin.';

  @override
  String get cannotSendBlocked => 'Bu kişiyle mesajlaşamazsın.';

  @override
  String get onlineStatus => 'Çevrimiçi görün';

  @override
  String get onlineStatusBody =>
      'Kapatırsan çevrimiçi görünmezsin ve kimsenin çevrimiçi olduğunu göremezsin.';

  @override
  String get unmatch => 'Eşleşmeyi kaldır';

  @override
  String get unmatchTitle => 'Eşleşme kaldırılsın mı?';

  @override
  String get unmatchBody =>
      'Sohbet senden silinir ve bu kişinin sana yazma izni geri alınır. Ayarın \"sadece arkadaşlar\" ise artık sana mesaj gönderemez.';

  @override
  String get blockedPeople => 'Engellenenler';

  @override
  String get removedMatches => 'Kaldırılan eşleşmeler';

  @override
  String get noBlockedPeople => 'Engellediğin kimse yok';

  @override
  String get noBlockedPeopleBody =>
      'Birini engellersen burada görünür ve buradan geri alabilirsin.';

  @override
  String get noRemovedMatches => 'Kaldırdığın eşleşme yok';

  @override
  String get noRemovedMatchesBody =>
      'Bir sohbetin eşleşmesini kaldırırsan burada görünür ve buradan geri açabilirsin.';

  @override
  String get unblock => 'Engeli kaldır';

  @override
  String get unblockTitle => 'Engel kaldırılsın mı?';

  @override
  String get unblockBody =>
      'Bu kişi seni tekrar görebilir ve mesaj ayarına göre sana yazabilir. Arkadaşlığınız geri gelmez.';

  @override
  String get unblocked => 'Engel kaldırıldı';

  @override
  String get rematch => 'Geri aç';

  @override
  String get rematchTitle => 'Eşleşme geri açılsın mı?';

  @override
  String get rematchBody =>
      'Bu kişi sana tekrar mesaj gönderebilir. Sohbet gelen kutuna döner.';

  @override
  String get rematched => 'Eşleşme geri açıldı';

  @override
  String get blockedAndRemoved => 'Engellenenler ve kaldırılan eşleşmeler';

  @override
  String get blockedAndRemovedBody =>
      'Listeyi gör, engeli kaldır, eşleşmeyi geri aç';

  @override
  String get post => 'Gönderi';

  @override
  String get newPost => 'Yeni gönderi';

  @override
  String get share => 'Paylaş';

  @override
  String get postShared => 'Gönderi paylaşıldı';

  @override
  String get postDeleted => 'Gönderi silindi';

  @override
  String get deletePost => 'Gönderiyi sil';

  @override
  String get deletePostTitle => 'Gönderi silinsin mi?';

  @override
  String get deletePostBody =>
      'Bu gönderi ve beğenileri kalıcı olarak kaldırılır. Bu işlem geri alınamaz.';

  @override
  String get postOptions => 'Gönderi';

  @override
  String get openPost => 'Gönderiyi aç';

  @override
  String get noPostsYet => 'Henüz gönderi yok';

  @override
  String get noPostsYetBody =>
      'Paylaştığın fotoğraflar profilinde burada durur.';

  @override
  String get noPostsYetTheirs => 'Henüz gönderi paylaşmamış';

  @override
  String get shareFirstPost => 'İlk gönderini paylaş';

  @override
  String get postUnavailable => 'Gönderi bulunamadı';

  @override
  String get postUnavailableBody =>
      'Silinmiş, kaldırılmış ya da görme iznin olmayan bir gönderi.';

  @override
  String get reportPostTitle => 'Gönderiyi bildir';

  @override
  String get like => 'Beğen';

  @override
  String get unlike => 'Beğeniyi geri al';

  @override
  String get cropPhoto => 'Fotoğrafı kırp';

  @override
  String get cropPhotoHint =>
      'Kaydırarak konumlandır, sıkıştırarak yakınlaştır. Tüm gönderiler aynı 4:5 çerçevede paylaşılır.';

  @override
  String get photoAccessDenied => 'Fotoğraflara erişilemedi';

  @override
  String get postPhotoHint =>
      'En fazla 10 fotoğraf. Her biri 4:5 olarak kırpılır.';

  @override
  String get reorderPhotosHint =>
      'Sıralamak için fotoğrafı basılı tutup sürükle.';

  @override
  String get captionHint => 'Bir açıklama yaz...';

  @override
  String postDailyLimitReached(int limit) {
    return 'Günlük $limit gönderi sınırına ulaştın. Yarın devam edebilirsin.';
  }

  @override
  String get postAspectInvalid =>
      'Fotoğraf 4:5 çerçevede değil. Tekrar kırpmayı dene.';

  @override
  String get postTooFast => 'Çok hızlı paylaşıyorsun. Biraz bekle.';

  @override
  String get hapticFeedback => 'Titreşimli geri bildirim';

  @override
  String get hapticFeedbackBody =>
      'Dokunduğunda telefon hafifçe karşılık verir.';

  @override
  String get tapSound => 'Dokunma sesi';

  @override
  String get tapSoundBody => 'Dokunduğunda kısa bir ses çalar.';

  @override
  String giftboxRingHint(int count) {
    return '$count giftbox burada. Birine dokun ya da halkada parmağını gezdirip bırak.';
  }

  @override
  String get bio => 'Biyografi';

  @override
  String get bioHint => 'Kısa bir şey yaz';

  @override
  String get notificationsTitle => 'Bildirimler';

  @override
  String get noNotifications => 'Henüz bildirim yok';

  @override
  String get noNotificationsBody =>
      'Biri seni eklediğinde, gönderini beğendiğinde ya da giftbox\'ını açtığında burada görürsün.';

  @override
  String get notifiedFriendRequest => 'sana arkadaşlık isteği gönderdi.';

  @override
  String get notifiedFriendAccepted => 'arkadaşlık isteğini kabul etti 🎉';

  @override
  String get notifiedMessageRequest => 'sana bir mesaj isteği gönderdi.';

  @override
  String get notifiedPostLiked => 'gönderini beğendi.';

  @override
  String get notifiedGiftboxOpened => 'giftbox\'ını açtı 🎁';

  @override
  String get notifiedSomething => 'bir şey yaptı.';

  @override
  String twoPeople(Object first, Object second) {
    return '$first ve $second';
  }

  @override
  String oneAndOthers(Object first, int count) {
    return '$first ve $count diğer kişi';
  }

  @override
  String twoAndOthers(Object first, Object second, int count) {
    return '$first, $second ve $count diğer kişi';
  }

  @override
  String get pendingFriendRequests => 'Arkadaşlık İstekleri';

  @override
  String pendingFriendRequestsBody(Object first, int count) {
    return '$first + $count diğer';
  }

  @override
  String get lastSevenDays => 'Son 7 gün';

  @override
  String get earlier => 'Daha önce';

  @override
  String get inAppSound => 'Uygulama İçi Bildirim Sesi';

  @override
  String get inAppSoundBody =>
      'Yeni bir bildirim geldiğinde ve listeler yenilendiğinde kısa bir ses çalar.';

  @override
  String get retry => 'Tekrar dene';

  @override
  String get errorGeneric => 'Bir şeyler ters gitti';

  @override
  String get notifications => 'Bildirimler';

  @override
  String get premiumTagline => 'ile Şehrin Hakimi Ol';

  @override
  String get premiumClose => 'Kapat';

  @override
  String get premiumFree => 'Ücretsiz';

  @override
  String premiumBenefitRadius(int km) {
    return '$km km yarıçap ile şehrin hakimi ol';
  }

  @override
  String get premiumBenefitRadiusBody =>
      'Ücretsiz sürümde 1 km. Premium ile şehrin öbür ucundaki giftbox\'a da ulaşırsın.';

  @override
  String get premiumBenefitBadge => 'Profiline premium rozeti ekle';

  @override
  String get premiumBenefitBadgeBody => 'Adının yanında, göründüğün her yerde.';

  @override
  String get premiumBenefitUnlimited =>
      'Sınırsız mesaj ve sınırsız arkadaşlık isteği';

  @override
  String get premiumBenefitUnlimitedBody => 'Günlük sınır yok.';

  @override
  String get premiumBenefitCoins => 'Günlük ödüller 2 katı';

  @override
  String get premiumBenefitCoinsBody =>
      'GiftCoin Topla\'daki her günün ödülü ikiye katlanır.';

  @override
  String get premiumBenefitVisitors =>
      'Profilini görüntüleyenleri ve giftbox\'ını kimin açtığını gör';

  @override
  String get premiumBenefitVisitorsBody => 'İsimleriyle ve saatiyle.';

  @override
  String get premiumValueFreeRadius => '1 km';

  @override
  String premiumValuePremiumRadius(int km) {
    return '$km km';
  }

  @override
  String get premiumValueLimited => 'Günde 5 kişi';

  @override
  String get premiumValueUnlimited => 'Sınırsız';

  @override
  String get premiumValueSingle => '1×';

  @override
  String get premiumValueNone => 'Yok';

  @override
  String get premiumPlanWeekly => 'Haftalık';

  @override
  String get premiumPlanMonthly => 'Aylık';

  @override
  String get premiumPlanYearly => 'Yıllık';

  @override
  String get premiumPopular => 'En çok tercih edilen';

  @override
  String premiumSave(int percent) {
    return '%$percent indirim';
  }

  @override
  String premiumPerWeek(Object price) {
    return 'haftalık $price';
  }

  @override
  String premiumInsteadOf(Object price) {
    return '$price yerine';
  }

  @override
  String get premiumCta => 'Şimdi Premium\'a Geç';

  @override
  String get premiumRenewNote =>
      'Abonelik dönem sonunda otomatik yenilenir. Dilediğin an mağaza ayarlarından iptal edebilirsin.';

  @override
  String get premiumRestore => 'Satın alımları geri yükle';

  @override
  String get premiumTerms => 'Kullanım Koşulları';

  @override
  String get premiumPrivacy => 'Gizlilik';

  @override
  String get premiumRestoreNone => 'Geri yüklenecek bir satın alım bulunamadı.';

  @override
  String get premiumWelcome => 'Artık şehrin hakimisin';

  @override
  String premiumWelcomeBody(int km) {
    return 'Premium açıldı. Yarıçapın $km km.';
  }

  @override
  String get premiumActive => 'Premium aktif';

  @override
  String get premiumManage => 'Aboneliği yönet';

  @override
  String get visitors => 'Profilime bakanlar';

  @override
  String get visitorsEmpty => 'Henüz kimse bakmadı';

  @override
  String get visitorsEmptyBody => 'Biri profilini açtığında burada görürsün.';

  @override
  String visitorsUnique(int count) {
    return '$count kişi';
  }

  @override
  String visitorsTotal(int count) {
    return '$count ziyaret';
  }

  @override
  String visitorsLockedMore(int count) {
    return '+$count kişi daha';
  }

  @override
  String get visitorsUnlock => 'Hepsini görmek için Premium\'a geç';

  @override
  String visitorsVisitCount(int count) {
    return '$count kez baktı';
  }

  @override
  String get visitorsHiddenName => 'Gizli';

  @override
  String get giftboxViewers => 'Giftbox\'ını açanlar';

  @override
  String get giftboxViewersLocked =>
      'Kimlerin açtığını görmek için Premium\'a geç';

  @override
  String get giftboxViewersEmpty => 'Bu giftbox\'ı henüz kimse açmadı';

  @override
  String openedAt(Object time) {
    return '$time açtı';
  }

  @override
  String get limitFriendRequests => 'Günlük arkadaşlık isteği hakkın doldu';

  @override
  String limitFriendRequestsBody(int limit) {
    return 'Ücretsiz sürümde günde $limit istek gönderebilirsin. Premium ile sınır yok.';
  }

  @override
  String get limitConversationsDaily => 'Günlük hakkını doldurdun';

  @override
  String limitConversationsDailyBody(int limit) {
    return 'Ücretsiz sürümde günde $limit kişiyle sohbet edebilirsin. Yazıştığın kişilere yazmaya devam edebilirsin.';
  }

  @override
  String get goPremium => 'Premium\'a Geç';

  @override
  String get later => 'Daha sonra';

  @override
  String limitResetsIn(Object duration) {
    return 'Yenilenmesine $duration kaldı';
  }

  @override
  String limitConversationsLeft(int used, int limit) {
    return '$used/$limit kişi';
  }

  @override
  String unlockWithPremium(Object radius) {
    return 'Premium ile $radius yarıçapta aç';
  }

  @override
  String get photoAccessTitle => 'Galeriye erişim gerekiyor';

  @override
  String get photoAccessBody =>
      'Fotoğraflarını buradan seçebilmek için Giftbox\'ın galerine bakabilmesi gerekiyor. Ayarlardan izin verebilirsin.';

  @override
  String get addCaption => 'Bir açıklama ekle...';

  @override
  String get recents => 'Son Kaydedilenler';

  @override
  String get pickerNext => 'İleri';

  @override
  String get dropAction => 'Bırak';

  @override
  String get fullScreen => 'Tam ekran';

  @override
  String get dailyRewards => 'GiftCoin Topla';

  @override
  String get dailyRewardsSubtitle =>
      '7 gün üst üste giriş yap — bir gün kaçırırsan seri başa döner';

  @override
  String dailyRewardsDay(int day) {
    return '$day. Gün';
  }

  @override
  String dailyRewardsClaim(int amount) {
    return '$amount GiftCoin Topla';
  }

  @override
  String get dailyRewardsClaimed => 'Bugünkü ödülünü aldın';

  @override
  String dailyRewardsNext(Object duration) {
    return 'Sonraki ödüle $duration';
  }

  @override
  String dailyRewardsStreak(int day) {
    return '$day/7 gün';
  }

  @override
  String get dailyRewardsPremiumLocked =>
      'Premium\'a geçerek günlük ekstra GiftCoin topla';

  @override
  String dailyRewardsGot(int amount) {
    return '+$amount GiftCoin';
  }

  @override
  String giftCoinBalance(int amount) {
    return '$amount GiftCoin';
  }

  @override
  String get dailyRewardsNextShort => 'Sonraki ödül';

  @override
  String get buyGiftCoins => 'GiftCoin Al';

  @override
  String get buyGiftCoinsSubtitle => 'Bakiyene ekle, istediğin zaman kullan';

  @override
  String get giftCoinProductNote =>
      'Tek seferlik satın alımdır. Yüklenen GiftCoin\'ler hesabında kalır, süresi dolmaz ve otomatik yenilenmez.';

  @override
  String get restorePurchases => 'Satın alımları geri yükle';

  @override
  String get purchasePending => 'Satın alma işlemi hazırlanıyor…';

  @override
  String get purchaseSoon => 'Satın alma yakında açılacak';

  @override
  String get purchaseSoonBody =>
      'GiftCoin paketleri mağaza bağlantısı tamamlandığında alınabilecek.';

  @override
  String get popular => 'POPÜLER';

  @override
  String get cameraUnavailable =>
      'Kameraya ulaşılamıyor. Ayarlardan izin verebilirsin.';

  @override
  String get cameraFlash => 'Flaş';

  @override
  String get cameraFlip => 'Kamerayı çevir';

  @override
  String get genderQuestion => 'Sen kimsin?';

  @override
  String get genderQuestionBody =>
      'GiftBox\'ları haritada ve Keşfet\'te kime göstereceğimizi buna göre belirliyoruz.';

  @override
  String get genderOnce =>
      'Bu seçim bir kez yapılır ve sonradan değiştirilemez.';

  @override
  String get gender => 'Cinsiyet';

  @override
  String get genderFemale => 'Kadın';

  @override
  String get genderMale => 'Erkek';

  @override
  String get genderRequired => 'Devam etmek için bir seçim yap';

  @override
  String get genderAlreadySet => 'Bu hesap için cinsiyet zaten belirlenmiş.';

  @override
  String get filterAll => 'Tümü';

  @override
  String get discoverTitle => 'Keşfet';

  @override
  String get discoverIntroTitle =>
      'Diğer şehirlerdeki GiftBox\'ları açmaya hazır mısın?';

  @override
  String get discoverIntroBody => 'Haritanın ulaşamadığı her yerden, rastgele.';

  @override
  String discoverIntroCost(int amount) {
    return 'Açılan her GiftBox için $amount GiftCoin harcanır ve kaydırmaya başladığın an bakiyenden otomatik olarak düşer.';
  }

  @override
  String get discoverStart => 'Kaydırmaya Başla';

  @override
  String get discoverEmpty => 'Tüm GiftBox\'ları gördün';

  @override
  String get discoverEmptyBody =>
      'Şehrinde ve diğer illerde yeni bir GiftBox bırakıldığı zaman tekrar kaydırmaya başlayabilirsin.';

  @override
  String get discoverInsufficient => 'GiftCoin bakiyen yetmiyor';

  @override
  String discoverInsufficientBody(int amount) {
    return 'Kaydırmaya devam etmek için $amount GiftCoin gerekiyor.';
  }

  @override
  String get discoverSwipeHint => 'Sonraki için yukarı kaydır';

  @override
  String distanceAway(String distance) {
    return '$distance uzakta';
  }

  @override
  String get reportReasonMisleadingGender => 'Yanıltıcı cinsiyet tercihi';

  @override
  String get reportReasonCopyright => 'Telif hakkı ihlali';

  @override
  String get discoverBack => 'Haritaya dön';

  @override
  String get manageSubscription => 'Aboneliğimi Yönet';

  @override
  String get manageSubscriptionTitle => 'Aboneliğin';

  @override
  String get subscriptionPlanWeekly => 'Haftalık Premium';

  @override
  String get subscriptionPlanMonthly => 'Aylık Premium';

  @override
  String get subscriptionPlanYearly => 'Yıllık Premium';

  @override
  String subscriptionRenews(String date) {
    return 'Yenilenme: $date';
  }

  @override
  String subscriptionEnds(String date) {
    return 'Bitiş: $date';
  }

  @override
  String get subscriptionAutoRenewOn => 'Otomatik yenileme açık';

  @override
  String get subscriptionAutoRenewOff => 'Otomatik yenileme kapalı';

  @override
  String get subscriptionSandbox => 'TestFlight (Sandbox) aboneliği';

  @override
  String get subscriptionNone => 'Aktif aboneliğin yok';

  @override
  String get subscriptionNoneBody =>
      'Premium\'a geçtiğinde aboneliğini buradan görebilir ve yönetebilirsin.';

  @override
  String get subscriptionManageInStore => 'App Store\'da Yönet';

  @override
  String get subscriptionManageNote =>
      'İptal, plan değişikliği ve ödeme bilgileri App Store\'da yönetilir. Apple aboneliği bizim değil senin hesabına bağlar; bu yüzden bu düğme seni oraya götürür.';

  @override
  String get purchaseFailed => 'Satın alma tamamlanamadı';

  @override
  String get purchaseFailedBody => 'Ödeme alınmadı. Tekrar deneyebilirsin.';

  @override
  String get purchaseOwnedElsewhere =>
      'Bu abonelik başka bir Giftbox hesabına bağlı.';

  @override
  String get purchaseOwnedElsewhereBody =>
      'Aynı Apple hesabıyla alınan bir abonelik yalnızca tek bir Giftbox hesabında geçerli olur. O hesapla giriş yap ya da başka bir Apple hesabı kullan.';

  @override
  String get restoreDone => 'Satın alımlar geri yüklendi';

  @override
  String get restoreNothing => 'Geri yüklenecek satın alım bulunamadı';

  @override
  String coinsCredited(int amount) {
    return '$amount GiftCoin yüklendi';
  }

  @override
  String get premiumCurrentPlan => 'MEVCUT PLAN';

  @override
  String get premiumSwitchPlan => 'Plana Geç';

  @override
  String get premiumYourPlan => 'Mevcut Planın';

  @override
  String get myPlan => 'Planım';

  @override
  String get planFree => 'Free';

  @override
  String get planPremium => 'Premium';

  @override
  String get termsOfUse => 'Kullanım Koşulları';

  @override
  String get privacyPolicy => 'Gizlilik Politikası';

  @override
  String get about => 'Hakkında';

  @override
  String get support => 'Destek';

  @override
  String get supportBody => 'Yardım, SSS ve iletişim';

  @override
  String get phoneNumberOptional => 'Telefon numarası (isteğe bağlı)';

  @override
  String get deleteGiftboxTitle => 'Bu GiftBox silinsin mi?';

  @override
  String get deleteGiftboxBody =>
      'Haritadan ve profilinden kalıcı olarak kalkar. Bu işlem geri alınamaz.';

  @override
  String get giftboxDeleted => 'GiftBox silindi';

  @override
  String get birthDate => 'Doğum tarihi';

  @override
  String get birthDateHint => 'GG.AA.YYYY';

  @override
  String get birthDatePick => 'Takvimden seç';

  @override
  String get birthDateInvalid => 'Geçerli bir tarih gir';

  @override
  String get birthDateTooYoung => 'GiftBox 18 yaş ve üzeri içindir';

  @override
  String get birthDateLocked =>
      'Doğum tarihi bir kez girilir ve sonradan değiştirilemez';

  @override
  String get kvkkConsent =>
      'Kişisel Verilerin Korunması Kanunu Aydınlatma Metni\'ni okudum ve kabul ediyorum.';

  @override
  String get kvkkNotice => 'Aydınlatma Metni';

  @override
  String get kvkkRequired =>
      'Devam etmek için aydınlatma metnini kabul etmelisin';

  @override
  String watchAdEarn(int amount) {
    return 'Reklam izle · $amount GiftCoin kazan';
  }

  @override
  String watchAdCountdown(String time) {
    return 'İzleme hakkının yenilenmesine $time kaldı';
  }

  @override
  String get watchAdUnavailable =>
      'Şu anda gösterilecek reklam yok, birazdan tekrar dene';

  @override
  String get watchAdIncomplete => 'Reklam tamamlanmadı, hakkın düşmedi';

  @override
  String get watchAdLimit => 'Bugünlük izleme hakkın doldu';

  @override
  String streakDay(int day) {
    return '$day. gün';
  }

  @override
  String get watchAdPending => 'Ödülün birazdan hesabına geçecek';

  @override
  String get linkProfileMissing => 'Hesap bulunamadı';

  @override
  String get linkProfileMissingBody =>
      'Bu kod artık bir hesaba açılmıyor. Kod değişmiş ya da hesap kapanmış olabilir.';

  @override
  String get referralTitle => 'Arkadaşını Getir';

  @override
  String referralHeadline(int amount) {
    return '$amount GiftCoin\'e kadar kazan!';
  }

  @override
  String get referralHow => 'nasıl kazanırım?';

  @override
  String referralUsed(int count) {
    return '$count kişi katıldı';
  }

  @override
  String referralRemaining(int count) {
    return '$count hakkın kaldı';
  }

  @override
  String get referralShare => 'Kodu Paylaş';

  @override
  String get referralCopied => 'Kod kopyalandı';

  @override
  String referralShareText(int amount, String code, String link) {
    return 'GiftBox\'a gel! Kayıt olurken referans kodumu gir, ikimiz de kazanalım — sana $amount GiftCoin. Kod: $code $link';
  }

  @override
  String get referralStepShare => 'Kodunu arkadaşınla paylaş.';

  @override
  String referralStepEnter(int amount) {
    return 'Arkadaşın kayıt olurken kodu girsin — ona hemen $amount GiftCoin.';
  }

  @override
  String referralStepEarn(int amount, int max) {
    return 'Her katılan için sana $amount GiftCoin, en fazla $max kişiye kadar.';
  }

  @override
  String get referralLegalJoin => 've';

  @override
  String get referralLegalTail => 'kampanya için de geçerlidir.';

  @override
  String get referralField => 'Referans Kodu';

  @override
  String get referralFieldHint => 'İsteğe bağlı';

  @override
  String referralFieldBody(int invitee, int referrer) {
    return 'Bir arkadaşının kodu varsa buraya yaz: sana $invitee, ona $referrer GiftCoin.';
  }

  @override
  String get referralInvalid => 'Bu kod bir hesaba ait değil';

  @override
  String get referralExhausted => 'Bu kodun hakkı dolmuş';

  @override
  String get notifReferral => 'senin kodunla üye oldu';

  @override
  String get referralSettingsBody =>
      'Kodunu paylaş, ikiniz de GiftCoin kazanın';

  @override
  String get notifPromptTitle => 'GiftBox\'lardan Geri Kalma';

  @override
  String get notifPromptBody =>
      'Yakınına bırakılan kutulardan, mesajlardan ve kazandığın ödüllerden haberdar olmak için bildirimlere izin ver.';

  @override
  String get notifPromptAllow => 'İzin Ver';

  @override
  String get promptDismiss => 'Yoksay';

  @override
  String get referralPromptTitle => 'GiftCoin Kazanma Şansı';

  @override
  String referralPromptBody(int count) {
    return 'Hâlâ $count arkadaşını davet ederek GiftCoin kazanabilirsin.';
  }

  @override
  String get referralPromptInvite => 'Davet Et';
}
