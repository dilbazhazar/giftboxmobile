# İkinci ret — üç madde (build 40, 4 Eylül 2026)

Apple bu turda üç ayrı gerekçe verdi. İkisi düzeltildi, biri ürün değişikliği
gerektirdi ve o da yapıldı.

| gerekçe | ne dedi | ne yaptık |
|---|---|---|
| **2.1** | iPadOS'ta ATT izin ekranı bulunamadı | ATT artık açılışta soruluyor (önceden yalnız ödüllü reklam yüklenirken) |
| **1.1** | anahtar kelimeler sakıncalı içeriğe işaret ediyor | `anonim, tanış, sohbet, yakınımda, arkadaş` iki dilden de çıkarıldı |
| **4.3(b)** | flört uygulaması, benzerleri zaten var | haritadaki ve Keşfet'teki **cinsiyet filtresi kaldırıldı** |

## Neden ATT görünmüyordu

`AdConsent.ensure()` yalnızca `rewarded_ad_service` içinden çağrılıyordu; yani
izin ekranı, kullanıcı **GiftCoin Topla** ekranına girip reklam izlemeye
kalkışmadıkça hiç açılmıyordu. İncelemeci haklıydı — ve altındaki gerçek daha
kötüydü: uygulama, çoğu oturumda hiç izin istemediği bir izlemeyi beyan
ediyordu. Artık açılış sırasının ilk adımı, kendi kartlarımızdan ve Mobile Ads
SDK'sının başlatılmasından önce (SDK aynı çağrının içinde, cevaptan sonra
başlıyor).

## 4.3(b) — neden filtreyi kaldırdık

İncelemecinin gördüğü tablo bir flört uygulamasıydı ve sebepsiz değildi:
haritada "Tümü / Kadın" seçicisi, Keşfet'te cinsiyete göre filtrelenmiş insan
kartları, jetonla uzaktakini görme. Bir fotoğraf paylaşma uygulamasının,
paylaşanın cinsiyetine göre şehri süzmek için hiçbir sebebi yok.

Kaldırılanlar: haritadaki filtre, Keşfet'teki filtre çipleri ve depo
katmanındaki `creatorGender` parametresi — geri bağlanacak uç kalmasın diye.
Kayıtta cinsiyet sorusu duruyor (raporlama ve güvenlik için), ama artık
**kimin kimi göreceğini belirlemiyor**.

`test/features/discover_test.dart` içindeki iki test bunu koruyor: filtreyi
geri getiren commit kırmızı olur.

---

## Resolution Center'a yapıştırılacak metin (İngilizce)

```
Thank you. We have addressed all three items.

GUIDELINE 2.1 - APP TRACKING TRANSPARENCY

You were right that the prompt could not be found. The request was made
lazily, the first time a rewarded advert was loaded, so anyone who did not
open the daily reward screen was never asked at all.

It now runs as the first step of the launch sequence, before any of our own
dialogs and before the Google Mobile Ads SDK is initialised, so the question
comes before anything that could be used for tracking. A screen recording
from a physical device is attached showing a fresh install, the ATT prompt on
first launch, and the flow that follows it.

GUIDELINE 1.1 - KEYWORDS

The keywords have been rewritten. Removed from both languages: anonymous,
meet, chat, nearby, friends. The list is now about photographs and places
only: photo, location, map, share, discover, box, surprise, city, memory,
place, trip, explore, spot.

GUIDELINE 4.3(b) - THE APP IS NOT A DATING APP

We understand how the previous build read, and we have changed the product
rather than only the wording.

Removed in this build: the gender filter on the map, the gender filter in
Discover, and the creator-gender parameter in the client entirely. Nothing in
the app now sorts or narrows content by who posted it.

GiftBox has none of the mechanics of a dating app: no matching, no mutual
likes, no swiping through profiles, no compatibility or preference settings,
no distance-based partner search, no profile browsing by attribute. Discover
deals Giftboxes - photographs left at places in other cities - not people.
The gender question at registration remains only for safety reporting and is
no longer used to decide who sees whose content.

What the app is: someone leaves a photograph at the exact spot where they are
standing, it lasts 24 hours, and anyone who comes within 1 km can open it.
The unit of the product is a place and a photograph, not a person. Messaging
exists so that someone who opened your Giftbox can say something about it,
the way a comment works on a photo-sharing app.

We would be glad to make further changes if anything still reads the wrong
way, and we appreciate the guidance.

CONTACT: support@dropgiftbox.com
```

