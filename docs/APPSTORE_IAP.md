# App Store satın almaları — kurulum

Kodun iki yakası hazır: uygulama StoreKit 2 ile satın alıyor, sunucu Apple'ın
imzasını doğrulayıp hakkı veriyor (`backend/ops` değil, canlıda). Bu belge
**yalnızca sizin yapabileceğiniz** kısmı anlatıyor — App Store Connect'e
benim erişimim yok ve olamaz; giriş, 2FA ve sözleşme imzası hesap sahibinindir.

Sıra önemli. Ürünler sözleşme imzalanmadan **sandbox'ta bile** çalışmaz.

---

## 1 · Sözleşme (bir kez) — ✅ zaten tamam

Hesapta önceki uygulamadan kalan sözleşme geçerli (2026-08-26'da doğrulandı):
Paid Apps Agreement **Active** (27 Tem 2027'ye kadar), banka hesabı Active,
W-8BEN Active. Sözleşme hesaba bağlıdır, uygulamaya değil — Giftbox için
yeniden imzalanacak bir şey yok. Süresi dolduğunda Apple aynı sayfadan
yenilemeni ister; o güne kadar bu bölümde iş yok.

## 2 · Abonelikler

App Store Connect → uygulama → **Monetization → Subscriptions**:

1. Bir **Subscription Group** oluştur — adı `Premium` olsun (grup adı
   kullanıcıya App Store'un yönet sayfasında görünür).
2. Grubun içine üç abonelik ekle. **Product ID'ler harfi harfine şöyle
   olmalı** — kod ve sunucu bu üç dizeyi bekliyor, bir harf farkı "doğrulanan
   ama hiçbir şey vermeyen satın alma" demek:

   | Product ID                | Süre    | Fiyat (₺)  | Referans adı     |
   |---------------------------|---------|-----------|------------------|
   | `giftbox_premium_weekly`  | 1 hafta | 99,99     | Premium Weekly   |
   | `giftbox_premium_monthly` | 1 ay    | 299,99    | Premium Monthly  |
   | `giftbox_premium_yearly`  | 1 yıl   | 1.099,99  | Premium Yearly   |

   > **Neden önekli:** Apple, abonelik Product ID'lerini uygulama başına
   > değil **hesap başına** tekil sayar ve bir kez kullanılan kimliği silinse
   > bile bir daha vermez. Öneksiz adlar önceki uygulamada harcandığı için
   > buradakiler `giftbox_` ile başlıyor. Grupta öneksiz oluşturulmuş bir
   > `premium_weekly` kaldıysa sil — "Prepare for Submission" durumunda
   > silinebilir; kod artık o adı hiçbir yerde kullanmıyor.

3. Her birine en az bir yerelleştirme (Türkçe ad + açıklama) ve fiyat gir.
   Fiyatı Türkiye vitrini için yukarıdaki değere sabitle; diğer ülkeleri
   Apple'ın önerdiği eşiklere bırakabilirsin.
4. Üçünün de durumu "Ready to Submit" olmalı.

> Uygulamadaki ekran fiyatı şimdilik koddan gösteriyor. Mağaza bağlandığında
> gösterilen fiyatın mağazadan okunması gerekecek (yerelleştirme ve vergiyi
> yalnızca mağaza bilir) — ürünler oluşup ilk gerçek sorgu çalışınca o geçişi
> yaparız.

## 3 · GiftCoin paketleri

Aynı yerde **In-App Purchases → Consumable** olarak dört ürün:

| Product ID           | Coin | Açılış | Fiyat (₺) |
|----------------------|------|--------|-----------|
| `giftbox_coins_150`  | 150  | 10     | 29,99     |
| `giftbox_coinss_300` | 300  | 20     | 54,99     |
| `giftbox_coins_600`  | 600  | 40     | 99,99     |
| `giftbox_coins_1500` | 1500 | 100    | 199,99    |

> **`giftbox_coinss_300`'deki çift s yazım hatası değildir, düzeltmeyin.**
> Temiz kimlik ASC'de oluşturulup yanlışlıkla silindi; Apple harcanan
> kimliği bir daha vermez. Kimlik kullanıcıya görünmez — tek zarar yolu,
> birinin "düzeltip" canlı ürünün bağlantısını koparmasıdır.
>
> Miktarlar bilerek 15'in (bir Keşfet açılışının) katı: paket sıfırda biter,
> dipte harcanamayan kırıntı kalmaz. Fiyat merdiveni açılış başına
> 3,00 → 2,75 → 2,50 → 2,00 ₺ — her büyük paket kesin olarak daha avantajlı.

Sunucu her ürünün kaç coin verdiğini kendi tablosundan okur
(`StoreProducts.CoinPacks`); mağazadaki ID'ler buradakiyle aynı olduğu sürece
miktarlar doğru iner. Bir testimiz iki tablonun uyumunu kilitliyor.

## 4 · Sunucu bildirimleri (kritik)

Yenileme, iptal ve iade uygulama kapalıyken olur; sunucu bunları Apple'ın
bildirimlerinden öğrenir. Bunu bağlamazsan abonelik ilk aydan sonra sessizce
"süresi doldu"ya düşer.

App Store Connect → uygulama → **App Information → App Store Server
Notifications**:

- **Version 2** seç.
- **Production Server URL** ve **Sandbox Server URL** — ikisine de aynı
  adres:

  ```
  https://backend-cti.dropgiftbox.com/api/v1/purchases/apple/notifications
  ```

- ✅ İki URL de girildi (2026-08-26).

**Arayüzde test düğmesi yok** — Apple onu App Store Server API'ye taşıdı ve o
API bir anahtar ister; bizim doğrulama mimarisi bilerek anahtarsız (imza
zinciri yetiyor). Bir düğme için anahtar üretmeye değmez.

Ucun kendisi zaten canlıda doğrulandı: adrese sahte ve boş payload atıldı,
ikisi de 401 aldı — yani yönlendirme, TLS ve işleyici çalışıyor; 401 aynı
zamanda Apple'ın "tekrar deneme" dediği koddur, sahte payload doğru şekilde
gömülüyor. Gerçek uçtan uca teyit, ilk sandbox satın almasıyla gelir: ürünler
oluştuğunda bir abonelik al, birkaç dakika içinde loglarda gerçek bildirim
görünür:

  ```
  ssh giftbox 'docker logs giftbox-api-1 --since 30m 2>&1 | grep "App Store"'
  ```

Uç nokta anonimdir ve bunun bilinçli olduğu koda yazılmıştır: Apple bizim
jetonumuzu taşımaz, kimlik payload'un kendi imzasıdır ve doğrulanmayan her
şey 401 alır.

## 5 · Sandbox test hesabı

**Users and Access → Sandbox → Test Accounts** → yeni bir test Apple ID'si
oluştur (gerçek e-posta gerekmez, `+` alias yeterli).

Cihazda: **Ayarlar → App Store → Sandbox Account** kısmına bu hesabı gir.
TestFlight derlemesi satın almaları otomatik olarak sandbox'a yönlendirir —
gerçek kart, gerçek para yok. Sandbox'ta süreler kısalır: 1 hafta ≈ 3 dakika,
1 ay ≈ 5 dakika, 1 yıl ≈ 1 saat; yani yenilemeyi ve bitişi bir öğleden sonra
test edebilirsin.

Uygulamadaki "Aboneliğin" ekranı sandbox aboneliğini `TestFlight (Sandbox)`
etiketiyle gösterir — hangi dünyada olduğun hep belli.

## 6 · Doğrulama listesi

Ürünler + sözleşme hazır olduktan sonra, TestFlight derlemesiyle:

1. Premium ekranı → plan seç → satın al → Apple'ın sandbox sayfası açılır →
   onayla → kutlama animasyonu → profil rozet kazanır.
2. `Aboneliğimi Yönet` → plan, yenileme tarihi ve sandbox etiketi görünür;
   "App Store'da Yönet" Apple'ın sayfasını açar.
3. GiftCoin ekranından paket al → bakiye sunucudan güncellenir; makbuz
   `giftcoin_entries` tablosuna `Purchase` satırı düşer.
4. Uygulamayı sil → kur → giriş yap → "Satın alımları geri yükle" →
   premium geri gelir, coin'ler **ikinci kez inmez** (defter aynı işlemi
   tanır).
5. Sandbox aboneliğinin bitmesini bekle (dakikalar) → sunucu bildirimi
   loglarda → premium düşer.

---

## Kodun tarafı (bilgi için — yapılacak bir şey yok)

- **Doğrulama:** sunucu, cihazın gönderdiği StoreKit 2 JWS'ini Apple'ın
  köküne sabitlenmiş zincirle doğrular. API anahtarı, paylaşılan sır yok;
  Apple'ın imzasını Apple'dan başkası üretemez.
- **Hak:** `IsPremium` yalnızca doğrulanmış işlemle açılır, süre + 16 saat
  tolerans bitince saatlik işçi kapatır. Elle verilmiş premium'a (test
  hesapları) işçi dokunmaz — abonelik satırı olmayan hesabı tanımaz.
- **Coin:** her Apple işlemi deftere tek satır düşer; aynı makbuz kaç kez
  gönderilirse gönderilsin bir kez öder.
- **Çakışma:** aynı Apple aboneliği ikinci bir Giftbox hesabında geri
  yüklenirse `PURCHASE_OWNED_ELSEWHERE` — ilk sahip kazanır.
