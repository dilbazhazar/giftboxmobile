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

APNs anahtarı üretildi, Firebase'e yüklendi, App ID'de Push Notifications
yeteneği açıldı.

---

## 3. ⬜ İstemci — kalan tek parça

Sunucu göndermeye hazır ama **kaydedecek bir cihaz jetonu yok**. Uygulamada
yapılacaklar:

- `firebase_messaging` paketi
- Girişte ve Firebase jetonu her yenilediğinde `POST /devices` *(uç hazır ve
  canlıda test edildi: aynı jetonu ikinci kez kaydetmek satırı çoğaltmıyor,
  taşıyor — bir telefon el değiştirdiğinde önceki kişinin bildirimleri yeni
  kişiye gitmesin diye)*
- Çıkışta `DELETE /devices/{token}`
- iOS: `Runner.entitlements`'a `aps-environment`, `Info.plist`'e
  `UIBackgroundModes → remote-notification`
- Android: `POST_NOTIFICATIONS` izni (API 33+) ve izin isteme akışı

### Yük neden `data-only`

Gönderilen mesajda `notification` bloğu **yok**, yalnızca `data` var:

```json
{ "type": "POSTLIKED", "actorId": "...", "targetId": "..." }
```

`notification` bloğunu işletim sistemi çizer ve içindeki metni sunucunun
yazması gerekir — sunucunun okuyanın dilini tahmin etmesi gerekir. `data-only`
ile cümleyi uygulama kuruyor, tıpkı uygulama içi listede olduğu gibi. Aynı
sebep, aynı çözüm.

Bunun bedeli: bildirimi uygulama çizmek zorunda, yani arka planda bir yerel
bildirim gösterilmesi gerekir (`flutter_local_notifications`). Alternatifi,
her kullanıcıya kendi dilinde yazamayan bir sunucu.
