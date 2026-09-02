# Yönetim paneli

`https://managment.dropgiftbox.info` — GiftBox'ın moderasyon kapısı.
Arayüz `admin/` (Vite + React, Apple beyaz dili — bkz.
`.claude/skills/apple-white-admin/SKILL.md`), API `api/admin/v1`
(`AdminController`).

## Ne yapabilir

Sol tarafta sabit gezinme (sidebar), satırlarda sağ tık menüleri.

- **Genel Bakış** — toplam/bugün aktif/premium kullanıcı, yayında GiftBox,
  açık rapor, yasaklı hesap sayıları.
- **Kullanıcılar** — arama + Tümü/Yasaklı/Silinmiş filtreleri; gerekçeli
  yasaklama (gerekçe zorunlu, kullanıcıya e-postayla gider); yasak kaldırma.
  **Kullanıcı detayı**: sayaçlar (GiftBox/gönderi/arkadaş/rapor edilme) ve
  sekmeler — GiftBox'ları, gönderileri, **mesajları** (konuşma listesi +
  chat görünümü, silinmiş mesajlar işaretli görünür) ve **kimlik geçmişi**.
- **GiftBox'lar** — arama; **detay sayfası**: fotoğraflar, konum (haritada
  aç), bırakan, açanların tam listesi (kim, ne zaman), kaldırma.
- **Raporlar** — ticket düzeni: detayda şikâyet edilen içeriğin kendisi
  (mesajsa ±10 mesajlık konuşma bağlamıyla, kutu/gönderiyse fotoğraflarıyla),
  şikâyet anında alınan metin kopyası (`ContentSnapshot`), ve kapatırken
  yazılan **çözüm notu** (`ResolutionNote` + kapatan admin). Ticket
  kapanınca **rapor edene sonucu bildiren e-posta** gider (ilk kapanışta,
  çözüm notu gönderilmez; silinmiş hesaba gönderilmez) — ban maili gibi
  best-effort.
- Panelde tüm fotoğraflar (gönderi, GiftBox, rapor içeriği, chat ekleri)
  tıklanınca **tam ekran büyür** (ok tuşları/‹ › ile gezinme).
- Kullanıcı detayında **Arkadaşlar** sekmesi: kabul edilmiş arkadaşlıklar,
  kişiye tıklayıp geçiş, arkadaşlık tarihi.
- **Duyurular** — başlık+metin yaz, onayla; arka plandaki worker tüm
  cihazlara FCM bildirimi olarak dağıtır; geçmişte gönderilen/başarısız
  sayaçları görünür.
- **Ayarlar** — Arkadaşını Getir ödülleri (davet eden / davet edilen /
  kullanım limiti) panelden düzenlenir; kaydedince uygulamada anında
  geçerli (satır her kullanımda önbelleksiz okunur).
- **Denetim Kaydı** — `admin_actions` dökümü: kim, ne, hedef, detay, zaman.

Her yazma işlemi `admin_actions` tablosuna iz bırakır (kim, ne, hedef, ne
zaman).

## Kimlik geçmişi (KVKK notu)

`user_identity_archive`: hesap **silinmeden hemen önce** ve **kullanıcı adı
değişmeden hemen önce** eski kimlik alanları (kullanıcı adı, e-posta, isim,
telefon, sağlayıcı kimliği) arşive yazılır — silme akışı bu alanları yerinde
ezdiği için tek kayıt budur. Amaçla sınırlıdır: moderasyon ve kötüye
kullanım takibi (hesabını silip kaçan tacizcinin kimliği). Yalnız panel
okur, hiçbir kullanıcıya dönük özelliğe veri vermez. **2 Eylül 2026'dan
önceki** silme ve değişiklikler kayıt altında değildir ve geri getirilemez.

## Duyurular nasıl çalışır

`announcements` tablosu hem kuyruk hem geçmiştir. Panel satırı `Pending`
yazar; `AnnouncementWorker` (60 sn periyot) satırı `Sending`'e çekip
`device_tokens`'ı 500'lük sayfalarla yürür, cihaz başına bir FCM v1 isteği
atar (v1'de multicast yok), ölü jetonları düşürür, bitince `Done` +
sayaçlar. Yeniden başlatmada `Sending` kalan satır baştan alınır — bir
cihazın banner'ı iki kez görmesi, hiç görmemesinden ucuzdur. **Sınır:**
o anda uygulaması ön planda açık olan kullanıcı banner görmez (istemci ön
plan banner'larını bilerek bastırıyor); uygulama içi bildirim listesine
düşürme istemci sürümü gerektirdiği için bilinçli olarak kapsam dışı.

## Kimlik ve güvenlik

- Girişler `admin_users` tablosunda; parola **PBKDF2-SHA256, 210.000 tur**
  (`pbkdf2-sha256$tur$saltB64$hashB64`). Parolanın kendisi hiçbir yerde
  durmaz — depoda, .env'de, dokümanda yok. Yanlış kullanıcı adı ile yanlış
  parola aynı cevabı aynı sürede alır (sabit-zaman karşılaştırma + sahte
  hash).
- Jeton: 12 saat, **`giftbox-admin` audience**, refresh yok. Uygulamanın
  jetonu paneli, panelin jetonu uygulamayı açamaz (ayrı bearer şeması,
  `AdminOnly` politikası `role=admin` ister). Canlıda iki yönde de 401
  doğrulandı.
- Giriş ucu uygulamanın sign-in hız sınırına bağlı; SPA jetonu
  `sessionStorage`'da tutar (sekme kapanınca oturum biter).
- nginx: yalnız `/api/admin/` ve salt-okunur `/media/` arka uca gider;
  `X-Robots-Tag: noindex`, sayfada `<meta name="robots">`, `robots.txt`
  `Disallow: /` — üç katman birden. `X-Frame-Options DENY`, sıkı CSP,
  HSTS, `Referrer-Policy: no-referrer`. TLS Let's Encrypt
  (`managment.dropgiftbox.info`), Cloudflare arkasında.

## Yasaklama ne yapar

1. `Status=Banned`, gerekçe ve damga yazılır (`BanReason`, `BannedAt`).
2. Tüm refresh jetonları iptal — yenileme anında ölür.
3. Elde kalan access token ≤60 sn içinde düşer: `AccountStatusFilter`
   her isteği önbellekli durum kontrolünden geçirir (TTL 60 sn). Yani ban
   pratikte bir dakika içinde tam etkilidir.
4. Kullanıcıya gerekçeyi içeren Türkçe e-posta gider (SMTP, sunucu
   .env'inden; mail sunucusu DKIM imzalar). Mail gönderilemezse ban yine
   durur — posta best-effort.
5. `admin_actions`'a iz düşülür.

Yasaklı hesap `CanSignIn=false`: giriş de yenileme de reddedilir.

## Operasyon notları

- Yeni admin eklemek: parola hash'i `AdminAuthService.Hash` ile (veya
  PBKDF2-SHA256/210k üreten herhangi bir araçla) üretilip `admin_users`'a
  eklenir. Panelden admin yönetimi bilinçli olarak yok.
- Dağıtım: `admin/` build edilir, `/opt/giftbox/admin`'e açılır
  (komutlar skill dosyasında). Backend değişirse normal api dağıtımı.
- Sertifika certbot'un standart yenilemesine dahil.
- `AccountStatusFilter` panel jetonunu muaf tutar (admin `users`
  tablosunda yaşamaz); muafiyet `role=admin` claim'ine bakar ve bu claim'i
  yalnızca panel jetonu taşır.
