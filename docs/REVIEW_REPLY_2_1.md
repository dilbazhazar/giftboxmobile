# Guideline 2.1 — "Information Needed" cevabı

Apple, sınırlı inceleme geçmişi olan geliştirici hesaplarına bunu rutin olarak
gönderir. **Uygulamada bir kusur bulunmuş değil** — binary bu turda geçti ve
ilk kez insan incelemesine girdi. İstenen, yedi maddelik bir tanıtım dosyası.

Aşağıdaki metin **iki yere birden** girecek (Apple ikisini de istiyor):

1. **App Store Connect → Resolution Center** → bu ret mesajına cevap olarak
2. **App Store Connect → App Review Information → Notes** alanına

Ekran kaydı (madde 1) yalnızca gerçek cihazda çekilebilir; çekim listesi en
altta.

---

## Yapıştırılacak metin (İngilizce)

```
Thank you for the review. Answers to all seven items are below, and the same
information has been added to the App Review Information → Notes field.

1. SCREEN RECORDING

A screen recording captured on a physical iPhone running the latest iOS is
attached. It begins with launching the app and shows, in order: Sign in with
Apple and the registration flow; the map and dropping a Giftbox; opening a
Giftbox left by someone else; user-generated content together with the report
and block controls; the Premium subscription screen showing the title,
duration and price of each plan and the links to the Terms of Use and Privacy
Policy; the GiftCoin purchase screen; and finally the account deletion flow.

2. PURPOSE AND TARGET AUDIENCE

GiftBox is a location-based photo sharing app for adults. A person leaves a
photo — a "Giftbox" — at the exact spot where they are standing. It stays
there for 24 hours, and anyone who comes within 1 km of that spot can open it.

The problem it solves: social apps show a feed chosen by an algorithm and
disconnected from where the reader actually is. GiftBox ties sharing back to a
real place. A photo left at a cafe, a park or a campus can only be opened by
someone who physically goes near it, which turns the city itself into the feed
and gives people a reason to look at where they are standing.

Target audience: adults aged 18 and over, initially in Turkey, who are
interested in local discovery, photography, and meeting people nearby. The age
limit is enforced on the server, not only in the interface: the date of birth
entered at registration is validated server-side and anyone under 18 is
refused an account.

3. SETUP AND ACCESS

No demo account is needed and none is provided, because Sign in with Apple is
fully supported and creates a working account in about thirty seconds. Apple's
Private Relay address works normally; we never write to the address for any
purpose other than the account itself.

To set up:
 a. Launch the app and tap "Sign in with Apple" (Google Sign-In is also
    offered).
 b. On the registration screen: enter a display name and a username, choose a
    date of birth 18 or more years ago (younger accounts are refused), select
    a gender, and tick the data-protection consent box. The phone number and
    referral code fields are optional and may be left empty.
 c. Allow location when asked. This matters — please see the note below.

IMPORTANT — HOW TO SEE CONTENT

The map shows only Giftboxes near the device, so what appears depends on where
the device is:

 • If you ALLOW location: we have seeded live Giftboxes around the Apple
   campus area — Apple Park, Infinite Loop and Main Street in Cupertino, plus
   Sunnyvale, Santa Clara and downtown San Jose. Opening requires being within
   1 km, so the Apple Park and Infinite Loop boxes are the ones openable from
   the campus itself.
 • If you DENY location: the map falls back to Istanbul, where live Giftboxes
   also exist (Karakoy, Taksim).
 • The "Discover" tab always has content regardless of location: it deals
   Giftboxes from cities more than 30 km away.

WHERE THE MAIN FEATURES ARE

 • Map (first tab) — nearby Giftboxes. The + button leaves one: take or choose
   a photo, add an optional caption, confirm.
 • Discover (second tab) — Giftboxes from distant cities, one card at a time.
 • Messages (third tab) — direct messages and message requests. The ... button
   in a conversation header blocks the other person.
 • Profile (fourth tab) — your posts, your Giftboxes, and Settings.
 • Reporting — every Giftbox, post, profile, Discover card and message thread
   has a report control offering ten reasons.
 • Blocking — available from any profile, friend row, message request, and
   inside a conversation.
 • Premium — Profile → Settings → Premium, or the crown button on the map.
 • GiftCoins — Profile → Settings → GiftCoins, or the coin balance on the map.
 • Account deletion — Profile → Settings → My Profile → Delete Account.

4. EXTERNAL SERVICES USED

 • Apple — Sign in with Apple (authentication); StoreKit / In-App Purchase
   (all payments; the app contains no other payment path); CLGeocoder, on the
   device, to turn coordinates into a city name.
 • Google — Google Sign-In (authentication); Google Maps SDK for iOS (map
   rendering); Google Mobile Ads (AdMob) with the User Messaging Platform
   consent SDK (one optional rewarded video); Firebase Cloud Messaging (push
   notifications).
 • GiftBox's own backend — our own API and PostgreSQL database, operated by
   us at backend-cti.dropgiftbox.com. It stores accounts, Giftboxes, posts,
   messages and reports, and it verifies every purchase receipt against
   Apple's signature before granting anything.
 • Cloudflare — DNS and CDN for our website and API domain.
 • Our own SMTP mail server — transactional email only: telling a user why an
   account was closed, and telling a reporter the outcome of their report.

No AI service is used at runtime and the app sends no user data to any AI
provider. AI image generation was used only to create the artwork in our App
Store screenshots and the photos inside the seeded demo Giftboxes; this is
described in item 6.

5. REGIONAL DIFFERENCES

The app functions consistently across all regions. There are no region-gated
features, no country feature flags, and no region-specific content rules. Two
things vary, and neither is a regional difference:

 • Map content varies with the device's location, because the product is
   inherently location-based — a Giftbox is visible only within 1 km of where
   it was left. The mechanic is identical everywhere.
 • Interface language follows the device setting. Turkish and English are
   supported; any other language falls back to English.

Prices are set per territory through App Store Connect in the ordinary way.
Our launch market is Turkey.

6. REGULATED INDUSTRY AND THIRD-PARTY MATERIAL

GiftBox does not operate in a regulated industry. It is not a financial,
medical, gambling, or government service. GiftCoins are an in-app virtual item
with no cash value: they cannot be redeemed for money, transferred or
withdrawn, and every purchase of them goes through Apple's In-App Purchase.

Third-party material: the human figures shown in our App Store screenshots,
in the app preview, and inside the seeded demo Giftboxes are not real people.
Every one is an AI-generated image created for GiftBox. No real person is
depicted and no photograph of a real person was used as source material. We
hold full commercial rights to this imagery. Map data is used through the
licensed Google Maps SDK for iOS under Google's terms. The app includes no
other third-party copyrighted material.

Everything else visible in the app is user-generated, and it is moderated:
report controls on every piece of content, blocking from every surface,
automatic takedown once three independent people report the same content, and
a published commitment to review reports within 24 hours.

7. IN-APP PURCHASES

There are two kinds of product, and both are configured in App Store Connect
and submitted with this version.

A. PREMIUM — an auto-renewing subscription, offered in three lengths:
   • 1 week   — 99.99 TRY    (giftbox_premium_weekly)
   • 1 month  — 299.99 TRY   (giftbox_premium_monthly)
   • 1 year   — 1,099.99 TRY (giftbox_premium_yearly)

   Premium gives: a 30 km reach for opening Giftboxes in Discover instead of
   the standard 1 km; double daily rewards; seeing who viewed your profile and
   who opened your Giftboxes; unlimited messages and friend requests; and a
   badge beside your name.

   How to navigate there: Profile tab → Settings → Premium, or the crown
   button on the map. The screen shows each plan's title, length and price
   together with links to the Terms of Use and the Privacy Policy, a "Restore
   purchases" control, and the auto-renewal disclosure. Managing or cancelling
   is at Settings → My Plan → Manage Subscription, which opens the App Store
   subscription page.

B. GIFTCOINS — consumable one-time purchases, not auto-renewing:
   • 150 coins   — 29.99 TRY
   • 300 coins   — 54.99 TRY
   • 600 coins   — 99.99 TRY
   • 1,500 coins — 199.99 TRY

   GiftCoins are spent to open a Giftbox in Discover that is too far away to
   walk to — 15 coins per card. They can also be earned without paying:
   through the seven-day daily reward streak, through the referral programme,
   and through an optional rewarded video advert the person starts themselves.
   They have no cash value and are neither refundable nor transferable.

   How to navigate there: Profile tab → Settings → GiftCoins, or tap the coin
   balance shown on the map. "Restore purchases" is on this screen too.

Every purchase is verified on our server against Apple's signature before
anything is granted.

ADDITIONAL NOTES

 • Advertising: there are no banners and no interstitials. The only advert is
   a rewarded video the person starts themselves, at most five times a day,
   from the daily reward screen. App Tracking Transparency is requested before
   the advertising identifier is ever read, and Google's consent form runs
   where required. Refusing either still plays the advert and still pays the
   reward — the advert is simply chosen without knowing anything about the
   viewer.
 • Location: foreground only. There is no background location mode and no
   "Always" permission. In Discover, other people's exact coordinates are
   never sent to the device — only a city name and a distance rounded to
   10 km.
 • Account deletion (Guideline 5.1.1(v)): Profile → Settings → My Profile →
   Delete Account. It works identically for Apple and Google accounts,
   re-verifies the person's identity with their provider before erasing
   anything, and then removes the profile, its content and all sessions.
 • EULA and Privacy Policy are linked on the sign-in screen, on both purchase
   screens, and under Settings → About.

CONTACT
support@dropgiftbox.com — https://dropgiftbox.com/en/support
```

