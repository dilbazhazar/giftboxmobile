# Giftbox — 2026 UX/UI + Sosyal Etkileşim + Medya Altyapısı

## Claude Code Uygulama ve Refactoring Talimatı

Bu doküman, mevcut Flutter Giftbox uygulamasını 2026 seviyesinde modern, premium, tutarlı ve üretime hazır bir sosyal deneyime dönüştürmek için hazırlanmıştır.

ÖNEMLİ:

* Önce mevcut projeyi tamamen analiz et.
* Mevcut ekranları, routing yapısını, state management yapısını, modelleri, servisleri, API katmanını ve veri modellerini incele.
* Mevcut çalışan özellikleri gereksiz yere bozma.
* Yeni özellikleri mevcut mimariye uygun şekilde entegre et.
* Aynı işi yapan yeni servis/model/state yapıları oluşturup projeyi gereksiz çoğaltma.
* Basit Flutter `SnackBar`, `showDialog`, `AlertDialog`, `showModalBottomSheet` mesajlarını kullanıcıya doğrudan feedback vermek amacıyla gelişigüzel kullanma.
* Uygulamanın kendi tasarım sistemine sahip olması gerekiyor.
* Tüm yeni ekranlar responsive olmalı.
* Küçük ekran, büyük telefon ve tablet boyutlarında kontrol et.
* Animasyonlar akıcı olmalı.
* Accessibility, loading, error, empty ve success state'leri unutulmamalı.
* UI sadece güzel görünmemeli; kullanıcı davranışları mantıklı ve tahmin edilebilir olmalı.

---

# 1. TASARIM FELSEFESİ

Giftbox'ın genel hissi:

* modern
* premium
* minimal
* sosyal
* güven veren
* harita merkezli
* görsel odaklı
* 2026 mobil uygulama standardında

Arayüzde gereksiz border, gereksiz gradient, gereksiz gölge ve gereksiz animasyon kullanılmayacak.

Mevcut Giftbox tasarım sistemini koru.

Açık tema için mevcut ana buton rengini:

`#8F2C2C`

olarak kullan.

Kırmızı tonu her yerde agresif şekilde kullanılmamalı.

Örneğin:

* primary action
* selected state
* önemli CTA
* progress highlight

için kullanılabilir.

Harita üzerindeki zaman progress'i için yeşil kullanılacak.

---

# 2. HARİTADAKİ GIFTBOX TASARIMI

Haritadaki her Giftbox:

* merkezinde Giftbox/avatar iconu
* iconun etrafında circular progress ring
* progress ring yeşil
* kalan süreyi temsil edecek

şeklinde tasarlanacak.

Örnek:

```text
       ███████
    ███       ███
   ██    👤     ██
   ██           ██
    ███       ███
       ███████
```

Bu klasik progress bar değil.

Circular countdown olacak.

## Progress mantığı

Giftbox'ın:

```text
createdAt
expiresAt
```

alanları üzerinden hesaplanmalı.

Formül:

```text
remaining = expiresAt - now
total = expiresAt - createdAt

progress = remaining / total
```

Progress:

* %100 → yeni oluşturulmuş
* %75 → uzun süre var
* %50 → yarısı geçmiş
* %25 → son bölüm
* %0 → süresi dolmuş

Circular progress gerçek zamanlı güncellenmeli.

Her saniye tüm harita widget ağacını rebuild etmekten kaçın.

Sadece gerekli marker widget'larını güncelle.

---

# 3. CIRCULAR PROGRESS DAVRANIŞI

Progress ring:

* yeşil
* smooth
* 1 px - 3 px arası cihaz yoğunluğuna göre ayarlanabilir
* background ring düşük opacity
* foreground ring canlı

olmalı.

Kalan süre azaldıkça:

```text
> %50      green
25-50      green / warning transition
< %25      daha dikkat çekici
```

olabilir.

Ancak alarm gibi yanıp sönen animasyon kullanma.

Kullanıcıyı rahatsız edecek sürekli pulsation kullanma.

Progress'ın sonuna yaklaşıldığında küçük ve kontrollü bir animation kullanılabilir.

---

# 4. KENDİ GIFTBOX'LARIMIZ

Kullanıcının kendi oluşturduğu Giftbox'lar da haritada görünecek.

Fakat burada başkasının Giftbox'ı ile aynı avatar kullanılmayacak.

Kendi Giftbox marker'ımız:

`currentUser.profileIcon`

kullanmalı.

Yani:

```text
Benim Giftbox
      ↓
Benim profil/avatar iconum
      ↓
Circular remaining-time progress
```

Başkalarının Giftbox'ları:

```text
Giftbox
  ↓
ilgili kullanıcı avatar/icon
  ↓
circular progress
```

şeklinde olacak.

