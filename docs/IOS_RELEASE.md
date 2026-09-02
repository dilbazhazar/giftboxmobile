# iOS yayın rehberi — Mac olmadan TestFlight

Geliştirme makinesi Windows. Buna rağmen imzalı bir iOS derlemesi üretip
TestFlight'a yüklemek mümkün: **Codemagic**, App Store Connect API anahtarıyla
dağıtım sertifikasını ve provisioning profile'ı Apple portalında **kendisi
oluşturuyor** (`app-store-connect fetch-signing-files --create`). Xcode'a,
`.p12` dışa aktarmaya, "Mac'te bir kez açalım" adımına gerek yok.

Depoda hiçbir imza materyali yok ve olmayacak: `.p8`, `.p12`,
`.mobileprovision`, `ExportOptions.plist` `.gitignore`'da. Değerler yalnızca
Codemagic ortam değişkenlerinde durur.

`test/core/ios_release_config_test.dart` bunların hepsini Windows'tan doğrular:
bundle id tutarlı mı, Info.plist'te gereken anahtarlar var mı, izin metinleri
gerçek cümle mi, gitignore imza materyalini engelliyor mu, iş akışı testleri
yayından **önce** çalıştırıyor mu. Bir Mac'e ihtiyaç duymadan yakalanabilecek
hataların tamamı orada.

---

## 1. Apple portalında bir kereye mahsus kurulum

### developer.apple.com → Certificates, Identifiers & Profiles → Identifiers

1. **App ID** oluştur.
   - Bundle ID: **`com.dropgiftbox`** — birebir bu. Harf farkı ilk imzalama
     hatasının bir numaralı sebebidir.
   - **Yetenek: "Sign In with Apple" işaretli olmalı.** Bu adımı atlamak
     sessiz bir hataya yol açar: Codemagic profili üretir, derleme geçer,
     ama düğmeye basınca sheet hiç açılmaz. Depodaki
     `ios/Runner/Runner.entitlements` yetkiyi istiyor; App ID vermiyorsa
     profil onu taşımaz.
   - Diğerleri gerekmiyor: push, associated domains, IAP kullanılmıyor.
     *(Push eklendiğinde aynı şey geçerli — App ID'de aç, profili yeniden
     ürettir.)*
2. Sağ üstteki **Team ID**'yi (10 karakter) not al. Codemagic'te
   `appstore_credentials` grubuna `DEVELOPMENT_TEAM` olarak girecek; depoya
   asla. Sır değil — imzalı her uygulamanın içinde okunabilir hâlde durur —
   ama hesaba ait bir kimliktir ve depoda işi yoktur.

> **Minimum iOS 15.0** (`ios/Podfile`). Cihaz kaybı yok.

### appstoreconnect.apple.com

