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