Kendi Giftbox'ımızı kullanıcı haritada kolay ayırt edebilmeli.

Bunun için avatar etrafında çok hafif:

* selected ring
* küçük "you" indicator
* veya tasarıma uygun minimal badge

kullanılabilir.

Ancak marker üzerinde "SEN" gibi büyük text kullanma.

---

# 5. HARİTA MARKER PERFORMANSI

Çok sayıda Giftbox olduğunda:

* her marker ayrı timer çalıştırmamalı
* global countdown controller kullanılmalı
* marker'lar gereksiz rebuild olmamalı
* map zoom seviyesine göre marker detay seviyesi değişebilir

Örneğin:

Zoom düşükse:

```text
●
```

veya basit icon.

Zoom yüksekse:

```text
circular progress + avatar
```

gösterilebilir.

Bu özellikle performans için önemli.

---

# 6. BAŞKASININ GIFTBOX'INI AÇMA

Mevcut durumda Giftbox açıldığında aşağıda büyük siyah/boş bir alan oluşuyor.

BU KESİNLİKLE KALMAYACAK.

Giftbox detay deneyimi:

## Full-screen media-first experience

Kullanıcı Giftbox'a bastığında:

* mümkün olduğunca ekranı dolduran
* görseli merkeze alan
* premium
* immersive

bir deneyim açılmalı.

Boş siyah alan bırakma.

Görsel ekranın kullanılabilir alanını maksimum değerlendirmeli.

---

# 7. GIFTBOX GÖRSELİ

Giftbox içerisindeki görsel:

* aspect ratio korunarak
* crop edilmeden ilk açılışta mümkün olduğunca tamamı görünerek
* ekranı maksimum dolduracak şekilde

gösterilmeli.

Kullanıcı görsele bastığında:

## FULL SCREEN IMAGE VIEWER

açılmalı.

Bu viewer:

* tam ekran
* pinch-to-zoom
* double tap zoom
* pan
* swipe/back ile kapatma
* smooth hero-style transition

desteklemeli.

Görselin üstünde gereksiz UI bulunmamalı.

Örneğin:

```text
←                              ⋮


             IMAGE


```

gibi minimal bir deneyim.

---

# 8. GIFTBOX DETAIL UI

Giftbox detayının altında:

* kullanıcı avatarı
* kullanıcı adı
* Giftbox mesajı/açıklaması
* zaman bilgisi
* Mesaj At
* Arkadaş Ekle

olmalı.

Örnek hiyerarşi:

```text
┌──────────────────────────────┐
│                              │
│            IMAGE             │
│                              │
│                              │
└──────────────────────────────┘

  👤  Kullanıcı Adı

  Giftbox mesajı...

  ⏱  2 saat 14 dakika kaldı

 ┌──────────────────────────┐
 │       Mesaj At           │
 └──────────────────────────┘

 ┌──────────────────────────┐
 │       Arkadaş Ekle       │
 └──────────────────────────┘
```

Ancak tasarım bu kadar kutulu ve kaba olmak zorunda değil.

Mevcut tasarım sistemine göre daha premium bir kompozisyon oluştur.

---

# 9. KENDİ UI/UX FEEDBACK SİSTEMİ

Flutter'ın default:

```dart
SnackBar
showDialog()
AlertDialog
```

gibi sistem feedback'lerini kullanıcı deneyiminin ana yöntemi olarak kullanma.

Giftbox'ın kendi:

## AppFeedback / Toast / Banner

component sistemi oluşturulmalı.

Örnek:

```text
┌─────────────────────────────────────┐
│ ✓  Arkadaşlık isteği gönderildi    │
└─────────────────────────────────────┘
```

Bu component:

* animated
* rounded
* blur/elevation gerektiğinde
* tema uyumlu
* icon + title
* gerektiğinde description
* auto dismiss
* accessibility destekli

olmalı.

Başarılı işlemler:

* arkadaşlık isteği gönderildi
* mesaj isteği gönderildi
* medya yüklendi
* Giftbox oluşturuldu
* Giftbox silindi

gibi durumlarda kullanılmalı.

Hata durumlarında da aynı tasarım sistemi kullanılmalı.

---

# 10. ARKADAŞLIK İSTEĞİ

Giftbox detayında:

`Arkadaş Ekle`

butonuna basıldığında arkadaşlık isteği gönder.

Başlangıç:

```text
+  Arkadaş Ekle
```

İstek gönderildikten sonra:

```text
◷  İstek Gönderildi
```

veya uygun bir `time/hourglass/pending` iconu kullan.

KESİNLİKLE:

```text
user icon + 
```

kullanma.

Buradaki amaç:

"+" = add

yerine

"time/pending" = request pending

anlamının verilmesi.