---

## Ekran kaydı — çekim listesi

Apple'ın istediği: **gerçek cihazda**, **güncel iOS'ta**, **uygulamayı
açarak başlayan** tek bir kayıt. Tek çekimde yapılabilir, 4–6 dakika sürer.

### Çekimden önce

- **Doğru build**: telefondaki uygulama, incelemeye gönderilen TestFlight
  build'i olsun. Eski bir build'i çekmek, düzelttiğimiz şeylerin olmadığı
  bir uygulamayı göstermek olur.
- **Rahatsız Etmeyin açık**: gelen bildirim balonları kaydın içine düşmesin.
- **Konum izni verilmiş** ve telefon Konya'da olsun — harita 15 kutuyla dolu
  görünür. Boş bir harita, Guideline 2.1'in ta kendisidir.
- **Pil ve saat** görünür olacak, sorun değil; kırpma yapma.
- Ekran kaydı düğmesi yoksa: Ayarlar → Denetim Merkezi → **Ekran Kaydı**'nı
  ekle. Sonra sağ üstten aşağı kaydır → kayıt düğmesi → 3 saniye geri sayım.

### Sıra — neden bu sırayla?

Apple hem **kayıt olma** hem **hesap silme** akışını görmek istiyor. Aynı
Apple ID ile ikinci bir hesap açılamadığı için ikisini tek çekime sığdırmanın
tek yolu şu sıra: önce turu at, **sonra** hesabı sil, **hemen ardından**
yeniden kaydol. Böylece kayıt hem silmeyi hem kaydolmayı içerir ve sen
çekim biterken yine hesabı olan bir kullanıcı olursun.

