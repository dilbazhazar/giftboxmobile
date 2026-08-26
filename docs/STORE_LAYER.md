# Mağaza katmanı

Uygulamanın kendisi değil, mağazaya çıkmak için etrafında olması gereken şeyler:
hukuki metinler, beyanlar, destek yüzeyi.

Şu an **test aşamasındayız** — TestFlight iç testi bunların hiçbirini
gerektirmiyor. Ama gönderim günü hepsi hazır olmalı ve bunlar bir günde
yazılacak şeyler değil, o yüzden burada duruyor.

**Durum:** ⬜ yapılacak · 🟡 kısmen var · ✅ tamam

---

## 1. Hukuki metinler

### ✅ Kullanım Koşulları (EULA / Terms of Service)

**Yayında (2026-08-27):** https://dropgiftbox.com/tr/terms — TR + EN.
Kabul edilebilir kullanım listesi uygulamadaki bildirim sebepleriyle birebir
aynı ve `website_test.dart` bunu kilitliyor.

**Neden zorunlu:** App Store'da Content Rights sorusuna "Evet, üçüncü taraf
içerik var ve gerekli haklara sahibim" cevabını verdik. Gösterilen fotoğrafların
tamamı kullanıcılara ait — o hakkı kullanıcıdan alan belge budur. Guideline 1.2
kullanıcı içeriği barındıran her uygulamada bir EULA istiyor.

**İçermesi gerekenler:**

- **İçerik lisansı.** Kullanıcı, paylaştığı fotoğrafı barındırmamıza,
  göstermemize ve dağıtmamıza izin verir. Mülkiyet kullanıcıda kalır.
- **Kabul edilebilir kullanım.** Çıplaklık, taciz, şiddet, nefret, yasa dışı
  içerik yasak. Uygulamadaki bildirme sebepleriyle **birebir aynı liste**
  olmalı — kullanıcıya sunduğun sebeplerle kurallarının uyuşmaması, ilk
  şikâyette açık verir.
- **Sıfır tolerans maddesi.** Apple 1.2 bunu birebir arıyor: uygunsuz içeriğe
  ve tacizci kullanıcıya karşı sıfır tolerans, ve bunun uygulandığının
  taahhüdü.
- **Hesap sonlandırma.** Kuralları çiğneyeni kapatma hakkı.
- **Konum.** Giftbox'ın nereye bırakıldığı diğer kullanıcılara gösterilir; bu
  ürünün kendisi ve kullanıcı bunu bilerek bırakır.
- **Asgari yaş şartı.** App Store derecelendirmesini 17+'a elle yükselttik
  (§2, Step 7) ve override'ın dayanağı budur — koşullarda yazmıyorsa
  override'ın gerekçesi de yok.
- **Sorumluluk reddi ve yargı yetkisi.**

**Not:** Apple'ın standart EULA'sı da kullanılabilir ama kullanıcı içeriği ve
konum için kendi metnimiz gerekiyor.

### ✅ Gizlilik Politikası

**Yayında (2026-08-27):** https://dropgiftbox.com/tr/privacy — TR + EN,
KVKK + GDPR. App Privacy anketi doldurulurken 2. bölümdeki veri listesi
birebir kaynak olarak kullanılabilir.

**Neden zorunlu:** App Store Connect gönderim için URL istiyor, alan boş
bırakılamıyor. Play Console da aynı.

**Anlatması gerekenler — uygulamanın gerçekte topladıkları:**

| Veri | Nereden | Ne için |
|---|---|---|
| E-posta, ad, Google hesap kimliği | Google ile giriş | Hesap |
| Telefon numarası | Kayıt | Tekillik, hesap kurtarma |
| Kullanıcı adı, biyografi, avatar | Kullanıcı | Profil |
| **Konum** | Cihaz, yalnızca uygulama açıkken | Yakındaki Giftbox'lar; bırakılan Giftbox'ın yeri |
| Fotoğraflar | Kullanıcı | Giftbox ve gönderiler |
| Mesajlar | Kullanıcı | İletişim |
| Bildirimler | Kullanıcı | Moderasyon |

Ayrıca: verinin nerede tutulduğu (kendi sunucumuz), ne kadar süreyle
(Giftbox 24 saat, gönderi kalıcı), **hesap silinince ne olduğu** (hesap
mezar taşına dönüşür, giftbox'lar ve gönderiler kaldırılır — bu davranış
kodda var ve doğrulandı), üçüncü taraflar (Google: giriş ve harita).

