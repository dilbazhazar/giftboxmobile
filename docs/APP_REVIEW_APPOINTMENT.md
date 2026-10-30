# App Review randevusu — hazırlık

13 Ekim 2026'daki üçüncü 4.3(b) ret'inde Apple ilk kez görüşme teklif etti.
Dördüncü kez tahminle değişiklik yapmaktansa, bir insana sormak.

## Randevu nasıl alınır

1. **App Store Connect → Resolution Center**, ret mesajını aç. Mesajın
   altındaki **"Meet with Apple"** bağlantısına tıkla — doğru forma gitmenin
   en güvenilir yolu bu, çünkü bağlantı gönderime bağlı.
2. Alternatif: `developer.apple.com` → **Meet with Apple** → Schedule →
   konu olarak **App Review**.
3. Uygulamanın sahibi olan hesapla giriş yap (Account Holder ya da Admin).
4. Slotlar **Salı ve Perşembe**, kendi yerel mesai saatlerinde, ve sınırlı —
   açılır açılmaz al.
5. Form uygulama bilgisi isteyecek; aşağıdakiler hazır olsun.

## Formda ve görüşmede lazım olacaklar

| alan | değer |
|---|---|
| App Apple ID | 6803921296 |
| Uygulama | GiftBox: Fotoğrafını Bırak |
| Submission ID | f9930ab8-fdcb-4982-be57-a519e22da3af |
| Sürüm | 1.0.0 (42) |
| Ret tarihleri | 4 Eylül, 17 Eylül, 13 Ekim 2026 — hepsi 4.3(b) |

## Görüşmede sorulacaklar

Amaç tartışmak değil, **tek bir net cevap almak**. Sırayla:

1. "Uygulamayı flört kategorisine koyan **hangi özellik**? Kaldırmaya
   hazırız — adını söylemeniz yeterli."
2. "Üç turda şunları kaldırdık: haritadaki ve Keşfet'teki cinsiyet filtresi,
   Keşfet kartındaki arkadaş ekleme, kişi odaklı demo içerik ve ekran
   görüntüleri. **Bunların hiçbiri sınıflandırmayı değiştirmedi mi?**"
3. "Mesajlaşmayı ve arkadaşlığı tamamen kaldırırsak — yalnız fotoğraf bırak
   ve bul kalırsa — 4.3(b) kalkar mı?"
4. "Kalkmazsa, bu konseptin App Store'da onaylanabilir bir hâli var mı?
   Varsa bize çerçevesini söyleyin; yoksa bunu da bilmek istiyoruz."

Dördüncü soru can alıcı: cevabı "yok" ise, bu uygulamayı bu haliyle
kovalamayı bırakmak gerektiğini öğrenmiş oluruz — ki bu da bir cevaptır ve
aylarca süren tahminden ucuzdur.

## Görüşmeye kadar

- **Yeniden gönderme.** Mesajdaki uyarı artık açık: tekrarlayan gönderimler
  geliştirici programından çıkarılmaya kadar gidebiliyor.
- Dil: form İngilizce; Türkçe destek isteyebilirsin ama İngilizce hazırlıklı
  git.
- Sunucu tarafı ayakta kalmaya devam ediyor (demo içerik altı saatte bir
  tazeleniyor), yani görüşmede uygulamayı canlı gösterebilirsin.

---

## Güncelleme (30 Ekim) — randevu dolu, Türkçe de yok

3-4 Kasım oturumu **Registration full**. Ve Apple'ın sunduğu diller arasında
**Türkçe yok**: English, Farsi, French, German, Hindi, Italian, Japanese,
Korean, Malay, Polish, Portuguese, Russian, Mandarin, Spanish, Swedish,
Vietnamese.

Yani randevu şimdilik iki yönden kapalı. Ama Apple'ın kendi ret mesajında
şu cümle var:

> Reply to this message in your preferred language if you need assistance.

Yani **Resolution Center'a Türkçe yazılabilir.** Aynı soruları konuşmadan,
kendi dilinde sormanın yolu bu — ve yazılı olduğu için cevabı da elinde
kalır.

### Resolution Center'a yapıştırılacak metin (Türkçe)

```
Merhaba,

GiftBox (Apple ID 6803921296) 4 Eylül, 17 Eylül ve 13 Ekim tarihlerinde
Guideline 4.3(b) gerekçesiyle reddedildi. Her retten sonra uygulamada
değişiklik yaptık:

- Haritadaki ve Keşfet'teki cinsiyet filtresi kaldırıldı; istemcideki
  creator-gender parametresi tamamen çıkarıldı.
- Keşfet kartı artık kişiyi değil yeri başlık yapıyor. Arkadaş ekleme
  akıştan kaldırıldı, yalnızca profilde kaldı.
- Demo içerik ve ekran görüntüleri insan fotoğraflarından yer
  fotoğraflarına çevrildi (göl, yağmurlu sokak, park, şehir manzarası).
  Hiçbirinde insan yok.
- Anahtar kelimelerden anonymous, meet, chat, nearby, friends çıkarıldı.

Bu değişikliklerin hiçbiri değerlendirmeyi değiştirmedi. Bu nedenle tahmin
etmeyi bırakıp doğrudan sormak istiyoruz:

1. Uygulamayı flört kategorisinde değerlendiren hangi özellik? Adını
   belirtirseniz kaldırmaya hazırız.

2. Mesajlaşma ve arkadaşlık özelliklerini tamamen kaldırırsak — yalnızca
   bir yere fotoğraf bırakmak ve 1 km yakınındakini açmak kalırsa —
   Guideline 4.3(b) değerlendirmesi değişir mi?

3. Bu konseptin App Store'da onaylanabilir bir biçimi var mı? Varsa
   çerçevesini öğrenmek isteriz.

Uygulamanın ne olduğu: Bir kişi durduğu yere bir fotoğraf bırakır. Fotoğraf
24 saat orada kalır ve yalnızca 1 km yakınına gelen biri açabilir.
Eşleşme, karşılıklı beğeni, profil kaydırma, tercih veya uyumluluk ayarı,
partner araması yoktur.

Yanıtınız için şimdiden teşekkür ederiz.
```

### Randevu için

Oturumlar dönemsel açılıyor. `developer.apple.com` → Meet with Apple
sayfasını ara ara kontrol et; yeni tarih açıldığında hemen kaydol.
İngilizce bir oturuma girmen gerekirse soruları önceden yazılı götür —
30 dakikalık görüşmede dört soruyu okumak ve cevabı not almak yeterli.