---

## App Review Information → Notes alanına yapıştırılacak metin

Resolution Center'daki cevap **bu ret'e** cevaptır; Notes ise **kalıcı
brief** — sonraki her gönderimde incelemecinin okuyacağı metin, o yüzden
"düzelttik" değil "böyle çalışıyor" diliyle yazılmış. 3864 karakter (CRLF ile
3940, sınır 4000). **2 Ekim 2026 güncellemesi** aşağıda.

Bu turun iki yeni gerçeği burada da duruyor: ATT'nin açılışta sorulduğu ve
uygulamanın neden flört uygulaması olmadığı. İkisi de gelecekteki bir
incelemecinin ilk aklına gelecek sorular.

```
GiftBox: someone leaves a photograph - a "Giftbox" - where they stand. It
lasts 24 hours and anyone who comes within 1 km can open it. The unit of the
product is a place and a photograph.

ACCESS
No demo account is needed: Sign in with Apple creates one in about thirty
seconds, and Private Relay works. Registration asks for a display name,
username, date of birth (18+), gender and consent; phone and referral code
are optional.

PLEASE ALLOW LOCATION
The content is location-based, so a denied prompt makes the map look empty.
We keep live Giftboxes seeded around Apple Park, Infinite Loop, Cupertino,
Sunnyvale and San Jose; opening one requires being within 1 km. If denied,
the map falls back to Istanbul, and Discover has content wherever you are.

APP TRACKING TRANSPARENCY
The ATT prompt is the first step of the launch sequence, before our own
dialogs and before the Mobile Ads SDK is initialised, so it comes before
anything that could track. It appears on the map screen a moment after the
location prompt.

THIS IS NOT A DATING APP
No matching, no mutual likes, no swiping through profiles, no compatibility
or preference settings, no partner search, no browsing people by attribute.
Discover deals Giftboxes - photographs left in other cities - and each card
leads with the place, not the person; befriending somebody happens only from
their profile, never from the feed. Nothing sorts or narrows content by who
posted it: the gender filters on the map and in Discover are gone, along
with the creator-gender parameter in the client. The gender question at
registration remains only for safety reporting. Messaging exists so somebody
who opened your Giftbox can say something about it, as a comment does on a
photo-sharing app.

WHERE THINGS ARE
Tabs: Map (its + drops a Giftbox), Discover, Messages, Profile -> Settings.
Reporting (ten reasons) and blocking are on every Giftbox, post, profile,
Discover card, message request and conversation. Account deletion: Settings
-> My Profile, which re-verifies identity before erasing.

AGE AND MODERATION
18+, enforced on the server and not only in the interface. Content is
user-generated and moderated, with automatic takedown at three independent
reports and review within 24 hours.

IN-APP PURCHASES
Premium is an auto-renewing subscription in weekly, monthly and yearly
lengths: wider reach in Discover, double daily rewards, visitor lists,
unlimited messaging and a badge. Profile -> Settings -> Premium, or the crown
on the map - that screen shows each plan's title, length and price with the
Terms of Use and Privacy Policy links, Restore Purchases and the auto-renewal
disclosure. Manage or cancel at Settings -> My Plan.
GiftCoins are consumable packs that open distant Giftboxes, also earned free
through daily rewards, referrals and the rewarded video: Profile -> Settings
-> GiftCoins, or the coin balance on the map.
All products ship with this version; every receipt is verified on our
server.

ADVERTISING
No banners and no interstitials - one rewarded video the person starts
themselves, at most five times a day. Refusing ATT still plays it and still
pays the reward.

CONTENT AND THIRD-PARTY MATERIAL
The seeded demonstration Giftboxes are the developer's own photographs of
places - a lake, a rainy street, a park, a city seen from a hill - and so are
the App Store screenshots. No people appear in either. Map data comes from
the licensed Google Maps SDK; nothing else third-party is included.

EXTERNAL SERVICES
Apple (Sign in with Apple, StoreKit - the only payment path), Google (Sign-In,
Maps SDK, Mobile Ads with UMP consent, Firebase Cloud Messaging), our own API
and database at backend-cti.dropgiftbox.com, Cloudflare, and our own SMTP
server for transactional mail. No AI service runs in the app. The app behaves
identically in every region.

CONTACT: support@dropgiftbox.com
```