1. **Açılış** — Ana ekrandan uygulamaya dokun; açılıştan haritaya kadar
   kesme yapma.
2. **Harita** — Konya'daki kutuları göster, haritayı biraz gezdir, bir
   kutuya dokun ve detayını aç (fotoğraf, bırakan kişi, kalan süre).
3. **GiftBox bırak** — + düğmesi → fotoğraf seç veya çek → açıklama yaz →
   bırak. Haritada belirdiğini göster.
4. **Bildirme ve engelleme** *(Apple özellikle istiyor)* — bir GiftBox'ta
   veya profilde **Bildir**'i aç, nedenler listesini göster, geri çık;
   sonra bir profilde **Engelle** seçeneğini göster.
5. **Keşfet** — sekmeye geç, bir kart çevir; GiftCoin harcandığını göster.
6. **Mesajlar** — sekmeyi aç, bir sohbete gir, üstteki ⋯ menüsünde
   engelleme seçeneğini göster.
7. **Premium** *(Apple özellikle istiyor)* — Ayarlar → Premium. **Üç planın
   adı, süresi ve fiyatı** ile **Kullanım Koşulları** ve **Gizlilik
   Politikası** bağlantıları ekranda net okunacak şekilde yavaşça kaydır.
   Bir plana dokunup Apple ödeme sayfasının açıldığını göster, sonra iptal
   et — satın almayı tamamlaman gerekmiyor.
8. **GiftCoin** — Ayarlar → GiftCoin; dört paketi ve fiyatlarını göster.
9. **Hesap silme** *(Apple özellikle istiyor)* — Ayarlar → Profilim →
   **Hesabı Sil** → kimlik doğrulama adımı → hesabın silindiğini ve giriş
   ekranına döndüğünü göster.
10. **Kayıt olma** *(Apple özellikle istiyor)* — Aynı kayıtta devam:
    "Apple ile Giriş Yap" → isim, kullanıcı adı, doğum tarihi (18 yaş
    üstü), cinsiyet, onay kutusu; profil fotoğrafı seçmeyi de göster
    (kalem simgesi) → devam → haritanın açıldığını göster. Kaydı burada
    bitir.

### Gönderme

Kaydı **Resolution Center'daki cevaba ek dosya olarak** yükle. Dosya çok
büyükse önce telefonda paylaş → boyutu küçült, yine olmazsa listelenmemiş
(unlisted) bir YouTube bağlantısı da kabul ediliyor; bağlantıyı cevabın
1. maddesine yaz.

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