### ✅ İkisini de uygulamadan tıklanabilir yapmak

**Yapıldı (2026-08-27):** paywall ve GiftCoin ekranındaki linkler
`LegalLinks` üzerinden canlı sayfaları tarayıcıda açıyor, okuyucunun dilinde.

`lib/features/auth/presentation/welcome_screen.dart` şu an şunu yazıyor:

> "Devam ederek Kullanım Koşulları ve Gizlilik Politikası'nı kabul etmiş
> olursun."

Düz metin, **hiçbir yere link vermiyor**. Metin varken belge yoksa beyanın
dayanağı da yok. İkisi de yayınlanınca burası tıklanabilir hâle gelmeli, ve
Ayarlar'dan da ulaşılabilmeli.

---

## 2. Beyanlar

### ✅ Content Rights

**"Yes, it contains, shows, or accesses third-party content, and I have the
necessary rights"** — haritayı Google çiziyor, fotoğraflar kullanıcılara ait.
Gerekçe [IOS_RELEASE.md](IOS_RELEASE.md) §1'de.

### ✅ Age Rating — Step 1

| Soru | Cevap | Neden |
|---|---|---|
| Parental Controls | **No** | Yok |
| Age Assurance | **No** | Yaş doğrulaması yok |
| Unrestricted Web Access | **No** | WebView yok, uygulama içi tarayıcı yok |
| User-Generated Content | **Yes** | Ürünün kendisi |
| Social Media | **Yes** | Harita ve Keşfet, bir Giftbox'ı çevredeki herkese dağıtır |
| Social Media Disabled Under 13 | **No** | Declared Age Range API çağrılmıyor |
| Messaging and Chat | **Yes** | Tam mesajlaşma var |
| Advertising | **Yes** | Bugün reklam yok; ödüllü reklam geliyor (§6) |

Derecelendirme **hesaplanır, seçilmez**. Bu cevaplar + Step 2 içerik soruları
17+/18+ üretir.

Advertising bilerek erken beyan edildi: yayından sonra yaş derecesini
yükseltmek sarsıcı bir iştir — mevcut kullanıcılara bildirim gider, bazı
bölgelerde uygulama geçici olarak listeden düşer. Zaten 17+'a gidiyoruz, o
yüzden şimdi söylemek hiçbir şeye mal olmuyor.

### ✅ Age Rating — Step 2 (Mature Themes)

| Soru | Cevap | Neden |
|---|---|---|
| Profanity or Crude Humor | **Infrequent** | İnsanlar mesajlaşıyor ve açıklama yazıyor; küfür olur. Uygulamanın çekiciliği bu değil, o yüzden "Frequent" değil |
| Horror/Fear Themes | **None** | Korku uygulamanın hiçbir yerinde bir tema değil |
| Alcohol, Tobacco, or Drug Use | **Infrequent** | Fotoğraf paylaşılan bir uygulamada içki ve sigara görüntüsü olur |

**Genel kural — kullanıcı içeriği nasıl derecelendirilir:** soru "sen ne
koydun" değil, "kullanıcı neyle karşılaşır". Giftbox yayın öncesi moderasyon
yapmıyor (bildirim sonrası kaldırıyor), yani insanların yüklediği her şey
en az bir kez görünür. Bir mesajlaşma uygulamasında küfre "None" demek
inandırıcı değildir ve uygulamanın kendi bildirme sebepleriyle çelişir —
`reportReasonNudity`, `reportReasonHarassment`, `reportReasonViolence`,
`reportReasonHate`, `reportReasonIllegal` hepsi menüde duruyor. Bir içerik
türünü bildirilecek kadar mümkün görüp derecelendirmede yok saymak, ilk
şikâyette açık verir.

Adım 2'nin başındaki not — "uygulama içi kontrollerin varsa, onları açmış bir
kullanıcının karşılaşacağını düşün" — bizde geçerli değil: Step 1'de Parental
Controls'a "No" dedik, yani ham deneyim derecelendiriliyor.

### ✅ Age Rating — Step 3 (Medical or Wellness)

| Soru | Cevap |
|---|---|
| Medical or Treatment Information | **None** |
| Health or Wellness Topics | **No** |

Burada fiil değişiyor ve cevabı değiştiren şey bu. Adım 2 içeriğin uygulamada
**geçip geçmediğini** soruyordu — kullanıcı ne yüklerse o geçer, o yüzden
"Infrequent". Adım 3 ise teşhis, yönlendirme ve tavsiye **sunan** içeriği
soruyor. Sunmak yazarlık gerektirir; Giftbox hiçbir konuda tavsiye vermiyor.

