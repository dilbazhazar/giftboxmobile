# Yönetim paneli

`https://managment.dropgiftbox.info` — GiftBox'ın moderasyon kapısı.
Arayüz `admin/` (Vite + React, Apple beyaz dili — bkz.
`.claude/skills/apple-white-admin/SKILL.md`), API `api/admin/v1`
(`AdminController`).

## Ne yapabilir

- **Genel Bakış** — toplam/bugün aktif/premium kullanıcı, yayında GiftBox,
  açık rapor, yasaklı hesap sayıları.
- **Kullanıcılar** — kullanıcı adı/isim/e-posta araması; gerekçeli yasaklama
  (gerekçe zorunlu, kullanıcıya e-postayla gider); yasak kaldırma.
- **GiftBox'lar** — açıklama/şehir/kullanıcı araması; yayındaki kutuyu
  kaldırma (Status→Removed).
- **Raporlar** — açık/kapanmış; "İşlem Yapıldı" veya "Yoksay" ile kapatma.

Her yazma işlemi `admin_actions` tablosuna iz bırakır (kim, ne, hedef, ne
zaman).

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
