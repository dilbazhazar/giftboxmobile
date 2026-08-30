# App Review — notlar

App Store Connect'te **App Review Information → Notes** alanına yapıştırılacak
metin aşağıda. Altındaki bölümler, o metnin neden öyle yazıldığını ve
göndermeden önce doğrulanması gerekenleri anlatıyor.

Gönderim başına bir kez okunur ve incelemeyi hızlandıran tek şey budur: bir
incelemeci, tıkandığı yerde uygulamayı reddetmek yerine notlara bakar —
yeter ki notta gerçekten aradığı şey yazsın.

---

## Yapıştırılacak metin (İngilizce)

```
GiftBox is a location-based photo sharing app. People leave photos ("Giftboxes")
at their exact location; anyone who comes within 1 km can open them. Boxes
expire after 24 hours.

SIGNING IN
Sign in with Apple is fully supported — please use it if you prefer. No demo
account is needed: any Apple ID creates a working account in seconds. The only
required fields are a display name, a username and a one-time gender choice.
A phone number field exists but is optional and can be left empty.

SEEING CONTENT (important)
The map only shows Giftboxes near you, so what you see depends on location:

• If you ALLOW location — we have seeded live Giftboxes around your area:
  Apple Park, Infinite Loop and Main Street in Cupertino, plus Sunnyvale,
  Santa Clara and downtown San Jose. Opening one requires being within 1 km,
  so the Apple Park / Infinite Loop boxes are the ones you can open from the
  Apple campus.

• If you DENY location — the map falls back to Istanbul, where there are also
  live Giftboxes (Karaköy, Taksim).

• The "Discover" tab always has content regardless of where you are: it deals
  Giftboxes from cities more than 30 km away.

IN-APP PURCHASES
Premium is an auto-renewing subscription (weekly / monthly / yearly).
GiftCoins are consumables used to open distant Giftboxes in Discover.
All products are sandbox-testable. Purchases are verified server-side against
Apple's signature; "Restore purchases" is on both the Premium and GiftCoin
screens. Manage/cancel is under Settings → My Plan → Manage Subscription,
which opens the App Store subscriptions page.

MODERATION (Guideline 1.2)
• Report: every Giftbox, post, profile, message thread and Discover card has a
  report control, with 10 reasons. Reports are filed to our server.
• Block: available from any profile, friend row, message request and inside a
  conversation (the ⋯ button in the chat header).
• Auto-takedown: content reaching 3 independent reports is removed
  automatically, without waiting for review.
• We commit to reviewing reports within 24 hours and closing violating
  accounts. This is stated in our Terms.
• EULA + Privacy Policy are linked on the sign-in screen, above the sign-up
  button, on both purchase screens, and under Settings → About.

ACCOUNT DELETION (Guideline 5.1.1(v))
Settings → My Profile → Delete Account. It works for Apple and Google
accounts alike, removes the profile, content and sessions, and revokes all
tokens immediately.

LOCATION
Foreground only. There is no background location mode and no "Always"
permission. Location is used to place your Giftbox and to show nearby ones.
In Discover, other users' exact coordinates are never sent to the device —
only a city name and a distance rounded to 10 km.

CONTACT
support@dropgiftbox.com — https://dropgiftbox.com/en/support
```

---

## Neden bu şekilde yazıldı

**Demo hesap yok, ve bu bilinçli.** Apple demo hesabı yalnızca kayıt bir engel
oluşturuyorsa ister. Burada Apple ile Giriş çalışıyor ve kayıt saniyeler
sürüyor, o yüzden "gerek yok" demek, hazır bir hesabın süresi dolduğunda
çıkacak ret riskinden daha güvenli.

**En üstte konum uyarısı var** çünkü bu uygulamanın tek gerçek "değerlendiremedim"
(Guideline 2.1) riski bu: harita yalnızca yakındakini gösterir, incelemeci
Cupertino'dadır ve orada içerik yoksa boş bir ürün görür. Notun yarısı bunu
önlemek için.

**Her madde bir kılavuz numarası karşılıyor** — incelemeci bir maddeyi
kontrol ederken cevabı aramak zorunda kalmasın diye. 1.2 (moderasyon),
5.1.1(v) (hesap silme), 3.1.2 (abonelik) ve konum, notta adıyla geçiyor.

---

## Göndermeden önce doğrula

Ekilen GiftBox'lar **24 saatte söner**. İnceleme birkaç gün sürebildiği için
gönderim gününde tazelenmeleri gerekir:

```
python <scratchpad>/seed_review.py
```

Betiğin kaynağı bu depoda değil (tek seferlik operasyon aracı). Aynı işi elle
yapmak için: dokuz test hesabından biriyle giriş yapıp Cupertino ve İstanbul
koordinatlarına GiftBox bırakmak yeterli.

Kontrol:

```
ssh giftbox 'docker exec -i giftbox-postgres-1 psql -U giftbox -d giftbox -c \
  "SELECT \"City\", count(*) FROM giftboxes WHERE \"Status\"='"'"'Active'"'"' \
   AND \"ExpiresAt\" > now() GROUP BY 1 ORDER BY 1;"'
```

Cupertino / Sunnyvale / Santa Clara / San Jose ve İstanbul satırları dolu
olmalı.

---

## Hâlâ açık olan

**Yaş kapısı yok.** `STORE_LAYER.md` 17+ beyan ediyor ama uygulama hiçbir
yerde doğum tarihi sormuyor. Karşı cinsi dağıtan Keşfet filtresi ve
yabancılarla birebir mesajlaşma, Apple'ın gözünde flört-yakını okunabilir; o
durumda 17+ beyanı, uygulanamayan bir beyandır. Karar verilmeden gönderim
yapılabilir, ama sorulursa cevabın hazır olması gerekir.