State'ler açıkça tanımlanmalı:

```text
not_friend
request_sending
request_pending
friends
request_received
blocked
```

Her state'in ayrı UI'ı olmalı.

---

# 11. ARKADAŞLIK İSTEĞİ DURUM MAKİNESİ

Backend'de mümkünse aşağıdaki mantık uygulanmalı:

```text
NONE
OUTGOING_PENDING
INCOMING_PENDING
ACCEPTED
DECLINED
BLOCKED
```

Aynı kullanıcıya ikinci kez friendship request gönderilememeli.

Race condition önlenmeli.

Örneğin iki cihazdan aynı anda request atılırsa duplicate friendship oluşmamalı.

Backend database constraint kullanılmalı.

---

# 12. MESAJLAŞMA İZİNLERİ

Ayarlar içinde:

# Mesaj Alma İstekleri

adında yeni bir ayar oluştur.

Seçenekler:

```text
Herkes
Direkt Mesajlar Kutusuna

Sadece Arkadaşlar
Arkadaşlar Direkt Mesajlar Kutusuna,
Diğerleri İstek Kutuma

```

Burada kullanıcının istediği davranış:

## Herkes

Herkes doğrudan mesaj gönderebilir.

```text
sender
   ↓
receiver inbox
```

## Sadece Arkadaşlar

Arkadaş:

```text
sender
   ↓
Direct Messages
```

Arkadaş olmayan:

```text
sender
   ↓
Message Requests
```

---

# 13. MESAJ GÖNDERMEDE BACKEND PERMISSION CHECK

BU SADECE UI'DA KONTROL EDİLMEYECEK.

Mesaj gönderme API'sinde backend kesinlikle recipient ayarını kontrol etmeli.

Örneğin:

```text
POST /messages/request
```

geldiğinde:

```text
recipient.messageRequestPolicy
```

kontrol edilmeli.

Ayrıca:

```text
Are users friends?
Is sender blocked?
Is receiver blocked?
Does receiver allow messages?
Is there already an existing conversation?
```

kontrol edilmeli.

Frontend'e güvenme.

---

# 14. MESAJ DURUMLARI

Mesaj sisteminde:

```text
DIRECT
REQUEST
REQUEST_ACCEPTED
REQUEST_DECLINED
BLOCKED
```

gibi mantıksal durumlar oluştur.

Bir kullanıcıya ilk defa mesaj atılıyorsa ve mesaj request gerektiriyorsa:

```text
Message Request
```

oluştur.

Kullanıcı kabul ederse normal conversation'a dönüşsün.

---

# 15. MESAJ İSTEKLERİ EKRANI

Inbox içinde:

```text
Direct
Requests
```

ayrımı yapılmalı.

Requests ekranında:

```text
👤 Avatar
Username

"Merhaba..."

[ Kabul Et ]   [ Sil ]
```

olabilir.

Ayrıca:

* block
* report

aksiyonları da düşünülmeli.

---

# 16. PROFİL FOTOĞRAFI DÜZENLEME

Profil düzenleme:

AYARLAR → PROFİL → AVATAR DEĞİŞTİR

şeklinde olmayacak.

Kullanıcı profil sayfasına geldiğinde avatarına:

## LONG PRESS

yapacak.

Long press sonucunda kendi tasarım sistemimizle küçük bir action menu açılacak:

```text
Avatar

[Düzenle]
[Sil]
```

Default Flutter popup kullanma.

Kendi component'imiz olacak.

---

# 17. AVATAR EDITOR

`Düzenle` seçildiğinde:

1. Galeri aç
2. Kullanıcı fotoğraf seçsin
3. Crop editor aç
4. Crop alanı CIRCLE olsun
5. Kullanıcı fotoğrafı:

   * zoom
   * pan
   * scale
     ile ayarlayabilsin
6. Preview göster
7. Kaydet

Önemli:

Kullanıcı hangi fotoğrafı seçerse seçsin final avatar:

```text
CIRCLE
```

olmalı.

---

# 18. AVATAR CROP UX

Instagram benzeri basit ve sezgisel bir crop deneyimi oluştur.

Editor:

```text
┌─────────────────────────────┐
│                             │
│         PHOTO               │
│       ┌─────────┐           │
│       │         │           │
│       │ CIRCLE  │           │
│       │  CROP   │           │
│       │         │           │
│       └─────────┘           │
│                             │
│ Zoom                         │
│ ───────●────────             │
│                             │
│        İptal    Kaydet       │
└─────────────────────────────┘
```

Ama mümkün olduğunca immersive tasarla.

Crop editor full-screen olabilir.

---

# 19. AVATAR SİLME

Long press → Sil.

Silme işleminde:

Kullanıcıya kendi UI feedback sistemimiz üzerinden confirmation göster.

