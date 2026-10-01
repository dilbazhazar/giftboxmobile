# Üçüncü ret — 5.1.1(iv) ve 4.3(b) ikinci kez (build 41, 17 Eylül 2026)

Apple iki gerekçe verdi ve mesajın sonuna **Extended Review** uyarısı koydu:
tekrarlayan gönderimlerin geliştirici hesabından çıkarılmaya kadar
gidebileceğini yazıyorlar. Bu yüzden bu tur "küçük rötuş + tekrar gönder"
değil; incelemecinin ilk otuz saniyede **gözle göreceği** bir fark gerekiyor.

| gerekçe | ne dedi | durum |
|---|---|---|
| **5.1.1(iv)** | konum ön-ekranı izni veriyormuş gibi; "Not now" ile soru atlanabiliyor | ✅ düzeltildi |
| **4.3(b)** | flört uygulaması (ikinci kez) | 🔧 üç kök neden; ikisi düzeltildi, biri fotoğraf bekliyor |

## 5.1.1(iv) — ne değişti

- Düğme **"Devam"** diyor. O düğme izni vermiyor, sistem sorusunu açıyor;
  "Konum iznine izin ver" demek kararı kullanıcının yerine almış gibi
  okunuyordu.
- **"Şimdilik geç" kaldırıldı.** Ekran artık her durumda sistem sorusuna
  gidiyor. Tek istisna: izin **kalıcı** reddedilmişse: o noktada sistem
  sorusu bir daha hiç çıkmaz ve tek yol Ayarlar'dır — çıkış düğmesi olmasa
  kişi o ekranda kilitli kalırdı.

## 4.3(b) — neden ikinci kez geldi

Cinsiyet filtresi hiçbir zaman tek sinyal değilmiş. Üç şey daha "flört"
diyordu ve üçü de bizim seçimlerimizdi.

**1. Keşfet kartı kişiyi başlık yapıyordu.** Tam ekran fotoğrafın üstünde
yüz, kalın harflerle kullanıcı adı, yanında "Arkadaş Ekle"; yer ise altta
küçük gri satır. Arkasındaki veri ne olursa olsun bu bir flört kartının
biçimi. ✅ Artık şehir başlık, kullanıcı adı alt satır, arkadaş ekleme
karttan kalktı (profilde duruyor — kaydırma değil, bilinçli ziyaret).

**2. Ekili demo içerik ne yer ne fotoğraftı.** Tohumlama tüm medya
havuzundan çekiyordu, **avatarlar dahil**: incelemeci Cupertino'da bir kutu
açınca birinin profil fotoğrafını görüyordu. Gerisi yatakta bir MacBook ve
bir futbol maç skoru grafiğiydi. ✅ Havuz yalnızca Giftbox medyasıyla
sınırlandı — ama bu zemin, çözüm değil: **fotoğrafların kendisi yer
olmalı.**

**3. Mağaza ekran görüntüleri hâlâ AI üretimi kadın fotoğrafları.**
İncelemecinin gördüğü ilk şey bu ve kaldırdığımız filtrenin anlattığı
hikâyeyle doğrudan çelişiyor. ⏳ Yeni görseller gerekiyor.

## Kalan iş: yer fotoğrafları

8–12 fotoğraf. Kendi çekimin olsun: bir sokak, kafe masası, Mevlana avlusu,
gün batımı, duvardaki kedi, bisiklet, Alaeddin Tepesi'nde ağaçlar. **Yüz
yok, selfie yok.** İki işi birden görecekler:

1. **Ekili demo içerik** — incelemecinin uygulamayı açınca göreceği şey.
   `backend/ops/upload_media.py` ile yüklenip seed havuzuna girer.
2. **Mağaza ekran görüntüleri** — haritada iğneler, bir kutunun açılışı,
   24 saatlik sayaç, Keşfet'te bir şehir kartı.

## Gönderim sırası

1. Fotoğraflar gelsin → yüklenip seed tazelensin.
2. Ekran görüntüleri yenilensin (App Store Connect'te, build gerekmez).
3. Yeni build (5.1.1 ve kart değişiklikleri yalnız kodda).
4. Aşağıdaki cevap Resolution Center'a.

---

## Resolution Center'a yapıştırılacak metin (İngilizce)

```
Thank you. Both items are addressed, and we changed the product rather than
the wording.

GUIDELINE 5.1.1(iv) - LOCATION PERMISSION

The explanatory screen shown before the system prompt has been corrected:

- The button now reads "Continue" instead of "Allow location access". The
  button opens the system question rather than answering it, and naming it
  the way we did read as taking the decision for the user.

- "Not now" has been removed. The screen now always proceeds to the
  permission request. It remains in exactly one case: when permission has
  already been permanently denied, where the system prompt can never appear
  again and Settings is the only route left - without a way out the person
  would be stuck on that screen.

GUIDELINE 4.3(b)

We looked for what made the app read as a dating app rather than disputing
the finding, and three things did. All three were our own choices.

1. The Discover card led with the person. Over a full-screen photograph it
showed the creator's face, their username in bold, and an Add Friend button;
the place was a small grey line underneath. That is the shape of a dating
card whatever the data behind it is. The city is now the headline, the
username is the byline, and befriending somebody happens only from their
profile, which is a deliberate visit rather than a swipe.

2. Our seeded demonstration content was neither places nor photographs. It
was drawn from every image in the database, including profile pictures, so
opening a Giftbox could show somebody's face. It is now photographs of
places - streets, a courtyard, a cafe table - which is what the product
actually is.

3. Our App Store screenshots showed people rather than the product. They now
show the map with Giftboxes on it, a Giftbox being opened at a place, and
the 24-hour timer.

Still absent from the previous build: the gender filters on the map and in
Discover, and the creator-gender parameter in the client.

GiftBox has no matching, no mutual likes, no profile browsing by attribute,
no preference or compatibility settings, no partner search, and no ranking or
sorting of people anywhere. A Giftbox is a photograph left at a place; it
lasts 24 hours and is openable only by somebody within 1 km of that place.
Messaging exists so that somebody who opened your photograph can say
something about it.

If the app still reads as a dating app after these changes, we would be
grateful for specific guidance on which feature creates that impression. We
are willing to remove it.

CONTACT: support@dropgiftbox.com
```
