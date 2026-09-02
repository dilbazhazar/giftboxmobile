// Türkçe — uygulamanın ana dili.
//
// Hukuki bölümler {h, ps} çiftleri olarak duruyor ve sayfalar bunları olduğu
// gibi çizer: metnin kendisi tek doğru kaynak, başlık listesi ayrı bir yerde
// tekrarlanmıyor. Buradaki her cümle uygulamanın gerçekten yaptığı şeyleri
// anlatır — toplamadığımız veriyi sayan bir politika, topladığımızı saklayan
// kadar yanlıştır.

export const tr = {
  code: 'tr',
  name: 'Türkçe',

  meta: {
    title: 'GiftBox — Drop Your Photos',
    description:
      'Şehrine fotoğraf bırak, başka şehirlerden GiftBox aç. Konum tabanlı sosyal keşif uygulaması.',
  },

  nav: {
    features: 'Özellikler',
    how: 'Nasıl Çalışır',
    privacy: 'Gizlilik',
    terms: 'Kullanım Koşulları',
    kvkk: 'KVKK',
    support: 'Destek',
  },

  hero: {
    badge: 'Konum tabanlı sosyal keşif',
    title: 'Şehrine bir hediye bırak',
    sub: 'Fotoğraflarını bulunduğun noktaya GiftBox olarak bırak. Yakınından geçenler açsın; sen de başka şehirlerin kutularını keşfet.',
    soon: 'Çok yakında',
    appStore: "App Store'dan İndir",
    playStore: "Google Play'den İndir",
  },

  features: {
    title: 'Neler var?',
    items: [
      {
        icon: 'map',
        title: 'Haritaya bırak',
        body: 'Fotoğrafını bulunduğun noktaya bırak. GiftBox 24 saat yaşar ve yalnızca yakınına gelenler açabilir.',
      },
      {
        icon: 'discover',
        title: 'Uzakları keşfet',
        body: "Keşfet'te haritanın ulaşamadığı şehirlerden rastgele GiftBox'lar aç — her açılış birkaç GiftCoin.",
      },
      {
        icon: 'chat',
        title: 'Tanış ve mesajlaş',
        body: 'Kutusunu açtığın kişiye arkadaşlık isteği gönder, kabul edilirse mesajlaş.',
      },
      {
        icon: 'coin',
        title: 'Her gün GiftCoin',
        body: '7 günlük seriyle her gün GiftCoin topla. Seriyi bozarsan baştan başlarsın — 7. gün en büyüğü öder.',
      },
      {
        icon: 'premium',
        title: 'Premium',
        body: '30 km açma yarıçapı, günlük ödüllerin iki katı, profil rozetin ve profilime kim baktı.',
      },
      {
        icon: 'shield',
        title: 'Kontrol sende',
        body: 'Her içerik bildirilebilir, her kullanıcı engellenebilir. Hesabını dilediğin an uygulamadan silersin.',
      },
    ],
  },

  how: {
    title: 'Nasıl çalışır?',
    steps: [
      {
        title: 'Çek ve bırak',
        body: 'Fotoğrafını çek ya da galerinden seç, bulunduğun noktaya bırak.',
      },
      {
        title: 'Biri bulur',
        body: 'Yakınından geçen biri kutunu haritada görür ve açar.',
      },
      {
        title: 'Bağlantı kur',
        body: 'Beğendiysen arkadaşlık isteği gönder, tanış, mesajlaş.',
      },
    ],
  },

  footer: {
    tagline: 'Drop your photos.',
    legal: 'Yasal',
    contact: 'İletişim',
    rights: 'Tüm hakları saklıdır.',
  },

  legal: {
    updated: 'Son güncelleme',
    tocTitle: 'Bu sayfada',
  },

  notFound: {
    title: 'Sayfa bulunamadı',
    body: 'Aradığın sayfa taşınmış ya da hiç var olmamış olabilir.',
    home: 'Ana sayfaya dön',
  },

  support: {
    title: 'Destek',
    intro:
      'Bir sorun mu var, bir sorun mu bildirmek istiyorsun, hesabınla ilgili yardım mı lazım? Doğru adres burası.',
    contactTitle: 'Bize yaz',
    contactBody:
      'Her konuda ilk adres: aşağıdaki e-posta. Genellikle 48 saat içinde dönüş yaparız.',
    faqTitle: 'Sık sorulanlar',
    faq: [
      {
        q: 'Hesabımı nasıl silerim?',
        a: 'Uygulama içinden: Ayarlar → Hesap → Hesabı Sil. Silme işlemi hesabını, içeriklerini ve oturumlarını kalıcı olarak kaldırır. Uygulamaya erişemiyorsan destek adresine hesabının e-postasıyla yazman yeterli.',
      },
      {
        q: 'Aboneliğimi nasıl iptal ederim?',
        a: "Abonelikler Apple hesabına bağlıdır ve App Store üzerinden yönetilir: iPhone'da Ayarlar → Apple Kimliği → Abonelikler. Uygulamadaki Aboneliğimi Yönet sayfası seni doğrudan oraya götürür. Dönem sonuna kadar erişimin sürer.",
      },
      {
        q: 'Satın aldığım GiftCoin görünmüyor.',
        a: 'Önce uygulamayı kapatıp aç. Gelmediyse GiftCoin ekranındaki "Satın alımları geri yükle" düğmesini kullan. Yine olmadıysa bize satın alma tarihinle birlikte yaz — Apple işlem kaydından buluruz.',
      },
      {
        q: 'Bir içeriği ya da kullanıcıyı nasıl bildiririm?',
        a: 'Her GiftBox, gönderi, mesaj ve profilde bildir düğmesi vardır. Bildirimler ekibimizce incelenir; eşik aşıldığında içerik otomatik kaldırılır.',
      },
      {
        q: 'Cinsiyet seçimimi yanlış yaptım.',
        a: 'Cinsiyet seçimi hesap başına bir kez yapılır ve uygulamadan değiştirilemez. Yanlışlıkla hatalı seçtiysen destek adresine yaz; doğrulama sonrası düzeltiriz.',
      },
    ],
    copyrightTitle: 'Telif hakkı bildirimi',
    copyrightBody:
      'GiftBox’ta size ait bir eserin izinsiz paylaşıldığını düşünüyorsanız — uygulama kullanıcısı olmanız gerekmez — aşağıdaki adrese şunları içeren bir bildirim gönderin: (1) eserin tanımı ve size ait olduğuna dair beyan, (2) ihlal eden içeriğin uygulama içindeki konumu ya da ekran görüntüsü, (3) iletişim bilgileriniz, (4) bildirimin doğruluğuna dair iyi niyet beyanı. İncelemeyi tamamlayınca sonucu size bildiririz; haklı bildirimlerde içerik kaldırılır ve tekrarlayan ihlalcilerin hesapları kapatılır.',
  },

  invite: {
    title: 'Seni GiftBox\'a çağırıyorlar',
    body: 'Bu kod bir kişinin profiline açılır. Uygulama telefonunda varsa doğrudan orada açılır; yoksa önce indirmen gerekir.',
    codeLabel: 'Arkadaş kodu',
    open: 'Uygulamada Aç',
    getIt: 'Uygulama yüklü değilse:',
    notInstalled: 'Bir şey olmadıysa uygulama yüklü değil demektir:',
  },

  kvkk: {
    title: 'KVKK Aydınlatma Metni',
    intro:
      '6698 sayılı Kişisel Verilerin Korunması Kanunu\'nun 10. maddesi uyarınca, GiftBox uygulamasını kullanırken kişisel verilerinizin nasıl işlendiğini bu metinle bildiririz. Bu metin sizi bilgilendirir; hizmeti kullanmak için kabul ettiğiniz sözleşme ayrıca Kullanım Koşulları\'dır.',
    sections: [
      {
        h: '1. Veri sorumlusunun kimliği',
        ps: [
          'Veri sorumlusu {company} ({location}) olup GiftBox mobil uygulamasını işletmektedir. Bu metinde geçen tüm başvurular için: {legalEmail}',
        ],
      },
      {
        h: '2. İşlenen kişisel veriler',
        ps: [
          'Kimlik verisi — görünen adınız, kullanıcı adınız, doğum tarihiniz ve cinsiyet seçiminiz.',
          'İletişim verisi — e-posta adresiniz ve, vermeyi seçerseniz, telefon numaranız. Telefon numarası zorunlu değildir.',
          'Konum verisi — uygulama açıkken cihazınızın konumu; bir GiftBox bıraktığınızda bırakıldığı koordinatlar ve şehir adı.',
          'Görsel veri — paylaştığınız fotoğraflar ve profil fotoğrafınız.',
          'İşlem güvenliği verisi — IP adresi, cihaz dili, anlık bildirim jetonu ve oturum kayıtları.',
          'Müşteri işlem verisi — uygulama içi satın alma kayıtları, GiftCoin bakiye hareketleri ve açtığınız GiftBox bilgileri.',
        ],
      },
      {
        h: '3. İşleme amaçları',
        ps: [
          'Hizmetin sunulması ve sözleşmenin ifası: haritada yakındaki GiftBox\'ları göstermek, Keşfet\'te uzak şehirlerin kutularını sunmak, mesajları iletmek ve bakiyenizi tutmak.',
          'Yaş sınırının uygulanması: uygulama 18 yaş ve üzeri içindir ve doğum tarihi yalnızca bu sınırı denetlemek için alınır.',
          'Güvenlik ve moderasyon: bildirilen içerikleri incelemek, kural ihlallerinde hesabı kısıtlamak ve kötüye kullanımı önlemek.',
          'Hukuki yükümlülüklerin yerine getirilmesi ve talep hâlinde yetkili makamlara bilgi verilmesi.',
        ],
      },
      {
        h: '4. Hukuki sebepler',
        ps: [
          'Sözleşmenin kurulması ve ifası — KVKK m.5/2-c. Hesabınızın çalışması için gereken verilerin tamamı bu sebebe dayanır.',
          'Hukuki yükümlülük — KVKK m.5/2-ç. Mali mevzuatın gerektirdiği satın alma kayıtları ve yasal saklama süreleri.',
          'Meşru menfaat — KVKK m.5/2-f. Güvenlik, moderasyon ve kötüye kullanımın önlenmesi.',
          'Açık rıza — KVKK m.5/1. Yalnızca zorunlu olmayan işlemler için alınır; kişiselleştirilmiş reklam gösterimi uygulama içinde ayrıca sorulur ve dilediğiniz an geri alınabilir.',
        ],
      },
      {
        h: '5. Verilerin aktarıldığı taraflar',
        ps: [
          'Barındırma sağlayıcımız, Cloudflare (trafik ve görsel dağıtımı), Google Firebase (yalnızca anlık bildirim), Apple (uygulama içi satın alma) ve rıza vermeniz hâlinde reklam gösterimi için Google AdMob.',
          'Bu aktarımlar hizmetin sunulabilmesi için zorunludur ve KVKK m.8 ile m.9 çerçevesinde yapılır. Bunların dışında hiçbir üçüncü tarafla veri paylaşılmaz; verileriniz satılmaz.',
        ],
      },
      {
        h: '6. Toplama yöntemi',
        ps: [
          'Veriler, uygulamayı kullandığınız sırada elektronik ortamda, doğrudan sizden ve cihazınızdan otomatik ve kısmen otomatik yollarla toplanır.',
        ],
      },
      {
        h: '7. Saklama süresi',
        ps: [
          'Kişisel verileriniz hesabınız açık kaldığı sürece saklanır. Hesabınızı sildiğinizde profiliniz, içerikleriniz ve oturumlarınız kalıcı olarak kaldırılır; kimlik ve iletişim verileriniz anonim hâle getirilir.',
          'Sunucu erişim kayıtları en fazla 90 gün, satın alma kayıtları mali mevzuatın öngördüğü süre boyunca tutulur.',
        ],
      },
      {
        h: '8. KVKK m.11 kapsamındaki haklarınız',
        ps: [
          'Kişisel verilerinizin işlenip işlenmediğini öğrenme; işlenmişse buna ilişkin bilgi talep etme; işlenme amacını ve amacına uygun kullanılıp kullanılmadığını öğrenme; yurt içinde veya yurt dışında aktarıldığı üçüncü kişileri bilme; eksik veya yanlış işlenmişse düzeltilmesini isteme; silinmesini veya yok edilmesini isteme; bu işlemlerin aktarıldığı üçüncü kişilere bildirilmesini isteme; münhasıran otomatik sistemlerle analiz edilmesi suretiyle aleyhinize bir sonuç çıkmasına itiraz etme; kanuna aykırı işleme sebebiyle zarara uğramanız hâlinde zararın giderilmesini talep etme haklarına sahipsiniz.',
          'Başvurularınızı {legalEmail} adresine iletebilirsiniz. Talebiniz en geç 30 gün içinde sonuçlandırılır. Sonuçtan memnun kalmazsanız Kişisel Verileri Koruma Kurulu\'na şikâyette bulunabilirsiniz.',
        ],
      },
      {
        h: '9. Değişiklikler',
        ps: [
          'Bu metinde yapılacak önemli değişiklikler yürürlüğe girmeden önce uygulama içinden veya bu sayfadan duyurulur. Sayfanın üstündeki tarih son değişikliğin tarihidir.',
        ],
      },
    ],
  },

  privacy: {
    title: 'Gizlilik Politikası',
    intro:
      'Bu politika, GiftBox uygulamasını kullandığınızda hangi verilerin toplandığını, neden toplandığını ve üzerlerindeki haklarınızı açıklar. Kısa özet: uygulamanın çalışması için gerekeni toplarız, reklam için veri satmayız ve hesabınızı sildiğinizde verileriniz de silinir.',
    sections: [
      {
        h: '1. Veri sorumlusu',
        ps: [
          'GiftBox, {company} ({location}) tarafından işletilir. 6698 sayılı Kişisel Verilerin Korunması Kanunu (KVKK) ve uygulanabildiği ölçüde Avrupa Birliği Genel Veri Koruma Tüzüğü (GDPR) kapsamında veri sorumlusu {company}’dır.',
          'Gizlilikle ilgili her soru için: {legalEmail}',
        ],
      },
      {
        h: '2. Topladığımız veriler',
        ps: [
          'Hesap bilgileri — Google ya da Apple ile giriş yaptığınızda sağlayıcıdan aldığımız ad ve e-posta adresi; kayıt sırasında belirlediğiniz kullanıcı adı ve cinsiyet seçimi (bir kez sorulur, sonradan değiştirilemez); isterseniz — zorunlu değildir — bir telefon numarası; seçerseniz profil fotoğrafı ve kısa tanıtım yazısı.',
          'İçerik — bıraktığınız GiftBox’lardaki ve gönderilerinizdeki fotoğraflar ile açıklamalar, gönderdiğiniz mesajlar ve mesaj ekleri.',
          'Konum — uygulama açıkken cihazınızın hassas konumu. Bir GiftBox bıraktığınızda bırakıldığı koordinatlar ve cihazınızın çözümlediği şehir adı kutuyla birlikte saklanır. Konumunuz arka planda takip edilmez; uygulama kapalıyken konum toplanmaz.',
          'Kullanım verileri — hangi GiftBox’ları açtığınız, profilinize kimin baktığı (Premium özelliği için), günlük ödül serisi ve GiftCoin bakiye hareketleriniz.',
          'Satın alma verileri — Apple üzerinden yaptığınız satın almaların Apple imzalı işlem kayıtları (ürün, tarih, işlem numarası). Kart bilgileriniz hiçbir zaman bize ulaşmaz; ödemeyi tamamen Apple işler.',
          'Teknik veriler — anlık bildirim jetonu, cihaz dili, ve sunucu günlüklerinde IP adresi.',
        ],
      },
      {
        h: '3. Verileri ne için kullanırız',
        ps: [
          'Hizmeti sunmak: haritada yakındaki GiftBox’ları göstermek, Keşfet’te uzak şehirlerin kutularını listelemek, mesajları iletmek, bakiyenizi tutmak. Hukuki dayanak: sözleşmenin ifası (KVKK m.5/2-c, GDPR m.6/1-b).',
          'Güvenlik ve moderasyon: bildirilen içerikleri incelemek, kural ihlallerinde hesap kısıtlamak, kötüye kullanımı önlemek. Hukuki dayanak: meşru menfaat (KVKK m.5/2-f, GDPR m.6/1-f).',
          'Bildirimler: mesaj ve arkadaşlık isteği gibi olayları anlık bildirimle iletmek. Bildirimleri cihaz ayarlarından dilediğiniz an kapatabilirsiniz.',
          'Verilerinizi reklam amacıyla satmayız, kiralamaz veya paylaşmayız. Uygulamada şu anda üçüncü taraf reklam yoktur; ileride eklenecek olursa bu politika güncellenir ve değişiklik yürürlüğe girmeden duyurulur.',
        ],
      },
      {
        h: '4. Verileri kimlerle paylaşırız',
        ps: [
          'Barındırma: sunucularımızın işletildiği veri merkezi sağlayıcısı. Fotoğraflar ve veriler kendi sunucularımızda saklanır.',
          'Cloudflare: web trafiğinin ve görsel dağıtımının hızlandırılması ve korunması için.',
          'Google Firebase: yalnızca anlık bildirimlerin iletilmesi için (bildirim jetonu).',
          'Apple: uygulama içi satın almaların işlenmesi için.',
          'Google AdMob: yalnızca sizin başlattığınız ödüllü reklamların gösterilmesi için. Uygulamada başka hiçbir yerde reklam yoktur; bir reklam ancak siz "Reklam İzle" düğmesine bastığınızda yüklenir. AdMob, reklamı seçebilmek için cihazınızın reklam tanımlayıcısını ve yaklaşık konumunuzu (ülke/şehir düzeyinde) işleyebilir.',
          'Kişiselleştirilmiş reklam için rızanız ayrıca sorulur: Avrupa Birliği ve Birleşik Krallık\'ta Google\'ın onay ekranı, iOS\'ta ayrıca Apple\'ın izleme izni penceresi gösterilir. Reddederseniz reklamlar çalışmaya devam eder, yalnızca kişiselleştirilmez ve ödülünüz değişmez. Bu tercihi cihazınızın ayarlarından dilediğiniz an değiştirebilirsiniz.',
          'Bunların dışında verileriniz hiçbir üçüncü tarafla paylaşılmaz; yalnızca yürürlükteki mevzuatın zorunlu kıldığı hâllerde yetkili makamlarla paylaşım yapılabilir.',
        ],
      },
      {
        h: '5. Görünürlük — kim neyi görür',
        ps: [
          'GiftBox’lar herkese açıktır: bırakıldığı noktanın yakınındaki kullanıcılar haritada görür ve açabilir; Keşfet’teki kullanıcılara ise koordinat değil yalnızca şehir adı ve 10 kilometreye yuvarlanmış mesafe gösterilir. Tam konumunuz Keşfet’te hiçbir zaman paylaşılmaz.',
          'Profiliniz (kullanıcı adı, fotoğraf, tanıtım) diğer kullanıcılara açıktır. E-posta adresiniz ve telefon numaranız hiçbir kullanıcıya gösterilmez.',
          'Cinsiyet seçiminiz profilinizde görüntülenmez; yalnızca harita ve Keşfet filtrelerinin çalışması için kullanılır.',
        ],
      },
      {
        h: '6. Saklama süreleri',
        ps: [
          'Hesap verileriniz, hesabınız açık kaldığı sürece saklanır. Bir GiftBox bırakıldıktan 24 saat sonra haritadan kalkar; içeriği, siz silene ya da hesabınız silinene kadar size bağlı olarak saklanır.',
          'Sunucu erişim günlükleri (IP dahil) en fazla 90 gün tutulur. Satın alma kayıtları, mali mevzuatın gerektirdiği süre boyunca saklanır.',
        ],
      },
      {
        h: '7. Hesap silme',
        ps: [
          'Hesabınızı uygulama içinden Ayarlar → Hesap → Hesabı Sil adımıyla dilediğiniz an silebilirsiniz. Silme; profilinizi, GiftBox’larınızı, gönderilerinizi ve oturumlarınızı kalıcı olarak kaldırır.',
          'Uygulamaya erişemiyorsanız, hesabınıza kayıtlı e-posta adresinden {supportEmail} adresine yazarak silme talep edebilirsiniz.',
        ],
      },
      {
        h: '8. Haklarınız',
        ps: [
          'KVKK m.11 ve GDPR kapsamında; verilerinize erişme, düzeltilmesini veya silinmesini isteme, işlemeye itiraz etme, verilerin aktarıldığı üçüncü kişileri öğrenme ve zarara uğramanız hâlinde giderim talep etme haklarına sahipsiniz.',
          'Bu hakları kullanmak için {legalEmail} adresine yazın. Başvurunuz en geç 30 gün içinde yanıtlanır. Türkiye’de Kişisel Verileri Koruma Kurulu’na, AB’de yerel denetim makamınıza şikâyet hakkınız saklıdır.',
        ],
      },
      {
        h: '9. Yaş sınırı',
        ps: [
          'GiftBox 17 yaş ve üzeri içindir. 17 yaşından küçüklerin verilerini bilerek toplamayız; böyle bir hesap tespit edilirse silinir.',
        ],
      },
      {
        h: '10. Güvenlik',
        ps: [
          'Tüm trafik TLS ile şifrelenir. Sunuculara erişim anahtar tabanlıdır ve kayıt altındadır. Ödeme doğrulaması Apple’ın kriptografik imzasıyla yapılır; sunucularımızda hiçbir ödeme aracı bilgisi bulunmaz.',
        ],
      },
      {
        h: '11. Uluslararası aktarım',
        ps: [
          'Verileriniz, hizmetin sunulabilmesi için Türkiye dışında yerleşik sunucularda barındırılabilir ve yukarıda sayılan hizmet sağlayıcılar aracılığıyla yurt dışına aktarılabilir. Aktarımlar, KVKK ve GDPR’ın öngördüğü güvencelere tabidir.',
        ],
      },
      {
        h: '12. Değişiklikler',
        ps: [
          'Bu politikadaki önemli değişiklikler, yürürlüğe girmeden önce uygulama içinden veya bu sayfadan duyurulur. Sayfanın üst kısmındaki tarih, son değişikliğin tarihidir.',
        ],
      },
    ],
  },

  terms: {
    title: 'Kullanım Koşulları',
    intro:
      'Bu koşullar, GiftBox uygulamasını kullanımınızı düzenleyen sözleşmedir (EULA). Uygulamayı kullanarak bu koşulları kabul etmiş olursunuz. Kısa özet: paylaştığın içerik senindir ama kurallara uyar, abonelikler Apple üzerinden yürür, GiftCoin gerçek para değildir.',
    sections: [
      {
        h: '1. Taraflar ve kabul',
        ps: [
          'Bu sözleşme, {company} ({location}) ile sizin aranızdadır. GiftBox’ı indirerek veya kullanarak bu koşulları ve Gizlilik Politikası’nı kabul edersiniz.',
          'GiftBox’ı kullanabilmek için en az 17 yaşında olmanız gerekir.',
        ],
      },
      {
        h: '2. Hesabınız',
        ps: [
          'Hesap, Google veya Apple kimliğinizle açılır. Bir telefon numarası yalnızca bir hesaba bağlanabilir. Hesabınızın güvenliğinden ve hesabınız üzerinden yapılan işlemlerden siz sorumlusunuz.',
          'Kayıt sırasında yapılan cinsiyet seçimi, harita ve Keşfet filtrelerinin temelidir; hesap başına bir kez yapılır ve uygulamadan değiştirilemez. Kasıtlı olarak yanıltıcı seçim yapmak kural ihlalidir.',
        ],
      },
      {
        h: '3. İçeriğiniz ve lisansınız',
        ps: [
          'Paylaştığınız fotoğraflar ve metinler size aittir. Bize, yalnızca hizmeti sunmak amacıyla — içeriğinizi barındırmak, diğer kullanıcılara göstermek ve dağıtmak için — dünya çapında, münhasır olmayan, telifsiz bir lisans verirsiniz. Bu lisans, içeriği veya hesabınızı sildiğinizde sona erer.',
          'Paylaştığınız her içeriğin haklarına sahip olduğunuzu veya paylaşım için gerekli izinleri aldığınızı beyan edersiniz.',
          'Bir GiftBox, bırakıldıktan 24 saat sonra haritadan kalkar.',
        ],
      },
      {
        h: '4. Kabul edilebilir kullanım',
        ps: [
          'Şunları paylaşamaz ve yapamazsınız: spam veya yanıltıcı içerik; müstehcen içerik veya çıplaklık; taciz, zorbalık veya tehdit; nefret söylemi; şiddet veya şiddete övgü; kendine zarar vermeyi özendirme; hukuka aykırı her türlü içerik veya faaliyet; kasıtlı olarak yanıltıcı cinsiyet beyanı; başkasına ait eserleri izinsiz paylaşmak.',
          'Bu liste, uygulama içindeki bildirim sebepleriyle birebir aynıdır: kullanıcıların bildirebildiği her şey, burada da yasaktır.',
          'Ayrıca hizmeti tersine mühendislikle çözmeye, otomatik araçlarla taramaya, başka kullanıcıların verilerini toplamaya veya güvenlik önlemlerini aşmaya çalışamazsınız.',
        ],
      },
      {
        h: '5. Moderasyon ve yaptırım',
        ps: [
          'Her içerik ve kullanıcı, uygulama içinden bildirilebilir. Bildirilen içerikleri 24 saat içinde inceler ve gereğini yaparız; üç bağımsız bildirim alan içerik, inceleme beklenmeden otomatik olarak yayından kaldırılır.',
          'Kurallarımızı ihlal eden kullanıcıların hesapları kapatılır. Ayrıca her kullanıcı, dilediği kişiyi uygulama içinden engelleyerek onun içeriklerini ve mesajlarını tamamen görünmez kılabilir.',
          'Kural ihlallerinde içeriği kaldırma, hesabı kısıtlama, askıya alma veya kalıcı olarak kapatma hakkımız saklıdır. Ağır ihlallerde önceden uyarı yapılmayabilir.',
        ],
      },
      {
        h: '6. Konum özellikleri',
        ps: [
          'GiftBox konum tabanlı bir uygulamadır: bıraktığınız kutu, bırakıldığı noktayla ilişkilendirilir ve yakındaki kullanıcılara gösterilir. Keşfet’te uzak kullanıcılara tam konum değil, yalnızca şehir ve yuvarlanmış mesafe gösterilir.',
          'Fiziksel buluşmalarda kendi güvenliğinizden siz sorumlusunuz. Tanımadığınız kişilerle buluşurken temkinli olun.',
        ],
      },
      {
        h: '7. Premium abonelik',
        ps: [
          'GiftBox Premium; haftalık, aylık veya yıllık otomatik yenilenen abonelik olarak sunulur. Ödeme, satın alma onayıyla Apple hesabınızdan tahsil edilir.',
          'Abonelik, mevcut dönemin bitiminden en az 24 saat önce iptal edilmediği sürece otomatik yenilenir ve yenileme ücreti dönem bitiminden önceki 24 saat içinde tahsil edilir. İptal, App Store hesap ayarlarından yapılır; uygulamadaki Aboneliğimi Yönet sayfası sizi doğrudan oraya yönlendirir.',
          'Plan değişikliklerinde (yükseltme/düşürme) geçiş, Apple’ın kurallarına göre uygulanır. İadeler Apple tarafından, Apple’ın iade politikasına göre değerlendirilir.',
          'Fiyatlar değişebilir; değişiklik mevcut dönem içinde geçerli olmaz ve yürürlüğe girmeden önce bildirilir.',
        ],
      },
      {
        h: '8. GiftCoin',
        ps: [
          'GiftCoin, uygulama içinde belirli özelliklerin (ör. Keşfet’te uzak GiftBox açmak) kullanılmasını sağlayan sanal bir birimdir. Gerçek para değildir; parasal değeri yoktur, devredilemez, başka kullanıcıya gönderilemez ve gerçek paraya çevrilemez.',
          'Satın alınan GiftCoin’ler tek seferliktir, süresi dolmaz ve hesabınızda kalır. Harcanan GiftCoin iade edilmez. Kullanılmamış bakiyeler, yürürlükteki mevzuatın zorunlu kıldığı hâller dışında iade edilmez ve hesap kapatıldığında geçerliliğini yitirir.',
          'GiftCoin fiyatları ve kazanım oranları (günlük ödüller dahil) önceden bildirilerek değiştirilebilir.',
        ],
      },
      {
        h: '9. Fikri mülkiyet ve telif bildirimleri',
        ps: [
          'Uygulama, tasarımı, markası ve yazılımı {company}’a aittir; size yalnızca kişisel, devredilemez ve münhasır olmayan bir kullanım lisansı verilir.',
          'Size ait bir eserin GiftBox’ta izinsiz kullanıldığını düşünüyorsanız — kullanıcı olmanız gerekmez — {legalEmail} adresine bildirin. Bildirimin içermesi gerekenler Destek sayfasında açıklanmıştır. Haklı bildirimlerde içerik kaldırılır; tekrarlayan ihlalcilerin hesapları kapatılır.',
        ],
      },
      {
        h: '10. Fesih',
        ps: [
          'Hesabınızı dilediğiniz an uygulama içinden silebilirsiniz. Bu koşulların ihlali hâlinde hesabınızı askıya alabilir veya kapatabiliriz.',
          'Hesabın kapanması hâlinde bu sözleşme sona erer; niteliği gereği devam etmesi gereken hükümler (fikri mülkiyet, sorumluluk sınırı, uyuşmazlık çözümü) yürürlükte kalır.',
        ],
      },
      {
        h: '11. Sorumluluk sınırı',
        ps: [
          'GiftBox "olduğu gibi" sunulur. Kesintisiz veya hatasız çalışacağını taahhüt etmeyiz. Kullanıcıların paylaştığı içeriklerden, içerik sahipleri sorumludur.',
          'Yürürlükteki mevzuatın izin verdiği azami ölçüde; dolaylı, arızi veya netice kabilinden doğan zararlardan sorumlu değiliz. Zorunlu tüketici haklarınız saklıdır.',
        ],
      },
      {
        h: '12. Değişiklikler',
        ps: [
          'Bu koşullardaki önemli değişiklikler, yürürlüğe girmeden önce uygulama içinden veya bu sayfadan duyurulur. Değişiklik sonrası kullanmaya devam etmeniz, güncel koşulları kabul ettiğiniz anlamına gelir.',
        ],
      },
      {
        h: '13. Uygulanacak hukuk',
        ps: [
          'Bu sözleşme Türkiye Cumhuriyeti hukukuna tabidir. Uyuşmazlıklarda Konya mahkemeleri ve icra daireleri yetkilidir. Zorunlu tüketici mevzuatından doğan haklarınız saklıdır.',
        ],
      },
      {
        h: '14. İletişim',
        ps: [
          'Bu koşullarla ilgili sorular için: {legalEmail} — genel destek için: {supportEmail}',
        ],
      },
    ],
  },
};