---

## Ekran kaydı — bu tur ne göstermeli

Apple bu sefer çok net: **temiz kurulumdan** (ya da izleme izinleri
sıfırlandıktan sonra) başlayan, ATT ekranının **veri toplanmadan önce**
çıktığını gösteren bir kayıt.

1. Ayarlar → Gizlilik ve Güvenlik → İzleme → uygulamayı sil ya da izinleri
   sıfırla (en temizi: uygulamayı silip TestFlight'tan yeniden kur).
2. Kaydı başlat, uygulamayı aç.
3. Giriş → kayıt → konum izni.
4. Harita açılır açılmaz **ATT ekranı** çıkacak — "İzin Ver"e bas.
5. Sonrasındaki akışı kısaca göster (harita, bir kutu, GiftCoin ekranı).

Kaydı hem Resolution Center cevabına ek dosya olarak yükle, hem de App Review
Information → Notes alanına referansını yaz (Apple ikisini de istedi).

## Göndermeden önce

- Yeni build şart: ATT ve filtre değişikliği yalnız kodda.
- Ekran görüntüleri: Apple 2.3.3'ü zaten hatırlatmıştı; model görünümlü
  kadınların baskın olduğu görseller 4.3(b) algısını besliyor. Haritayı,
  kutuları ve şehri gösteren görsellerle değiştirmek bu turda işe yarar.
- Yaş sınırı 18+ duruyor; flört uygulaması olmadığımızı söylerken bunun
  gerekçesi kullanıcı üretimi içerik ve mesajlaşma, tanışma değil.

---

## 9 gün "Waiting for Review" — durum sorma (14 Eylül 2026)

5 Eylül'de gönderildi, 14 Eylül'de hâlâ kuyrukta ve durumu **"In Review"
bile değil** — yani henüz kimse eline almamış. Apple'ın tipik süresi 24-48
saat, başvuruların çoğu ilk gün alınır. Bu bekleme normal değil, sormak
yerinde.

Muhtemel sebep: 4.3(b) almış bir gönderim yeniden yollandığında Apple bunu
çoğu zaman daha derin, ikinci bir konsept incelemesine yönlendiriyor ve o
kuyruk yavaş işliyor. Yani bekleme kötü haber olmak zorunda değil; ama
sormamak için de sebep değil.

**Hızlandırılmış inceleme (expedited) talep etme.** O yol kritik hata
düzeltmeleri ve tarihli etkinlikler için; hakkı sınırlı ve yerinde
kullanılmadığında bir dahakine elde kalmıyor. İlk sürümün yavaş ilerlemesi
bu tanıma girmiyor.

**Nereden:** App Store Connect → Contact Us (Apple ret mesajında da bu
modülü işaret etmişti) → App Review → durum sorgusu.

```
Hello,

Our submission has been in Waiting for Review for nine days, and we would
appreciate a status update.

App: GiftBox: Fotografini Birak
Apple ID: 6803921296
Version: 1.0.0
Submitted: 5 September 2026

This version responds to the previous review, where we addressed all three
items: the App Tracking Transparency request now runs at launch and a screen
recording of it is attached to the submission, the keywords were rewritten,
and the gender filters on the map and in Discover were removed along with the
creator-gender parameter, because we understood how the earlier build read.

We are not asking for an expedited review - only to confirm the submission is
in the queue, and whether anything further is needed from us.

Thank you,
Hazar Dilbaz
support@dropgiftbox.com
```

Beklerken sunucu tarafı ayakta tutuluyor: 14 Eylül itibarıyla API sağlıklı ve
ekili 26 kutu canlı (Cupertino 3, Sunnyvale 2, Santa Clara 1, San Jose 1 —
incelemecinin bölgesi dolu). `seed_review.py` altı saatte bir tazeliyor, yani
inceleme ne zaman başlarsa başlasın harita dolu olacak.
