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
   - Yetenek gerekmiyor: uygulama push, Sign in with Apple, associated domains
     ya da IAP kullanmıyor. *(Push eklendiğinde App ID'de yeteneği açmak ve
     profili yeniden ürettirmek gerekir — profil yeteneği taşımazsa derleme
     geçer ama cihaza bildirim hiç gelmez.)*
2. Sağ üstteki **Team ID**'yi (10 karakter) not al. Codemagic değişkenine
   girecek; depoya asla.

> **Minimum iOS 15.0** (`ios/Podfile`). Cihaz kaybı yok.

### appstoreconnect.apple.com

3. **Users and Access → Integrations → App Store Connect API → Team Keys → +**
   - Erişim: **App Manager**
   - `.p8` dosyası **yalnızca bir kez** indirilebilir. **Issuer ID** (UUID) ve
     **Key ID** (10 karakter) ile birlikte sakla.
4. **Apps → + → New App**: iOS, isim `Giftbox`, birincil dil, bundle ID
   `com.dropgiftbox`, SKU. Oluşunca **Apple ID** (sayısal) numarasını not al.
5. **App Information → Content Rights**: uygulama kullanıcı içeriği barındırır
   (fotoğraflar) — üçüncü taraf içerik yok.
6. **Age Rating**: kullanıcı üretimi içerik ve konum paylaşımı var; anketi
   dürüst doldur, 12+ ya da 17+ bekle.
7. **TestFlight → Internal Testing**: `Internal` grubu oluştur, kendini ekle.
   İç testçiler Beta App Review'a takılmaz — ilk derlemenin dakikalar içinde
   kurulabilmesini sağlayan şey budur.

---

## 2. Codemagic kurulumu

8. **Team → Integrations → App Store Connect**: Issuer ID + Key ID + `.p8`,
   adı **`giftbox_asc_key`** *(iş akışı bu adı arıyor — birebir)*.

9. Ortam değişkeni grubu **`appstore_credentials`** (hepsi secure):

   | Değişken | Nedir |
   |---|---|
   | `APP_STORE_CONNECT_ISSUER_ID` | Adım 3'teki UUID |
   | `APP_STORE_CONNECT_KEY_IDENTIFIER` | Adım 3'teki Key ID |
   | `APP_STORE_CONNECT_PRIVATE_KEY` | `.p8` dosyasının tamamı, BEGIN/END satırları dahil |
   | `CERTIFICATE_PRIVATE_KEY_B64` | İmza anahtarının **tek satırlık base64** hâli |
   | `APP_STORE_APPLE_ID` | Adım 4'teki sayısal id *(isteğe bağlı)* |
   | `DEVELOPMENT_TEAM` | Adım 2'deki Team ID |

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

**Sign in with Apple.** Uygulama üçüncü taraf giriş (Google) sunuyor ve başka
seçenek yok. Apple, Guideline 4.8 gereği bu durumda eşdeğer bir gizlilik
seçeneği ister ve pratikte bu Sign in with Apple demektir. **İnceleme öncesi
eklenmesi gerekir**; TestFlight iç testi için engel değil, mağaza gönderimi
için büyük ihtimalle red sebebi.

**Konum.** Uygulama sürekli konum kullanmıyor (yalnızca "when in use"), bu
tarafta risk yok. İnceleme notlarına haritanın ürünün kendisi olduğunu yazmak
faydalı.

**Hesap silme.** Guideline 5.1.1(v) uygulama içinde hesap silmeyi zorunlu
kılıyor — mevcut: Ayarlar → Hesabı sil. İnceleme notlarına yolu yaz.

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