Kullanıcının birine "bol bol su iç" yazması bunu değiştirmez: uygulama sağlık
tavsiyesi veren bir yüzey sunmuyor, kişiler arası bir mesaj taşıyor.

### ✅ Age Rating — Step 4 (Sexuality or Nudity)

| Soru | Cevap | Neden |
|---|---|---|
| Mature or Suggestive Themes | **Infrequent** | Yabancıların tanışıp mesajlaştığı bir uygulamada olgun konular geçer |
| Sexual Content or Nudity | **Infrequent** | Kısmi çıplaklık *(mayo, üstsüz)* olur; uygulamanın kendi bildirme menüsünde zaten "Müstehcen içerik" var |
| Graphic Sexual Content and Nudity | **None** | Yasak, kaldırılıyor, ve zaten App Store'da hiçbir uygulamada olamaz |

Üçüncü satır, "daha dürüst olmak için daha fazlasını işaretle" sezgisinin
**yanlış** olduğu tek yer. Bu satır "açık cinsel içerik geçebilir" demek değil,
**"uygulamam açık cinsel içeriğe izin veriyor"** demektir. Giftbox vermiyor —
kurallar yasaklıyor, üç bildirimde otomatik kalkıyor — ve Guideline 1.1.4
zaten pornografik uygulamaları App Store'a hiç almıyor. "Infrequent" demek,
ihlal beyan etmeye yaklaşmaktır.

İkinci satırda ise ters yönde bir cazibe var: "yasakladık, o hâlde None".
Değil. Yayın öncesi moderasyon yok; içerik kaldırılana kadar görünüyor. Bir
şeye bildirme sebebi yazacak kadar mümkün gözüyle bakıp derecelendirmede
yok saymak, ilk şikâyette savunulamaz.

### ✅ Age Rating — Step 5 (Violence)

| Soru | Cevap | Neden |
|---|---|---|
| Cartoon or Fantasy Violence | **None** | Oyun yok, çizim yok, kurgu yok — uygulama gerçek yerlerin fotoğrafını taşıyor |
| Realistic Violence | **Infrequent** | Bildirme menüsünde "Şiddet" var; imkânsız gördüğün şeye bildirme sebebi yazmazsın |
| Prolonged Graphic or Sadistic Realistic Violence | **None** | Yasak ve kaldırılıyor; ayrıca **uygulamada video yok**, "prolonged" için süre gerekir |
| Guns or Other Weapons | **Infrequent** | Tanım çok geniş — "zarar verebilecek nesnelere atıf ya da tasvir". Fotoğraf paylaşılan bir uygulamada bıçak, av tüfeği, müzede kılıç görünür |

Video iddiası kontrol edilebilir: sunucu yalnızca `image/jpeg`, `image/png`,
`image/webp`, `image/heic`, `image/heif` kabul ediyor
(`MediaService.AllowedContentTypes`) ve istemcide hiçbir video yolu yok.

**Kullanıcı içeriğinde çizgiyi nereye çekiyoruz.** "Her fotoğraf her şeyi
içerebilir, o hâlde her yere Infrequent" demek beyanı anlamsızlaştırır. İki
soru soruyoruz: *(1)* uygulamanın kendi moderasyon sözlüğü bunu öngörüyor mu,
*(2)* ortalama bir kullanıcının akışında makul mü. Şiddet birinciyi geçiyor,
silah ikinciyi; çizgi film şiddeti ikisini de geçmiyor.

### ✅ Age Rating — Step 6 (Chance-Based Activities)

| Soru | Cevap |
|---|---|
| Simulated Gambling | **None** |
| Contests | **None** |
| Gambling | **No** |
| Loot Boxes | **No** |

Uygulamada bahis yok, sıralama yok, ödül yok, rastgele kutu yok. Görüntülenme
ve beğeni sayıları kişisel istatistik — liderlik tablosu, rozet, seri ya da
başarım sistemi yok, yani "yarışma" değil.

**İsim yüzünden bir yanlış anlama riski var.** Uygulamanın adı Giftbox ve
kullanıcı gerçekten "kutu açıyor" — ama o kutunun içinde başka bir kullanıcının
kendi seçtiği fotoğraf var, satın alınmış rastgele sanal eşya değil. Loot box
tanımının hiçbir öğesi tutmuyor. İnceleme notlarına bir cümle yazmak, ekran
görüntüsüne bakan birinin aklına gelecek soruyu baştan kapatır.