Örneğin:

```text
Profil fotoğrafını kaldırmak istiyor musun?

Bu işlem geri alınabilir.

[Vazgeç] [Kaldır]
```

Silme işlemi gerçekten avatar dosyasını Cloudflare'dan silmeli veya orphan media cleanup sistemine göndermeli.

---

# 20. PROFİL MEDYALARI

Kullanıcı sadece profil avatarına sahip değil.

Yüklediği diğer medyalar da olabilir.

Media modelini şu şekilde düşün:

```text
Media
 ├── id
 ├── ownerId
 ├── cloudflareImageId
 ├── type
 ├── visibility
 ├── width
 ├── height
 ├── createdAt
 └── deletedAt
```

Gelecekte:

* profile photo
* Giftbox image
* profile gallery
* message attachment

aynı media altyapısını kullanabilsin.

Her özellik için ayrı upload sistemi yazma.

---

# 21. CLOUDFLARE MEDIA MİMARİSİ

Kullanıcı medyalarını Cloudflare üzerinde tut.

Tercih edilen mimari:

```text
Flutter
   │
   │ authenticated API request
   ▼
Backend
   │
   │ create one-time upload URL
   ▼
Cloudflare Images
   │
   │ upload URL
   ▼
Flutter
   │
   │ direct upload
   ▼
Cloudflare Images
```

API Token kesinlikle Flutter uygulamasına gömülmeyecek.

Cloudflare token:

```text
BACKEND ONLY
```

olacak.

Cloudflare'ın Direct Creator Upload özelliği kullanıcıya tek kullanımlık upload URL verebiliyor ve API token'ın client'a açılmasını önlüyor.

---

# 22. UPLOAD AKIŞI

Backend:

```text
POST /media/upload-url
```

alacak.

Request:

```json
{
  "type": "avatar"
}
```

Backend Cloudflare Images API üzerinden:

```text
direct_upload
```

oluşturacak.

Flutter'a:

```json
{
  "mediaId": "...",
  "uploadUrl": "..."
}
```

dönecek.

Flutter resmi doğrudan Cloudflare'a upload edecek.

Sonra backend:

```text
POST /media/complete
```

ile upload'ın tamamlandığını doğrulayacak.

Media database'e:

```text
cloudflareImageId
ownerId
type
```

kaydedilecek.

---

# 23. CLOUDFLARE IMAGE VARIANT'LARI

Her kullanım için orijinal görseli göndermeyin.

Variant sistemi oluştur.

Örneğin:

```text
avatar_sm
avatar_md
avatar_lg

giftbox_thumb
giftbox_card
giftbox_full

gallery_thumb
gallery_full
```

gibi.

Cloudflare Images predefined variants ile farklı kullanım senaryolarına göre resize/fit tanımlanabiliyor.

Örneğin:

```text
avatar_sm
100x100

avatar_md
256x256

avatar_lg
512x512

giftbox_thumb
400x400

giftbox_full
1600x1600
```

gibi.

Ancak gerçek boyutları uygulamadaki cihaz ve kullanım senaryolarını analiz ederek belirle.

---

# 24. GÖRSEL FORMAT

Cloudflare'ın otomatik format optimizasyonundan yararlan.

PNG/JPEG gibi yüklenen görseller desteklenen client'larda AVIF/WebP gibi daha verimli formatlara dönüştürülebiliyor.

Flutter tarafında URL'leri elle farklı formatlara bölme.

Cloudflare'ın content negotiation sisteminden yararlan.

---

# 25. PRIVATE MEDIA

Aşağıdaki içerikler public olmamalı:

* private profile media
* private message attachment
* gerektiğinde private Giftbox
* kullanıcıya özel içerikler

Bunlar için:

```text
requireSignedURLs=true
```

ve backend üzerinden kısa ömürlü signed URL kullanılmalı.

Cloudflare Images signed URL sistemi private görsellerin token olmadan erişilmesini engelleyebiliyor. Signed URL token'ları server-side üretilmeli.

Flutter'a:

```text
Cloudflare API token
```

KESİNLİKLE verilmemeli.

---

# 26. CLOUDFLARE IMAGES VS R2

Projeyi analiz ettikten sonra iki mimariyi karşılaştır:

## Seçenek A

Cloudflare Images:

```text
Upload
Storage
Optimization
Delivery
```

Avantaj:

* daha basit
* kullanıcı medya sistemi için hızlı
* hazır image delivery
* variants

## Seçenek B

R2 + Images Transformations:

```text
Flutter
 ↓
Backend
 ↓
R2
 ↓
Cloudflare Images Transformations
 ↓
CDN
```

