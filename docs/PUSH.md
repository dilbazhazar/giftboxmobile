# Push bildirimleri

Uygulama içi bildirimler push'tan bağımsız çalışır — soket üzerinden gelir ve
Firebase hiç yapılandırılmasa da listeye düşer. Bu belge yalnızca **telefon
kapalıyken** bildirim gitmesi için gerekenleri anlatır.

**Durum:** ⬜ yapılacak · ✅ tamam

---

## 1. ✅ Sunucu

Firebase servis hesabı sunucuda ve mount edilmiş durumda (2026-08-21):

```
/opt/giftbox/firebase.json        -r-------- 1654:1654
  ↓ docker-compose.yml
/run/secrets/firebase.json        (read-only)
```

**Dosyanın sahibi 1654 olmak zorunda.** Konteyner root değil, `app` (uid 1654)
olarak çalışıyor; dosya `root:root 600` bırakılırsa uygulama onu açamaz ve
push **sessizce** kapanır — hata vermez, sadece hiç bildirim gitmez. İlk
kurulumda tam olarak bu oldu.

```bash
# Yeni bir sunucuya kurarken:
scp firebase.json giftbox:/opt/giftbox/firebase.json
ssh giftbox 'chown 1654:1654 /opt/giftbox/firebase.json && chmod 400 /opt/giftbox/firebase.json'
```

`FIREBASE_PROJECT_ID` `/opt/giftbox/.env` içinde (`giftbox-8c960`). Proje
kimliği gizli değil; yanındaki anahtar gizli, dosya olarak bağlanmasının
sebebi bu.

**Doğrulama.** Bir bildirim üretip logu oku:

```bash
ssh giftbox 'docker logs giftbox-api-1 --since 2m 2>&1 | grep -i fcm'
```

- `POST .../messages:send` → **200**: gitti
- **404 / 400**: jeton ölü, uygulama onu tablodan siliyor *(beklenen davranış)*
- **401 / 403**: servis hesabı yanlış ya da okunamıyor — yukarıdaki izinlere bak
- Hiç satır yok: `ServiceAccountPath` bulunamadı, tek seferlik uyarı loglandı

---

## 2. ✅ Apple

APNs anahtarı üretildi ve Firebase'e yüklendi. App ID'de **Push
Notifications** yeteneği açıldı (2026-08-21).

### Aynı `.p8` iki yuvaya da yüklenir

Firebase → Cloud Messaging → Apple app configuration iki satır gösterir:
*Development APNs auth key* ve *Production APNs auth key*. **İkisi de dolu
olmalı ve ikisi de aynı dosya.**

Bir APNs **Authentication Key** ortama bağlı değildir — tek `.p8` hem sandbox
hem üretim APNs için geçerlidir. `.p8`'in sertifikalara göre başlıca avantajı
budur; Firebase'in iki yuvası eski sertifika döneminden kalmadır.

Uygulama `aps-environment = production` ile imzalandığı için **üretim yuvası
boşsa** FCM Apple'a ulaşamaz. Sunucu logunda 200 görürsün, telefona hiçbir şey
gelmez: 200 "FCM kabul etti" demektir, "telefona ulaştı" demek değil.

### `GoogleService-Info.plist` projeye kayıtlı olmak zorunda

Dosyanın `ios/Runner/` içinde durması **yetmez.** Xcode yalnızca
`project.pbxproj`'un listelediğini paketler; listede değilse uygulama paketine
girmez, `Firebase.initializeApp()` her açılışta fırlatır ve `push_service`
erkenden döner — yani **bildirim izni bile istenmez.** Hiçbir şey çökmez,
push sadece hiç çalışmaz.

Bu tam olarak başımıza geldi: dosya aylardır oradaydı, git'te kayıtlıydı,
bakan herkes görüyordu, ve hiçbir zaman telefona ulaşmadı.

Dört yere birden yazılması gerekiyor: `PBXFileReference`, `PBXBuildFile`,
Runner grubunun `children` listesi ve **Runner hedefinin Resources build
phase'i** — asıl iş yapan sonuncusu. `ios_release_config_test.dart` bu
bağlantıyı doğruluyor, çünkü Windows'tan bakınca dosyanın orada durması ile
pakete girmesi birbirinden ayırt edilemez.

### Yetenek eklerken profili de yenile

Bir provisioning profile, **üretildiği andaki** yeteneklerle mühürlenir ve bir
yıl boyunca öyle kalır. Codemagic var olan bir profili yeniden kullanır —
yenisini ancak bulamadığında üretir. Yani sonradan bir yetenek açmak tek başına
yetmez; derleme şu hatayla durur:

```
Provisioning profile "giftbox ios_app_store ..." doesn't include
the Push Notifications capability.
```

Mesaj profilden şikâyet ediyor ama kusur App ID'de. Çözüm eski profili silmek;
bir sonraki derleme yenisini güncel yeteneklerle üretir:

```bash
# Yetenekleri gör
app-store-connect bundle-ids list --bundle-id-identifier com.dropgiftbox --json

# Eskiyen profili sil (id'yi listeden al)
app-store-connect profiles list --type IOS_APP_STORE
app-store-connect profiles delete <PROFILE_ID>
```

`ios-release` iş akışı artık imzalamadan önce hem App ID'nin yeteneklerini hem
`Runner.entitlements`'ın istediklerini yazdırıyor, böylece uyuşmazlık Xcode
hatasında değil kendi logunda görünüyor.

---

## 3. ✅ İstemci

`firebase_messaging` bağlandı. Uygulama girişte Firebase'den jetonunu alıp
`POST /devices`'a kaydediyor, jeton yenilendiğinde tekrar gönderiyor, çıkışta
`DELETE /devices/{token}` ile geri veriyor. Bildirime dokunulduğunda ilgili
ekrana gidiyor (`push_routing_test.dart` bunu doğruluyor).

iOS'ta `aps-environment = production` ve `UIBackgroundModes →
remote-notification`, Android'de `POST_NOTIFICATIONS` izni ve Google Services
Gradle eklentisi yerinde.

### Android'de bildirimin nasıl göründüğü

Bir bildirimin *gelmesi* ile *doğru görünmesi* ayrı işler; ikincisi üç ayrı
dosyaya dağılmış durumda ve üçü ayrışırsa hata vermez, sadece çirkinleşir.

| ne | nerede | ayrışırsa |
|---|---|---|
| kanal kimliği | `FirebasePushSender.cs` → `channel_id` | — |
| kanalı yaratan | `MainActivity.kt` | FCM kendi kanalını kullanır: **"Çeşitli"** |
| yedek kanal | `AndroidManifest.xml` meta-data | aynı |
| durum çubuğu ikonu | `drawable/ic_notification.xml` | launcher ikonu siluetlenir: **beyaz kare** |

Kanalı **FCM yaratmaz.** Sunucunun istediği kimliği arar, bulamazsa kendi
yedek kanalına düşer. `flutter_local_notifications` çıkarıldığında kanalı kuran
şey de gittiği için `MainActivity.onCreate` bunu üstlendi — cihaza push
gitmesi için önce jeton kaydetmesi, onun için de bu activity'nin en az bir kez
çalışmış olması gerekir, dolayısıyla burası yeterli.

İkon **siluet** olmak zorunda: Android yalnızca alfa kanalını alır. Launcher
ikonu tam dolgu olduğu için alfası dolu bir dikdörtgen — durum çubuğunda beyaz
kare çizerdi.

`android_push_config_test.dart` üçünü karşılaştırıyor; tek harflik bir fark
bile testi düşürüyor.

**iOS APNs jetonunu gecikmeli verir.** FCM jetonu APNs jetonundan
türetiliyor ve iOS onu izin istemine cevap verildikten *bir süre sonra*
teslim ediyor. Erken sorulursa `getToken()` null dönmez — `apns-token-not-set`
fırlatır, hem de tam olarak kişinin "İzin Ver" dediği o tek açılışta. Bu yüzden
önce APNs jetonu bekleniyor: kısa aralıklarla ve sınırlı sayıda, çünkü birkaç
saniyede üretmeyen cihaz zaten üretmeyecek.

**İzin ilk açılışta değil, girişten sonra isteniyor.** Uygulamanın ne olduğunu
bilmeyen birine gösterilen izin istemi, en güvenilir şekilde reddedilen
istemdir.

---

## 4. Yük neden hem `notification` hem `data` taşıyor

Önce `data-only` denendi — sistemin geri kalanındaki kural buydu: sunucu tip
ve kimlik gönderir, cümleyi istemci yazar, çünkü okuyanın dilini yalnızca o
bilir.

**iOS'ta bu kural işlemiyor.** Sadece veri taşıyan bir mesaj hiçbir şey
çizmez, ve uygulama kapatıldıktan sonra teslim edileceğinin **garantisi bile
yoktur**. Yalnızca uygulama açıkken gelen bir bildirim, bildirim değildir.

Bu yüzden cihaz kaydolurken hangi dili okuduğunu söylüyor, banner o dilde
yazılıyor (`PushWording.cs`), ve yanındaki `data` yönlendirmeyi taşıyor:

```json
{
  "notification": { "title": "Arkadaşlık isteği",
                    "body": "Ayşe sana arkadaşlık isteği gönderdi." },
  "data": { "type": "FRIENDREQUEST", "actorId": "...", "targetId": "" }
}
```

Sunucunun cümle yazdığı **tek yer** burası, ve isteyerek değil: banner'ı
işletim sistemi çiziyor ve yalnızca kendisine gönderileni çizebiliyor.