**Elmas sistemi geldiğinde bu adım yeniden okunmalı.** Bugün "Hayır" olmasının
sebebi rastgelelik olmaması. Plana bir "sürpriz kutu", bir çark ya da rastgele
ikon ödülü girerse **Loot Boxes = Yes** olur ve Guideline 3.1.1 kazanma
olasılıklarının uygulamada yayınlanmasını zorunlu kılar. Mekanik seçilirken
bilinmesi gereken bir şey, sonradan öğrenilecek değil.

### ✅ Age Rating — Step 7 (Additional Information)

Cevaplar **13+** üretti. Bunu **"Override to Higher Age Rating" → 17+** ile
yükseltiyoruz.

**Neden yükseltmek doğru, sadece istenen olduğu için değil:** Giftbox
yabancıları konum üzerinden buluşturuyor ve özel mesajlaşma sunuyor. Bir
yetişkin, yakınındaki bir çocuğun Giftbox'ını görebilir, profiline gidebilir ve
ona yazabilir. Sosyal uygulamalarda bilinen en riskli desen budur ve 13+ bunu
olduğundan hafif gösterir. Yaş doğrulaması da yok — Step 1'de "Age Assurance:
No" dedik.

Aşağı indirmek yukarı çıkarmaktan her zaman kolaydır; yüksek başlamak ucuz
sigortadır.

**Bunun bir bedeli var, bilerek ödüyoruz:** Ekran Süresi kısıtlaması 17+'ın
altına ayarlı cihazlarda uygulama görünmez. Erişilebilir kitle küçülür.

**Override'ın getirdiği bir yükümlülük var.** Ekrandaki metin şunu söylüyor:
override, uygulamanın belirli bir yaş kategorisi ya da **yaş şartı olan bir
EULA'sı** olduğunda kullanılır. Yani 17+'a çıkmak, Kullanım Koşulları'nın
**asgari yaş şartını yazmasını** gerektirir — §1'deki EULA maddesine bu da
eklenmeli.

Uygulamada şu an hiçbir yaş kapısı yok: kayıt ad, kullanıcı adı ve telefon
istiyor, doğum tarihi sormuyor. Metinde şart belirtmek asgari gerekliliktir;
gerçek bir yaş kapısı daha güçlü durur ama zorunlu değildir.

**Age Suitability URL:** boş bırakılıyor, öyle bir belgemiz yok.

**Afganistan uyarısı:** bilgilendirme, yapılacak bir şey yok — kategoriye bağlı
otomatik bir kısıt.

### ⬜ App Privacy (nutrition label)

Gizlilik Politikası'ndaki tablo, App Store Connect'in kendi anketine
girilecek. İkisinin **birbirini tutması** gerekiyor; tutmaması tek başına
red sebebi.

Kritik ayrım: **Konum "Precise Location"** ve "App Functionality" amacıyla,
kullanıcı kimliğine **bağlı**. Bunu küçültmeye çalışmak yanlış beyandır.

---

## 3. Destek yüzeyi

### ✅ Destek URL'i

**Yayında (2026-08-27):** https://dropgiftbox.com/tr/support — SSS, iletişim
ve telif bildirimi kanalı tek sayfada. ASC'nin Support URL alanına bu girilir.

App Store Connect zorunlu kılıyor ve Guideline 1.2 "yayınlanmış iletişim
bilgisi" istiyor. Bir sayfa ve bir e-posta adresi yeterli.

### ✅ Telif bildirimi kanalı

**Yayında (2026-08-27):** destek sayfasının Telif hakkı bildirimi bölümü +
legal@dropgiftbox.com. ⚠️ **Posta kutuları henüz açılmadı:**
support@dropgiftbox.com ve legal@dropgiftbox.com adreslerinin gerçekten mail
alabilmesi gerekiyor — belgelere yazıldılar.

**Neden gerekli:** 2026-08-24'te bildirme sebeplerine **telif hakkı ihlali**
eklendi. Uygulama içindeki o düğme hızlı yol — hukuki yol değil: hakkını
arayan kişi çoğu zaman uygulamanın kullanıcısı değildir ve o düğmeye
basamaz.

**Gereken:** yayınlanmış bir adres (e-posta yeter) ve kime, neyi yazacağını
söyleyen kısa bir sayfa — hangi içerik, hangi eser, hak sahibi olduğuna dair
beyan, iletişim bilgisi. Destek URL'iyle aynı sayfada durabilir.