Bu seçenek daha fazla kontrol ve bucket-level lifecycle yönetimi sağlayabilir. Cloudflare'ın kendi dokümantasyonu da R2 + Images yaklaşımını özel/custom media pipeline ve daha ayrıntılı storage kontrolü isteyen uygulamalar için öneriyor.

İlk MVP için:

**Cloudflare Images**

kullan.

Media hacmi büyürse:

**R2 + Images Transformations**

mimarisine geçişi kolaylaştıracak abstraction oluştur.

---

# 27. MEDIA SERVICE ABSTRACTION

Flutter'da:

```dart
abstract class MediaService {
  Future<MediaUploadSession> createUploadSession(...);
  Future<Media> upload(...);
  Future<void> delete(...);
  Future<String> getUrl(...);
}
```

benzeri abstraction oluştur.

Cloudflare implementation:

```text
CloudflareMediaService
```

olsun.

Böylece ileride storage sağlayıcısı değişirse tüm uygulama kırılmasın.

---

# 28. MEDIA SECURITY

Upload sırasında backend:

* MIME type
* file extension
* file size
* user permission
* rate limit

kontrol etmeli.

Örneğin:

```text
avatar max size
Giftbox max size
message attachment max size
```

ayrı tanımlanmalı.

Client'ın:

```text
image/jpeg
```

demesine güvenme.

Dosyanın gerçek tipini backend/storage pipeline doğrulamalı.

---

# 29. IMAGE METADATA

Kullanıcının yüklediği fotoğraflarda EXIF/GPS gibi metadata bulunabilir.

Gereksiz EXIF metadata'yı temizleme stratejisi oluştur.

Özellikle kullanıcı fotoğrafının GPS bilgisini başka kullanıcıya açığa çıkarma.

Cloudflare Images transformations metadata davranışını kontrol edebiliyor; Content Credentials/C2PA korunması gerektiğinde de ayrıca yapılandırılabiliyor.

---

# 30. IMAGE DELETE

Kullanıcı avatarını değiştirdiğinde:

Eski image'ı hemen silmek yerine:

```text
new upload
 ↓
database update
 ↓
new avatar confirmed
 ↓
old media cleanup
```

şeklinde ilerle.

Upload başarısız olursa eski avatar kaybolmamalı.

---

# 31. OPTIMISTIC UI

Arkadaş ekleme gibi işlemlerde mümkün olduğunda optimistic UI kullanılabilir.

Örneğin:

```text
Arkadaş Ekle
    ↓
loading
    ↓
İstek Gönderildi
```

Ancak backend hata dönerse state geri alınmalı.

Kullanıcıya:

```text
İstek gönderilemedi.
Tekrar deneyebilirsin.
```

gibi kendi feedback component'imiz gösterilmeli.

---

# 32. NETWORK STATES

Tüm yeni ekranlarda:

```text
loading
success
empty
error
offline
retry
```

durumlarını tasarla.

Örneğin Giftbox image yüklenirken:

```text
image skeleton
```

kullan.

Büyük spinner kullanarak bütün ekranı kilitleme.

---

# 33. GIFTBOX SÜRESİ BİTTİĞİNDE

Giftbox expiration:

```text
expiresAt <= now
```

olduğunda marker:

* haritadan kaldırılmalı
* veya tasarım gerektiriyorsa disabled state'e geçmeli.

Backend de expired Giftbox'ları döndürmemeli.

Sadece client-side hide yeterli değil.

---

# 34. ZAMAN GÖSTERİMİ

Kullanıcıya:

```text
2 saat 14 dakika kaldı
```

gibi insan tarafından kolay okunabilir değerler göster.

Çok uzun sürelerde:

```text
2 gün kaldı
```

Son saatlerde:

```text
48 dakika kaldı
```

Son dakikalarda:

```text
7 dakika kaldı
```

gibi.

`00:00:31` gibi teknik countdown'u ana UI'da kullanma.

---

# 35. ACCESSIBILITY

Tüm icon-only button'lara semantic label ekle.

Örneğin:

```text
Avatarı düzenle
Arkadaşlık isteği gönder
Görseli tam ekran aç
Giftbox'ı kapat
```

Touch target'ları yeterince büyük tut.

Küçük iconların etrafında yeterli hit area bırak.

---

# 36. GESTURE ÇAKIŞMALARI

Şunları test et:

* map pan
* map zoom
* marker tap
* Giftbox detail swipe
* image pinch
* image double tap
* avatar long press

Bir gesture diğerini yanlışlıkla tetiklememeli.

Özellikle:

```text
avatar long press
```

ile:

```text
avatar tap
```

ayrıştırılmalı.

---

# 37. FULL-SCREEN MEDIA

Media görüntüleme Apple'ın önerdiği şekilde gerektiğinde full-screen modal deneyim olabilir; ancak modal sadece gerçekten odaklanma sağladığı durumda kullanılmalı. Giftbox görselinin tam ekran açılması burada uygun bir kullanım.

