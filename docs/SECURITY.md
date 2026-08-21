# Güvenlik

Bu belge bir denetimin sonucu. Her madde canlı sunucuya sorularak doğrulandı —
uygulamanın hiç göndermediği isteklerle, çünkü kural sunucuda değilse hiçbir
yerde değildir.

---

## Bulunan ve düzeltilenler

### 1. Erişim jetonları nginx log'una yazılıyordu · **düzeltildi**

Bir WebSocket el sıkışması `Authorization` başlığı taşıyamıyor, o yüzden
SignalR jetonu sorgu dizesinde gönderiyor. Bu kaçınılmaz. **Onu doksan gün
boyunca bir log dosyasında saklamak değil.**

```
"GET /hubs/chat?access_token=eyJhbGciOiJIUzI1NiIs... HTTP/2.0"
```

Log dosyasını okuyabilen herkes — log toplayıcı, yedek, yetkisi düşük bir
hesap — 15 dakika geçerli bir oturumu ele geçirebiliyordu.

`giftbox.conf` artık `$request` yerine `$request_method $uri` logluyor; `$uri`
sorgu dizesini içermez. Jeton diske hiç ulaşmıyor.

> Eski `/var/log/nginx/access.log` içindeki kayıtlar duruyor. Bir jeton 15
> dakika yaşadığı için hepsi çoktan geçersiz; dosya başka siteler tarafından da
> paylaşıldığından silinmedi.

### 2. Çevrimiçi listesi tüm kullanıcıları sızdırıyordu · **düzeltildi**

Sokete bağlanan her istemciye, **o an çevrimiçi olan her hesabın id'si**
gönderiliyordu; her bağlanma ve kopma da herkese yayınlanıyordu.

Olayın kendisi zararsız: bir id ve bir boolean. **Zararlı olan id'ler.** Hepsi
canlı hesap, ve `/people/{id}` her birini bir profile çeviriyor — yani bir
soket açmanın bedeliyle aktif kullanıcı tabanını dökebilirsiniz.

Artık çevrimiçi bilgisi yalnızca **kişinin çevresine** gidiyor: arkadaşları ve
sohbeti olduğu kişiler. Çevre bağlantı başına bir kez okunuyor, olay başına
değil — bu, kapsamı daraltmayı pahalı gösteren şeydi.

*Ödünleşim:* çevre oturum boyunca sabit. Oturum ortasında arkadaş olan biri,
yeniden bağlanana kadar çevrimdışı görünür. Doğru yöndeki hata: eksik bir nokta,
sızmış bir id değil.

### 3. Askıya alınan hesap 15 dakika çalışmaya devam ediyordu · **düzeltildi**

Yenileme yolu askıya alınmış hesabı zaten reddediyordu, ama erişim jetonu
durumsuz: elindekiyle 15 dakika daha mesaj atabiliyordu. Taciz yüzünden
banlanan biri için bu uzun bir süre.

`AccountStatusFilter` her kimliği doğrulanmış eylemde durumu kontrol ediyor,
**60 saniyelik önbellek** üzerinden. İstek başına birincil anahtar okuması,
cevabı neredeyse her zaman "Active" olan bir soru için pahalı olurdu; bu
haliyle maliyet kişi başına dakikada bir okuma, ban ise bir dakika içinde
yürürlükte.

### 4. Jeton algoritması sabitlenmemişti · **düzeltildi**

Yalnızca simetrik anahtar yapılandırıldığı için başka bir algoritma bugün zaten
doğrulanamıyordu. Ama **"edemez" ile "etmeyecek" farklı garantiler.**
`ValidAlgorithms = [HmacSha256]` eklendi — biri ilgisiz bir sebeple asimetrik
anahtar eklediğinde ayakta kalan garanti bu.

### 5. Jeton okunmayan bir yetki iddiası taşıyordu · **düzeltildi**

Access token'da `premium` claim'i vardı ve **hiçbir yer okumuyordu** — zararsız
olmasının tek sebebi buydu. Bir claim 15 dakikalık bir fotoğraf: onu okumaya
başlayan herhangi bir kod, aboneliğini iptal edene premium sunmaya, yeni ödeyene
ise sunmamaya başlardı. Kaldırıldı. Yetki kullanıldığı anda veritabanından
okunuyor.

---

## Doğrulanan ve sağlam bulunanlar

| | |
|---|---|
| Refresh jetonu | 64 rastgele bayt, yalnızca SHA-256'sı saklanıyor |
| Rotasyon | her yenilemede yeni jeton, eskisi iptal |
| Yeniden kullanım | iptal edilmiş jeton görülünce **tüm zincir** iptal |
| İstemci deposu | Keychain / EncryptedSharedPreferences, düz tercihlerde değil |
| `alg=none` | reddediliyor |
| Başka anahtarla imza | reddediliyor |
| Yanlış issuer / audience | reddediliyor |
| Süresi geçmiş jeton | reddediliyor, `ClockSkew = 0` |
| Başkasının sohbeti | 404 — 403 olsaydı o id'de bir sohbet olduğunu doğrulardı |
| Başkasının mesajına tepki | 404 |
| Başkasının ziyaretçileri | böyle bir uç yok |
| CORS | yalnızca iki origin, tarayıcı istemcisi yok |
| Hata gövdeleri | üretimde yığın izi yok, `INTERNAL_ERROR` |
| İstemci IP'si | `X-Forwarded-For` yalnızca docker ağı ve loopback'ten kabul ediliyor |
| Oran sınırı | oturum açma ve **yenileme** dahil, IP/kullanıcı bazlı |

---

## Bilinen ve kabul edilen

**Medya URL'leri yetenek bağlantısı.** `/media/{id}` kimlik doğrulaması
istemiyor; id v7 GUID, tahmin edilemez. Bir sohbette gönderilen fotoğrafın
URL'si sızarsa kalıcı olarak erişilebilir kalır. Cloudflare Images ve benzeri
servislerin çalışma modeli de budur. Değiştirmek imzalı URL üretmek demek —
gerektiğinde yapılabilir, bugün gereksiz karmaşıklık.

**Askıya alma en fazla 60 saniye gecikir.** Yukarıdaki önbelleğin bilinçli
ödünleşimi.

**Sunucu tek örnek.** Çevrimiçi takibi bellekte. İkinci bir API örneği
eklendiği an bu yarım cevap olur ve yanındaki Redis'e taşınmalı — arayüz bunun
için var.