**Nereye:** EULA'nın kabul edilebilir kullanım listesine "başkasının eseri"
maddesi de girmeli — uygulamadaki sebep listesiyle kuralların birebir aynı
olması ilkesi (§1) buna da uyar.

### ⬜ Pazarlama URL'i *(isteğe bağlı)*

### ✅ Çalışmayan düğmeler

Sohbet başlığındaki sesli ve görüntülü arama ikonları kaldırıldı
(2026-08-21). İkisi de `onPressed: null` idi — var olmayan bir özelliğin gri
düğmesi, ve Guideline 2.1 bu tür yer tutucuları "tamamlanmamış uygulama"
başlığında sorgular. Arama özelliği ileride gelirse kendi ikonuyla gelir.

### ⬜ İnceleme notları

İnceleyene ne anlatmalı:

- Harita ürünün kendisi; konum olmadan uygulamanın yapacağı bir şey yok.
- Moderasyon: bildirme her içerik türünde var, 3 bağımsız bildirimde otomatik
  kaldırma, engelleme, eşleşme kaldırma.
- **Hesap silme yolu:** Ayarlar → Hesabımı Sil *(5.1.1(v))*.
- Test hesabı gerekiyorsa Google ile giriş — inceleyene çalışan bir hesap
  bırak.

---

## 4. Ekran görüntüleri ve metinler

- ⬜ 6.9" ve 6.5" iPhone ekran görüntüleri *(App Store zorunlu)*
- ⬜ Uygulama açıklaması, anahtar kelimeler, tanıtım metni
- ⬜ Play Store için ayrı görsel seti + 1024×500 feature graphic

---

## 5. Play tarafında ek olarak

- ⬜ **Gerçek upload keystore.** `android/app/build.gradle.kts` şu an release'i
  hata ayıklama anahtarıyla imzalıyor. Keystore üretilip SHA-1'i Firebase'e
  eklenmeli, yoksa Google ile giriş imzalı derlemede çalışmaz.
- ⬜ **Data safety formu** — App Privacy'nin Play karşılığı, aynı tabloyu ister.
- ⬜ **Hedef kitle ve içerik** anketi.

---

## 6. Para kazanma geldiğinde

Elmas sistemi planlanıyor: abonelik + uygulama içi satın alma + ödüllü reklam.
Tasarımı kullanıcı anlatacak; burada yalnızca **mağaza tarafında ne değişir**
yazıyor.

- ⬜ **Guideline 3.1.1.** Elmas dijital bir maldır; Apple IAP ve Play Billing
  dışında satılamaz. Harici ödeme linki red sebebidir.
- ⬜ **Satın alımları geri yükle.** Zorunlu; cihaz değiştiren kullanıcı
  aldığını geri alabilmeli.
- ⬜ **App Privacy güncellemesi.** Reklam SDK'sı veri toplar. Etiket
  güncellenmezse beyan yanlış hâle gelir.
- ⬜ **ATT izni.** Reklam SDK'sı IDFA'ya dokunuyorsa
  `NSUserTrackingUsageDescription` + izin akışı gerekir. Dokunmuyorsa
  gerekmez — SDK'yı seçerken bu bir kriterdir.
- ⬜ **Paid Apps sözleşmesi + banka + vergi formu.** Tamamlanmadan
  **sandbox'ta bile** satın alma çalışmaz.
- ⬜ **Ürün kimlikleri** App Store Connect ve Play Console'da birebir aynı
  yazılmalı.
- ⬜ Play tarafında **Ads** beyanı ve reklam içeriği anketi.

Zaten var olan iskele: `AppUser.isPremium` / `User.IsPremium`, yarıçapı
kapılayan `AccessRadius` *(ücretsiz 1 km, premium 30 km — sunucu her harita
sorgusunda yeniden hesaplıyor, istemci kendine premium veremez)* ve Ayarlar →
Premium satırı. Elmas sistemi bu şekle otursun; hak kontrolü zaten doğru yerde.

---

## Sıra

1. Gizlilik Politikası + Kullanım Koşulları yazılır ve yayınlanır.
2. Karşılama ekranındaki metin tıklanabilir yapılır, Ayarlar'a da eklenir.
3. App Privacy anketi doldurulur *(politika ile birebir aynı)*.
4. Destek sayfası açılır.
5. Ekran görüntüleri ve mağaza metinleri.
6. Play için keystore.

İlk ikisi olmadan gönderim yapılamaz; gerisi paralel ilerleyebilir.