Viewer:

```text
Hero transition
Pinch
Double tap
Pan
Dismiss
```

desteklemeli.

---

# 38. UI FEEDBACK COMPONENT SİSTEMİ

Tek bir global component oluştur:

```text
AppFeedback
```

Variants:

```text
success
error
warning
info
```

Örneğin:

```dart
AppFeedback.success(
  title: 'Arkadaşlık isteği gönderildi',
);
```

Bu component:

* theme aware
* animation
* safe area aware
* multiple message queue
* dismissible
* duration configurable

olmalı.

Aynı anda 5 tane toast üst üste çıkmasın.

Queue sistemi oluştur.

---

# 39. DESIGN SYSTEM

Yeni component'ler:

```text
AppButton
AppIconButton
AppAvatar
AppCircularProgress
AppFeedback
AppActionSheet
AppMediaViewer
AppImage
AppSkeleton
AppEmptyState
AppErrorState
AppBottomActionBar
```

gibi reusable component'lere ayrılmalı.

Her ekran kendi özel widget'larını oluşturup aynı UI kodunu tekrar etmemeli.

---

# 40. APP IMAGE COMPONENT

Cloudflare image URL'lerini doğrudan her yerde string olarak kullanma.

Örneğin:

```dart
AppImage(
  media: user.avatar,
  variant: MediaVariant.avatarMedium,
)
```

gibi abstraction oluştur.

Böylece:

```text
avatarSmall
avatarMedium
avatarLarge
giftboxThumbnail
giftboxFull
```

otomatik yönetilebilir.

---

# 41. PROFILE EXPERIENCE

Profil sayfasını sosyal profil gibi düşün.

Üst bölüm:

```text
Avatar
Username
Bio
Stats
```

Avatar'a long press:

```text
Düzenle
Sil
```

kullanıcının kendi profili ise çıkar.

Başkasının profili ise çıkmaz.

---

# 42. BAŞKASININ PROFİLİ

Başkasının profilinde:

```text
Arkadaş Ekle
Mesaj
```

gibi action'lar gösterilebilir.

Ancak Mesaj butonunun davranışı:

```text
messageRequestPolicy
```

sonucuna göre backend tarafından belirlenmeli.

---

# 43. BLOCK / REPORT

Sosyal uygulamada mutlaka düşün:

* block
* report user
* report Giftbox
* report image
* inappropriate content

Bunları MVP'de tamamen geliştiremiyorsan en azından veri modelini gelecekte eklenebilir şekilde tasarla.

Özellikle Giftbox public olduğu için report mekanizması önemli.

---

# 44. RATE LIMIT

Aşağıdaki endpoint'ler abuse'a açık:

```text
friend request
message request
Giftbox create
media upload
profile update
```

Backend rate limit uygulamalı.

Örneğin aynı kullanıcıya sürekli arkadaşlık isteği atılmasını engelle.

Aynı şekilde sürekli message request spam'lenmesini engelle.

---

# 45. DATABASE MODEL ÖNERİSİ

Mevcut modelleri analiz et ve gerekirse aşağıdaki konseptlere uyarlayacak şekilde migration oluştur:

```text
users
friendships
friend_requests
message_preferences
conversations
messages
message_requests
media
giftboxes
reports
blocks
```

Özellikle:

```text
message_preferences.user_id
message_preferences.policy
```

olmalı.

Policy enum:

```text
EVERYONE
FRIENDS_ONLY
```

---

# 46. GIFTBOX MODEL

Giftbox modelinde en az:

```text
id
ownerId
latitude
longitude
mediaId
message
createdAt
expiresAt
status
```

bulunsun.

Status:

```text
ACTIVE
EXPIRED
DELETED
```

gibi.

---

# 47. HARİTA API

Harita API'si sadece ihtiyaç duyulan Giftbox'ları getirmeli.

Örneğin:

```text
GET /giftboxes?lat=...&lng=...&radius=...
```

veya bounding box.

Tüm dünyanın Giftbox'larını tek seferde çekme.

Map move olduğunda debounce kullan.

---

# 48. PRIVACY

Kullanıcının konumu ile Giftbox konumu aynı şey değildir.

Giftbox oluştururken kullanılan koordinatı kullanıcı profilindeki gerçek konumdan ayrı değerlendir.

Kullanıcının hassas konumunu başka kullanıcıya gereksiz şekilde gösterme.

---

# 49. PERF TEST

En az:

```text
10 Giftbox
50 Giftbox
100 Giftbox
500 Giftbox
```

senaryolarını test et.

Circular timer performansını ölç.

Harita FPS düşüşünü kontrol et.

