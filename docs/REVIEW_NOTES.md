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
Sign in with Apple is fully supported — please use it, and no demo account is
needed: any Apple ID creates a working account in about thirty seconds. Apple's
private relay address works; we never email the address for any other reason.

Registration asks for a display name, a username, a date of birth, a one-time
gender choice, and a tick confirming the Turkish data-protection notice. The
phone number and referral code fields are optional and can be left empty.

AGE (Guideline 1.1.4 / 5.1.1)
GiftBox is 18+ and enforces it. The date of birth is checked on the server, not
only in the app, and anyone under eighteen is refused an account. The date is
shown in the profile afterwards and cannot be edited there. Our age rating is
set accordingly.

ADVERTISING
There are no banners and no interstitials. The only advert in the app is a
rewarded video the person starts themselves, from the daily reward screen, five
times a day at most. Google's consent form runs where it is required, and App
Tracking Transparency is requested before the identifier is ever read. Refusing
either still plays the advert and still pays the reward — the advert is simply
chosen without knowing anything about the viewer.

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

SCREENSHOTS AND DEMO IMAGERY
The people shown in our App Store screenshots and previews are not real
persons: every human figure is an AI-generated image created for GiftBox. No
real person is depicted and no photograph of a real person was used as source
material. We hold full commercial rights to use this imagery in the app and
its store listing. The same applies to the photos inside the seeded demo
Giftboxes described above.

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

**Görsellerdeki insanlar için AI beyanı var** çünkü ekran görüntülerinde ve
ekili demo kutularında görünen kadın yüzleri gerçek kişi sanılabilir; gerçek
bir kişinin izinsiz fotoğrafı 1.2 (kişilik hakları) sorusu doğurur. Beyan,
soruyu sorulmadan cevaplar: kimse gerçek değil, ticari kullanım hakkı bizde.

**Her madde bir kılavuz numarası karşılıyor** — incelemeci bir maddeyi
kontrol ederken cevabı aramak zorunda kalmasın diye. 1.2 (moderasyon),
5.1.1(v) (hesap silme), 3.1.2 (abonelik) ve konum, notta adıyla geçiyor.

---

## Göndermeden önce doğrula

Ekilen GiftBox'lar **24 saatte söner**, inceleme ise birkaç gün sürebiliyor.
Kontrol edildiğinde haritada sıfır kutu vardı — yani incelemeci o an baksa
boş bir uygulama görecekti, ki Guideline 2.1'in tam tanımı budur.

Bu yüzden tazeleme **otomatik**: `backend/ops/seed_review.py` sunucuda altı
saatte bir çalışıyor. Her çalıştığında kendi ektiği kutuları silip yenilerini
koyuyor, birikme yapmıyor, elle bırakılmış gerçek bir kutuya dokunmuyor
(kendi ektiklerini sabit bir kimlik önekinden tanıyor). Fotoğrafları da zaten
yüklenmiş medyadan yeniden kullanıyor.

Elle çalıştırmak için:

```
ssh giftbox 'python3 /opt/giftbox/ops/seed_review.py'
```

> **UYGULAMA ONAYLANDIKTAN SONRA CRON'U SİL.** Yayında bir üründe sahte
> içerik üretmeye devam etmesi, inceleme için haklı olan şeyin yayında
> savunulacak yanı olmaz.
>
> ```
> ssh giftbox 'crontab -l | grep -v seed_review | crontab -'
> ```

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

**Ekran görüntüleri.** Elimizdeki altı görsel **652×1412** — Apple'ın kabul
ettiği hiçbir boyut bu değil, yükleme reddedilir. Gereken: **1320×2868**
(6.9"). Mevcutlar ~1290×2796'lık tasarımın yarısı; büyütmek değil, tasarımdan
yeniden dışa aktarmak gerekiyor.

Ayrıca `image4` sohbet ekranında **mikrofon butonu** gösteriyor — o buton
uygulamadan kaldırıldı. Ekran görüntüsü eski bir derlemeden ve 2.3.1'e göre
tek başına ret sebebi. Yeniden alınmalı.

iPad ekran görüntüsü **gerekmiyor**: uygulama iPhone-only'ye çekildi.

**Mağaza metinleri** App Store Connect'te girilmedi.

**App Privacy anketi** reklam kalemlerini içermeli — `PrivacyInfo.xcprivacy`
ile birebir aynı olacak şekilde; tablo `docs/ADS.md` içinde.

---

## Posta kutuları — kapandı

`support@` ve `legal@dropgiftbox.com` kendi sunucumuzda çalışıyor. MX, SPF,
DKIM ve DMARC yayında; 2026-09-01'de uçtan uca doğrulandı — dışarıdan gelen
posta düşüyor, giden posta SPF ve DKIM'den geçiyor ve DKIM `From:` alanıyla
hizalı. Ayrıntı: `docs/MAIL.md`.

---

## Yaş kapısı — kapandı

Doğum tarihi kayıt sırasında soruluyor, 18 yaş sınırı sunucuda uygulanıyor ve
tarih profilde değiştirilemez halde duruyor. `STORE_LAYER.md`'deki beyan artık
uygulanabilir bir beyan.
