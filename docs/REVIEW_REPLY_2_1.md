# Guideline 2.1 — "Information Needed" cevabı

Apple, sınırlı inceleme geçmişi olan geliştirici hesaplarına bunu rutin olarak
gönderir. **Uygulamada bir kusur bulunmuş değil** — binary bu turda geçti ve
ilk kez insan incelemesine girdi. İstenen, yedi maddelik bir tanıtım dosyası.

Aşağıdaki metin **iki yere birden** girecek (Apple ikisini de istiyor):

1. **App Store Connect → Resolution Center** → bu ret mesajına cevap olarak
2. **App Store Connect → App Review Information → Notes** alanına

Ekran kayıtları çekildi ve sıkıştırıldı; dosyalar ve içerikleri aşağıda.

---

## Yapıştırılacak metin (İngilizce)

Resolution Center ve Notes alanları **4000 karakterle** sınırlı; bu metin
3908 karakter (satır sonları CRLF sayılsa bile 3983). Fiyat rakamı bilerek
yok — fiyatlar zaten App Store Connect'te tanımlı ve ülkeye göre değişiyor,
metne yazmak onları ikinci bir yerde eskimeye bırakmak olurdu.

```
Answers to all seven items; same text in App Review Information -> Notes.

1. SCREEN RECORDING
Two recordings are attached, made on a physical iPhone on the latest iOS. The
first begins with launching the app and shows Sign in with Apple, registration,
the map, dropping and opening a Giftbox, the report and block controls, and the
Premium and GiftCoin screens with each plan's title, length and price beside
the Terms of Use and Privacy Policy links. The second shows content deletion
and account deletion, including the identity re-verification.

2. PURPOSE AND AUDIENCE
GiftBox is a location-based photo sharing app for adults. Someone leaves a
photo - a "Giftbox" - where they stand; it lasts 24 hours and anyone who comes
within 1 km can open it, so the city becomes the feed. Audience: adults 18+,
initially in Turkey. The age limit is enforced on the server, not only in the
interface: under-18s are refused.

3. SETUP AND ACCESS
No demo account is needed: Sign in with Apple creates an account in about
thirty seconds. Registration asks for a display name, username, date of
birth (18+), gender and consent; phone and referral code are optional.

Please ALLOW location: the content is location-based. We have seeded live
Giftboxes around Apple Park, Infinite Loop, Cupertino, Sunnyvale and
San Jose; opening one requires being within 1 km. If location is denied the
map falls back to Istanbul, which also has content, and Discover has content
anywhere.

Tabs: Map (its + drops a Giftbox), Discover, Messages, Profile -> Settings.
Reporting (ten reasons) and blocking are on every Giftbox, post, profile,
Discover card, message request and conversation. Account deletion: Settings ->
My Profile.

4. EXTERNAL SERVICES
- Apple: Sign in with Apple; StoreKit In-App Purchase, the only payment path;
  on-device CLGeocoder for city names.
- Google: Sign-In; Maps SDK for iOS; Mobile Ads (AdMob) with the UMP consent
  SDK for one optional rewarded video; Firebase Cloud Messaging.
- Our own API and database at backend-cti.dropgiftbox.com, which verifies
  every purchase receipt.
- Cloudflare (DNS/CDN) and our own SMTP server for transactional mail.
No AI service runs in the app and no user data reaches one.

5. REGIONAL DIFFERENCES
The app behaves identically everywhere: no region-gated features or content
rules. Only map content (it follows the
device's location) and interface language (Turkish and English, otherwise
English) vary.

6. REGULATED INDUSTRY AND THIRD-PARTY MATERIAL
Not a regulated industry: no financial, medical, gambling or government
service. GiftCoins are a virtual item with no cash value and cannot be
redeemed, transferred or withdrawn.
The people in our screenshots and seeded demo Giftboxes are not real: every
human figure is an AI-generated image made for GiftBox, no real person is
depicted or used as source material, and we hold full commercial rights.
Map data comes from the licensed Google Maps SDK; no other third-party
copyrighted material is included. Everything else is user-generated and
moderated, with automatic takedown at three reports.

7. IN-APP PURCHASES
Premium is an auto-renewing subscription in weekly, monthly and yearly
lengths, unlocking a wider reach in Discover, double daily rewards, visitor
lists, unlimited messaging and a badge. Profile -> Settings -> Premium, or the
crown on the map: that screen shows each plan's title, length and price with
the Terms of Use and Privacy Policy links, Restore Purchases and the
auto-renewal disclosure. Manage or cancel at Settings -> My Plan.
GiftCoins are consumable packs that open distant Giftboxes; they are also
earned free through daily rewards, referrals and the rewarded video. Profile
-> Settings -> GiftCoins, or the coin balance on the map; Restore Purchases is
there too.
All products are configured in App Store Connect and submitted with this
version.

CONTACT: support@dropgiftbox.com
```

---

## Ekran kaydı — çekildi

İki kayıt var, ikisi de gerçek cihazda ve güncel iOS'ta:

| dosya | süre | boyut | içerik |
|---|---|---|---|
| `giftbox-review.mp4` | 4:54 | 41 MB | açılış, Apple ile giriş, kayıt, harita, GiftBox bırakma/açma, bildirme, engelleme, mesajlaşma, Premium, GiftCoin, gönderi |
| `giftbox-deletion.mp4` | 0:52 | 7 MB | içerik silme, **hesap silme** ve silmeden önceki kimlik doğrulama |
| `giftbox-review-full.mp4` | 5:46 | 48 MB | ikisi tek dosyada birleştirilmiş hali |

Ham kayıtlar 702 MB ve 62 MB'tı; Apple'ın ek dosya sınırına sığmıyordu.
Çözünürlüğe (1170×2532) dokunmadan yeniden kodlandılar — ekran kaydı 19 Mbps
ile kaydediliyor, oysa arayüz görüntüsü bunun onda birinde bile kayıpsıza
yakın durur. 60→30 fps düşürüldü; gezinmede fark edilmiyor, metinler
okunaklılığını koruyor.

```
ffmpeg -i <ham.mov> -c:v libx264 -preset veryfast -crf 24 -vf fps=30   -pix_fmt yuv420p -c:a aac -b:a 96k -movflags +faststart <cikti.mp4>
```

Ya birleştirilmiş tek dosyayı yükle, ya da ikisini ayrı ek olarak. Apple'ın
"kayıt uygulamanın açılışıyla başlamalı" şartını ilk dosya karşılıyor.
Dosya yine büyük gelirse listelenmemiş (unlisted) bir YouTube bağlantısı da
kabul ediliyor; bağlantıyı cevabın 1. maddesine yaz.

---

## Göndermeden önce

- Ekili demo GiftBox'lar 24 saatte söner; tazeleme sunucuda altı saatte bir
  otomatik çalışıyor (`backend/ops/seed_review.py`). Yine de göndermeden önce
  haritada kutu olduğunu doğrula.
- Ekran görüntüleri: Apple 2.3.3'ü hatırlatmış — mağaza görsellerinin
  **uygulamanın kullanımda halini** göstermesi gerekir, sadece logo/giriş
  ekranı olmaz. Mevcut görseller uygulama ekranlarını gösteriyor; giriş
  ekranı veya salt başlık görseli varsa değiştir.
- IAP ürünleri bu sürümle birlikte gönderilmiş olmalı (3.1.1). Premium'un üç
  planı ve dört GiftCoin paketi "Ready to Submit" durumunda ve bu sürüme
  bağlı olsun.