Flutter DevTools ile rebuild ve frame rendering analiz et.

---

# 50. CLAUDE'DAN BEKLENEN ÇALIŞMA ŞEKLİ

İlk aşamada kod yazmaya başlama.

Önce:

```text
1. Project architecture analysis
2. Existing screen analysis
3. Existing state management
4. Existing API layer
5. Existing models
6. Existing theme
7. Existing map implementation
8. Existing Giftbox detail
9. Existing profile
10. Existing media handling
```

raporunu çıkar.

Ardından:

```text
Architecture changes
Database changes
API changes
Flutter changes
Cloudflare changes
```

olarak plan çıkar.

Sonra implement et.

---

# 51. CLOUDFARE IMPLEMENTATION PLAN

Cloudflare entegrasyonunda şu akışı uygula:

```text
Flutter
   │
   │ JWT authenticated
   ▼
Backend
   │
   │ Cloudflare API Token
   ▼
Cloudflare Images
```

Flutter:

```text
Cloudflare token görmemeli.
```

Backend:

```text
CF_ACCOUNT_ID
CF_IMAGES_API_TOKEN
CF_ACCOUNT_HASH
```

gibi değerleri environment secret olarak tutmalı.

Örneğin:

```text
.env
```

içinde backend'de.

Git repository'ye commit edilmemeli.

---

# 52. DIRECT UPLOAD

Avatar upload:

```text
Flutter
 ↓
POST /media/upload-session
 ↓
Backend
 ↓
Cloudflare Direct Creator Upload
 ↓
uploadURL
 ↓
Flutter
 ↓
Cloudflare
```

Direct Creator Upload URL'leri kullanılmayan durumda sınırlı süre geçerli olacak şekilde oluşturulabiliyor. Cloudflare dokümantasyonunda varsayılan sürenin 30 dakika olduğu ve expiry'nin backend tarafından ayarlanabildiği belirtiliyor.

---

# 53. CLOUDFLARE IMAGE DELIVERY

Database'e full URL yerine:

```text
cloudflareImageId
```

saklamayı tercih et.

Örneğin:

```text
media.cloudflareImageId
```

ve uygulama:

```text
CloudflareImageUrlBuilder
```

ile variant URL oluşturabilsin.

Bu sayede ileride domain veya variant değişirse database migration gerekmez.

Cloudflare'ın hosted image delivery yapısında image ID + variant üzerinden teslimat yapılabiliyor.

---

# 54. MEDIA URL BUILDER

Örneğin konsept:

```dart
CloudflareImageUrlBuilder.url(
  imageId,
  variant: CloudflareVariant.avatarMedium,
);
```

oluştur.

Ancak bunu mevcut backend mimarisine göre düzenle.

---

# 55. PRIVATE IMAGE URL

Private media için:

```text
Flutter
 ↓
Backend
 ↓
permission check
 ↓
signed URL
 ↓
Flutter
```

uygula.

Signed URL client'ta oluşturulmamalı.

---

# 56. CLOUDflare CACHE

Cloudflare Images/Transformations'ın CDN/cache avantajlarından yararlan.

Ancak kullanıcı avatar değiştirdiğinde eski avatarın cache'te kalması problemine karşı:

* yeni image ID kullan
* URL'de image ID değişsin
* eski image cleanup yap

Böylece cache invalidation ihtiyacı minimuma iner.

---

# 57. MEDYA BOYUTU

Upload öncesi Flutter'da:

* image dimension oku
* gerekirse client-side compression yap
* crop edilmiş avatarı upload et

Ancak güvenlik açısından backend/storage tarafındaki validation yine yapılmalı.

Avatar için mümkünse crop edilmiş kare image gönder.

---

# 58. AVATAR UPLOAD OPTIMIZATION

Avatar crop tamamlandıktan sonra:

```text
original photo
      ↓
circle crop
      ↓
square output
      ↓
compression
      ↓
Cloudflare
```

olabilir.

Database'e yalnızca final media referansı koy.

Orijinal fotoğrafı saklamak zorunda değilsen saklama.

Bu hem storage hem privacy açısından daha iyi.

---

# 59. FUTURE-PROOF MEDIA

İleride:

```text
video
GIF
multiple photos
message attachments
profile gallery
```

eklenebilecek şekilde:

```text
MediaType
```

enum oluştur.

Ama şu an video desteği yoksa video UI geliştirme.

---

# 60. EMPTY STATES

Örneğin Message Requests boşsa:

```text
Henüz mesaj isteğin yok.

Seni tanımayan kullanıcıların
mesajları burada görünecek.
```

gibi açıklayıcı empty state.

Sadece:

```text
No data
```

gösterme.

---

# 61. UX MICROINTERACTIONS

Kullanıcı:

* arkadaş eklediğinde
* request gönderdiğinde
* Giftbox açtığında
* görseli full screen yaptığında
* avatar değiştirdiğinde

küçük ama anlamlı feedback almalı.

Ancak her butona animation ekleme.

Animation:

```text
purposeful
short
smooth
non-blocking
```

olmalı.

---

# 62. HAPTIC

Desteklenen cihazlarda:

* friend request
* avatar save
* long press activation
* image viewer dismiss

gibi kritik interaction'larda hafif haptic feedback değerlendir.

Ancak sürekli haptic kullanma.

---

# 63. DARK MODE

Mevcut dark theme varsa yeni component'lerin tamamı dark mode uyumlu olmalı.

Özellikle:

* feedback
* action sheet
* image viewer
* profile editor
* message request
* map marker

kontrol edilmeli.

---

# 64. TEST

En azından aşağıdaki testleri oluştur:

### Friend Request

```text
user A → user B
user B accepts
user A sees friends
```

### Duplicate

```text
A → B
A → B
```

ikinci request engellenmeli.

### Message Permission

```text
EVERYONE
FRIENDS_ONLY
```

iki ayrı senaryo test edilmeli.

### Block

```text
A blocks B
B cannot message A
B cannot friend request A
```

### Giftbox

```text
create
display
open
expire
remove
```

### Avatar

```text
select
crop
upload
save
replace
delete
```

### Cloudflare

```text
upload success
upload fail
network interruption
expired upload URL
delete
```

---

# 65. ERROR HANDLING

Cloudflare upload başarısızsa:

```text
Fotoğraf yüklenemedi.
Bağlantını kontrol edip tekrar deneyebilirsin.
```

gibi kendi UI feedback sistemimiz.

Backend error:

```text
Media upload failed
```

gibi teknik mesajı kullanıcıya gösterme.

Loglarda teknik detay tutulabilir.

---

# 66. LOGGING

Backend'de:

```text
media_upload_started
media_upload_completed
media_upload_failed
friend_request_created
friend_request_failed
message_request_created
message_request_blocked
```

gibi event'ler loglanabilir.

Ancak kişisel medya içeriğini loglama.

---

# 67. ANALYTICS

İleride ölçebilmek için event abstraction oluştur.

Örneğin:

```text
giftbox_opened
giftbox_image_opened_fullscreen
friend_request_sent
message_request_sent
avatar_edit_started
avatar_updated
```

Ancak kullanıcı gizliliğini ihlal edecek şekilde kişisel mesaj içeriğini analytics'e gönderme.

---

# 68. SON KONTROL

Implementasyon tamamlandıktan sonra:

```text
flutter analyze
flutter test
```

çalıştır.

Ardından mümkünse:

```text
flutter build apk
```

ile release build kontrolü yap.

Compile error bırakma.

---

# 69. CLAUDE ÇIKTI FORMATI

Her aşamadan sonra bana:

```text
## Completed

- ...
- ...

## Changed Files

- ...
- ...

## Backend Changes

- ...

## Database Changes

- ...

## Cloudflare Changes

- ...

## Remaining

- ...

## Risks

- ...
```

formatında rapor ver.

Kod yazdım demek yerine gerçekten dosyaları değiştir.

---

# 70. ÖNEMLİ TASARIM KARARI

Benim tarif ettiğim özellikleri birebir mekanik şekilde uygulamakla yetinme.

Bir UX problemi görürsen düzelt.

Örneğin:

* kullanıcı bir butona bastığında ne olacağını anlamıyorsa
* bir gesture başka gesture ile çakışıyorsa
* bilgi hiyerarşisi yanlışsa
* erişilebilirlik problemi varsa
* loading sırasında ekran donuyorsa
* backend state ile UI state uyuşmuyorsa
* güvenlik açığı oluşuyorsa

bunları kendin tespit et.

Ancak davranışı değiştiren önemli bir karar gerekiyorsa önce bana bildir.

---

# 71. SON HEDEF

Sonuç:

Giftbox;

```text
Map
 +
Giftbox
 +
Social Profile
 +
Friendship
 +
Message Requests
 +
Direct Messages
 +
Media
 +
Cloudflare
```

ekosisteminin birleştiği modern bir sosyal uygulama gibi hissettirmeli.

Özellikle:

**Harita → Giftbox → Profil → Arkadaş → Mesaj**

akışı doğal ve kesintisiz olmalı.

Kullanıcı uygulamanın teknik altyapısını hissetmemeli.

UI:

```text
modern
clean
premium
fast
social
immersive
```

olmalı.

Bütün bunları mevcut Flutter projesini analiz ederek uygula.

Önce mevcut mimariyi analiz et.

Sonra uygulanabilir teknik planı çıkar.

Ardından implementasyona geç.