3. **Users and Access** → üstteki **Integrations** sekmesi → sol menüden
   **App Store Connect API** → **Team Keys** → **+**
   - Erişim: **App Manager**
   - `.p8` dosyası **yalnızca bir kez** indirilebilir.
   - **Issuer ID**, anahtar listesinin **üstünde** duran uzun UUID'dir
     (`69a6de70-...` gibi), yanında kopyalama düğmesiyle. Anahtara değil
     **takıma** aittir: kaç anahtar üretirsen üret aynı kalır. En az bir
     anahtar oluşturulmadan görünmez.
   - **Key ID**, tablodaki satırın kendi 10 karakterlik kimliği — indirdiğin
     dosyanın adında da yazar: `AuthKey_XXXXXXXXXX.p8`.
   - Anahtara Apple tarafında verdiğin **isim serbesttir** ve hiçbir yere
     bağlanmaz; sadece bu tabloda insanların okuması için durur. Codemagic
     onu hiç görmez (§2, adım 8'deki isimle karıştırma).
4. **Apps → + → New App**: iOS, isim, birincil dil, bundle ID
   `com.dropgiftbox`, **SKU: `com.dropgiftbox`**. Oluşunca **Apple ID**
   (sayısal) numarasını not al.

   > SKU yalnızca senin görebildiğin bir iç kimliktir — mağazada, uygulamada,
   > faturada hiçbir yerde görünmez. Apple'ın tek şartı harf/rakam olması ve
   > tire, alt çizgi veya nokta ile **başlamaması**. Bundle ID ile aynı yazmak
   > en yaygın seçim: bir gün iki uygulaman olduğunda hangisinin hangisi
   > olduğunu düşünmen gerekmez. **Sonradan değiştirilemez.**
5. **App Information → Content Rights → "Yes, it contains, shows, or accesses
   third-party content, and I have the necessary rights"**.

   İki sebepten "Evet": haritayı **Google** çiziyor (Maps Platform lisansı
   altında, anahtarla kullanım hakkın var) ve gösterilen fotoğrafların tamamı
   **kullanıcılara** ait. İkisi de senin olmayan içerik.

   Bu cevap bir taahhüt: kullanıcı içeriğini barındırma ve gösterme hakkını
   **Kullanım Koşulları'nda** kullanıcıdan almış olman gerekir. Şu an
   karşılama ekranında "Kullanım Koşulları ve Gizlilik Politikası'nı kabul
   etmiş olursun" yazıyor ama **hiçbir yere link vermiyor** — inceleme öncesi
   ikisinin de yayında ve uygulamadan tıklanabilir olması gerekiyor
   (§6, Guideline 1.2).
6. **Age Rating**: kullanıcı üretimi içerik ve konum paylaşımı var; anketi
   dürüst doldur, 12+ ya da 17+ bekle.
7. **TestFlight → Internal Testing**: `Internal` grubu oluştur, kendini ekle.
   İç testçiler Beta App Review'a takılmaz — ilk derlemenin dakikalar içinde
   kurulabilmesini sağlayan şey budur.

---

## 2. Codemagic kurulumu

8. **Team/User settings → Integrations → Developer Portal → Manage keys →
   Add key**: Issuer ID + Key ID + `.p8` dosyası, adı **`giftbox_asc_key`**
   *(iş akışı bu adı arıyor — birebir)*.

   > **Bu isim Apple'daki isimle aynı olmak zorunda değil.** İki ayrı isim
   > var ve ikisi birbirini tanımıyor: Apple'daki (`giftbox` gibi) sadece o
   > tabloda okunacak bir etiket, Codemagic'teki ise `codemagic.yaml`'ın
   > aradığı kimlik. `yaml` `giftbox_asc_key` diyorsa Codemagic'e o yazılır;
   > Apple tarafında ne yazdığının önemi yok.
   >
   > Arayüzde **"Developer Portal"** yazıyor, `codemagic.yaml`'da
   > `app_store_connect`. Aynı şey: App Store Connect API anahtarı hem
   > imzalama için sertifika/profil çekmeye hem de TestFlight'a yüklemeye
   > yarıyor.
   >
   > Aynı ekranda başka projelerin anahtarları da durabilir. Bir anahtar
   > **uygulamaya değil Apple takımına** aittir, yani teknik olarak aynı
   > takımdaki iki uygulama tek anahtarı paylaşabilir. Yine de her projeye
   > kendi anahtarı iyi bir fikir: birini iptal etmek diğerini durdurmasın,
   > ve bir gün uygulamalar farklı takımlara ayrılırsa hiçbir şey değişmesin.
   >
   > "You have to enable code signing separately for each workflow" uyarısı
   > arayüzden kurulan iş akışları içindir; `codemagic.yaml` kullanırken
   > `integrations:` satırı bunu zaten yapıyor.

9. Ortam değişkeni grubu **`appstore_credentials`** (hepsi secure):

   | Değişken | Nedir |
   |---|---|
   | `CERTIFICATE_PRIVATE_KEY_B64` | İmza anahtarının **tek satırlık base64** hâli |
   | `APP_STORE_APPLE_ID` | Adım 4'teki sayısal id *(isteğe bağlı)* |

   **Bu kadar. Issuer ID, Key ID ve `.p8` elle girilmez** —
   `integrations: app_store_connect` satırı varken Codemagic üçünü de derleme
   ortamına kendisi koyuyor ve `app-store-connect` komutu oradan okuyor.
   `DEVELOPMENT_TEAM` de gerekmiyor: `xcode-project use-profiles` onu
   profilden yazıyor.

   Kalan iki değer de tek satır. Çok satırlı hiçbir şey yapıştırmıyorsun —
   `.p8` dosyasını adım 8'de **dosya olarak yüklüyorsun**.

   `CERTIFICATE_PRIVATE_KEY_B64` neden base64: ham PEM çok satırlıdır ve
   kopyala-yapıştır sırasında bozulur; komut daha çalışmadan "Provided value is
   not valid" der. Base64'te satır sonu yok, bozulacak bir şey de yok.
   Anahtarı Codemagic arayüzü üretebilir — **yedekle**, kaybı sertifikayı iptal
   edip yeniden üretmeyi gerektirir ve takım limiti 3'tür.

   ```bash
   # PEM'i base64'e çevirmek (tek satır):
   openssl base64 -A -in cert_key.pem
   ```

10. Ortam değişkeni grubu **`giftbox_keys`**:

    | Değişken | Nedir |
    |---|---|
    | `GOOGLE_MAPS_API_KEY` | **iOS için ayrı** bir anahtar (aşağıya bak) |

---

## 3. Google Maps anahtarı — dikkat

Mevcut anahtar **Android'e kısıtlı** (SHA-1 + paket adı). iOS'ta çalışmaz.
Google Cloud Console'da:

- **APIs & Services → Credentials → Create credentials → API key**
- **Application restrictions → iOS apps** → bundle id `com.dropgiftbox`
- **API restrictions → Maps SDK for iOS**

Bu anahtar `giftbox_keys` grubuna `GOOGLE_MAPS_API_KEY` olarak girilir. İş
akışı onu derleme sırasında `ios/Flutter/Secrets.xcconfig` dosyasına yazar;
`Info.plist` `$(GOOGLE_MAPS_API_KEY)` build ayarını okur.

Anahtar **yoksa derleme durmaz** — uyarı basıp devam eder ve harita boş çizer.
Bu bilerek: imzalama sorununu harita sorunundan ayırmak buna bağlı.

---

## 4. İş akışları

| Akış | Ne yapar | Ne zaman |
|---|---|---|
| `checks` | analyze + test | `development` ve `main`'e her push |
| `ios-unsigned` | İmzasız IPA | "Derleniyor mu?" — ASC anahtarına dokunmaz |
| `ios-release` | İmzalı IPA → TestFlight | Yayın |
| `android-release` | Release APK | Cihaza kurmak için |

**İlk kez çalıştırırken sırayla:** önce `checks`, sonra `ios-unsigned`, sonra
`ios-release`. Böylece bir hata çıktığında hangisi olduğu belli olur. Hepsini
birden denemek, imzalama hatasıyla derleme hatasını aynı kırmızı ekranda
birleştirir.

---

## 5. Sürüm ve build numarası

- **Pazarlama sürümü** (`CFBundleShortVersionString`) `pubspec.yaml`'dan gelir.
- **Build numarası** (`CFBundleVersion`) iOS'ta pubspec'ten **bağımsızdır**:
  `app-store-connect get-latest-testflight-build-number` + 1 ile türetilir ve
  `--build-number` ile geçilir. `APP_STORE_APPLE_ID` yoksa Codemagic'in kendi
  artan sayacı kullanılır.
- Sonuç: `pubspec.yaml`'daki `+N` yalnızca Play'in sayacıdır. Bir iOS yüklemesi
  için pubspec'e dokunma.

---

## 6. Bilinen engeller

**Sign in with Apple — eklendi (2026-08-21).** Guideline 4.8'in istediği
eşdeğer gizlilik seçeneği artık var: iOS'ta siyah Apple düğmesi, sunucuda
Apple'ın kendi anahtarlarıyla doğrulanan kimlik jetonu, veritabanında ayrı bir
`AppleSubject` sütunu. Kalan tek şart App ID'de yeteneğin açık olması (§1).

**Konum.** Uygulama sürekli konum kullanmıyor (yalnızca "when in use"), bu
tarafta risk yok. İnceleme notlarına haritanın ürünün kendisi olduğunu yazmak
faydalı.

**Hesap silme.** Guideline 5.1.1(v) uygulama içinde hesap silmeyi zorunlu
kılıyor — mevcut: Ayarlar → Hesabı sil. İnceleme notlarına yolu yaz.

**Kullanıcı içeriği (Guideline 1.2).** Bu maddede reddedilen uygulamaların
çoğu, listenin bir kalemini eksik bırakıyor. Giftbox'ta durum:

| Gereken | Durum |
|---|---|
| Uygunsuz içeriği bildirme | ✅ Giftbox, gönderi, mesaj, kullanıcı |
| Bildirilene 24 saat içinde işlem | ✅ 3 bağımsız bildirimde otomatik kaldırma |
| Kullanıcı engelleme | ✅ Engelle + eşleşmeyi kaldır |
| Eşdeğer gizlilik seçeneği (4.8) | ✅ Sign in with Apple |
| Yayınlanmış iletişim bilgisi | ⚠️ App Store Connect'te destek URL'i gerekiyor |
| **EULA / Kullanım Koşulları** | ❌ **Metin var, link yok — yazılıp yayınlanmalı** |
| **Gizlilik Politikası** | ❌ **App Store Connect zorunlu kılıyor** |

Son iki satır gönderim için **zorunlu**. TestFlight iç testi için engel değil.

**Android release imzası.** `android/app/build.gradle.kts` şu an release'i
**hata ayıklama anahtarıyla** imzalıyor. Play'e yüklemeden önce gerçek bir
upload keystore ve onun SHA-1'inin Firebase'e eklenmesi gerekir.

---

## 7. İlk yükleme sonrası

TestFlight'ta build "Processing" durumundan çıkması 5–30 dakika sürer. Sonra:

1. **TestFlight → Internal Testing → Internal** grubunda build otomatik görünür.
2. Telefonda TestFlight uygulamasından kurulur.
3. Harita boşsa: `GOOGLE_MAPS_API_KEY` girilmemiş ya da anahtar iOS'a kısıtlı
   değil (§3).
4. Giriş çalışmıyorsa: `GoogleService-Info.plist` içindeki `CLIENT_ID` ile
   `Info.plist`'teki `GIDClientID` ve URL şeması birbirini tutmalı.

## Sürüm numarası nereden geliyor

`pubspec.yaml`'daki `version: 1.0.0+1` satırı iki ayrı şeye bölünüyor:

| pubspec | iOS anahtarı | Nerede görünür |
|---|---|---|
| `1.0.0` | `CFBundleShortVersionString` | App Store'da ve TestFlight'ta yazan sürüm |
| `+1` | `CFBundleVersion` | Aynı sürümün kaçıncı derlemesi |

**App Store Connect'te oluşturduğun sürüm numarası bununla birebir aynı
olmalı.** ASC'de "1.0" yazıp derlemeden "1.0.0" gelirse Apple ikisini farklı
sürüm sayar ve derleme o sürüme takılmaz — hata vermez, sadece listede
çıkmaz. Bu yüzden ASC'de de **1.0.0** yaz.

Kısa bir "1.0" gerçekten isteniyorsa pubspec değil derleme komutu değişir:
`flutter build ipa --build-name=1.0`. Ama o zaman sürüm iki yerde yazılı olur
ve biri unutulur; tek kaynak daha iyi.

`+1` iOS'ta zaten kullanılmıyor: Codemagic derleme numarasını App Store
Connect'teki son değerin bir fazlası olarak hesaplayıp `--build-number` ile
geçiyor. Play tarafında ise `+1` sayaç olarak kullanılır ve her yüklemede
artması gerekir.
