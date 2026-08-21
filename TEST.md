# Giftbox — Test Defteri

Cihazda denenmemiş her şey burada birikiyor. Bir madde geçtiğinde `[ ]` yerine
`[x]` koy; takılan bir madde varsa numarasını söylemen yeterli.

**Hazırlık:** iki cihaz (ya da bir cihaz + bir emülatör) ve iki ayrı Google
hesabı. Tek cihazla maddelerin çoğu denenebilir; canlı teslimat, okundu bilgisi
ve "yazıyor" göstergesi için iki taraf gerekiyor.

**Kurulum:** `apk/giftbox-live.apk`

---

## A · Harita ve arayüz düzeltmeleri

- [ ] **A1** Kendi giftbox'ının tam üzerinde dururken markera **tek dokunuşla**
      açılıyor mu — yakınlaşmak gerekmemeli
      *(konum noktası eskiden dokunuşu yutuyordu)*
- [ ] **A2** Ayarlar → Mesaj istekleri sayfasında **tek** kaydırma tutamağı var mı
- [ ] **A3** Çapın dışındaki bir giftbox'a dokun → haritada "çok uzak" uyarısı
- [ ] **A4** Uygulama hiçbir ekranda yan dönmüyor mu

## B · Profil fotoğrafı

- [ ] **B1** Profil fotoğrafına dokun → tam ekran açılıyor mu
- [ ] **B2** İki parmakla yakınlaştırma ve aşağı sürükleyip kapatma çalışıyor mu
- [ ] **B3** Kendi fotoğrafında sağ altta **Düzenle** düğmesi var mı
- [ ] **B4** Düzenle → **Yeniden Kırp** galeriye gitmeden mevcut fotoğrafı açmalı
- [ ] **B5** Düzenle → Kaldır → görüntüleyici kendiliğinden kapanmalı
- [ ] **B6** Profil fotoğrafının etrafındaki **kırmızı halka** gitti mi
- [ ] **B7** Fotoğrafın yokken haritada kendi kutun kırmızı hediye simgesi yerine
      **baş harfini** taşıyor mu
- [ ] **B8** Sohbet başlığındaki ve arkadaş listesindeki fotoğraflara dokununca da
      tam ekran açılıyor mu (satırın kendi dokunuşu bozulmadan)

## C · QR ve paylaşım

- [ ] **C1** Profil → QR ikonu → **tam ekran** sayfa açılıyor mu
- [ ] **C2** **Paylaş** → WhatsApp'a kart görseli gidiyor mu
- [ ] **C3** Paylaşım sayfasında "Fotoğraflara kaydet" çıkıyor mu
- [ ] **C4** **Kodu kopyala** çalışıyor mu
- [ ] **C5** Karanlık temada da kart beyaz kalıyor mu *(koyu QR okunmaz)*

## D · Giftbox ve medya (canlı backend)

- [ ] **D1** Giftbox bırak: iki fotoğraf yükleniyor ve haritada görünüyor mu
- [ ] **D2** İkinci hesapta aynı giftbox görünüyor mu
- [ ] **D3** Çap dışındayken açmaya çalış → açılmamalı ve **fotoğraflar
      gelmemeli**
- [ ] **D4** Aynı kutuyu iki kez aç → sahibinde görüntülenme **1** kalmalı
- [ ] **D5** Başkasının kutusunda görüntülenme sayısı **görünmemeli**
- [ ] **D7** Profil → Giftbox sekmesindeki kart üzerinde görüntülenme sayısı
      doğru mu *(hep 0 gösteriyordu, içine girince doğru çıkıyordu)*
- [ ] **D8** Kart üzerindeki sayı ile giftbox'ı açınca görünen sayı **aynı** mı
- [ ] **D6** 24 saat sonra kutu haritadan düşmeli *(uzun vadeli)*

## E · Arkadaşlık

- [ ] **E1** Profil → QR'dan kendi kodunu al, diğer hesapta
      Arkadaşlar → kodu yaz → **Arkadaş Ekle**
- [ ] **E2** Karşı hesapta İstekler sekmesinde görünüyor mu
- [ ] **E3** İstek satırında **ortak arkadaş sayısı** doğru mu
- [ ] **E4** Kabul et → iki tarafta da Arkadaşlarım listesine düşüyor mu
- [ ] **E5** Yanlış kod → "Bu kodla bir hesap bulunamadı"
      *(genel hata mesajı değil)*
- [ ] **E6** Aynı kişiye ikinci istek → "İstek zaten gönderildi"
- [ ] **E7** Reddet, sonra aynı hesaptan tekrar iste →
      "Bu istek yakın zamanda reddedildi" *(7 gün bekleme)*
- [ ] **E8** Arkadaş listesi yüklenirken **boş liste değil, spinner** görünüyor mu

## F · Mesajlaşma

- [ ] **F1** Ayarlar → Mesaj istekleri → **Sadece arkadaşlar** seç
- [ ] **F2** Arkadaş olmayan bir hesaptan mesaj at → **İstekler** sekmesine
      düşmeli, gelen kutusuna düşmemeli
- [ ] **F3** Gönderen tarafta o konuşma **normal** görünmeli, istek olarak değil
- [ ] **F4** İsteği kabul et → gelen kutusuna geçiyor, rozet sıfırlanıyor mu
- [ ] **F5** **İki cihaz açıkken** mesaj at → diğerinde **yenilemeden** anında
      görünmeli
- [ ] **F6** Karşı taraf sohbeti açınca tikin **okundu**ya dönüyor mu
- [ ] **F7** Yazmaya başla → karşı tarafta "yazıyor", 3 sn durunca kayboluyor mu
- [ ] **F8** Uçak modu → mesaj gönder → ekranda **başarısız** kalmalı, kaybolmamalı
- [ ] **F9** Uçak modunu kapat, aynı mesajı tekrar gönder → **çift mesaj
      oluşmamalı**
- [ ] **F10** Sohbetten çık gir → geçmiş sunucudan geliyor, sıralama doğru mu
- [ ] **F11** Uygulamayı kapatıp aç → okunmamış sayıları doğru mu

## G · Engelleme ve güvenlik

- [ ] **G1** Bir kişiyi engelle → o kişi sana mesaj **atamamalı**
- [ ] **G2** Sen de ona atamamalısın
- [ ] **G3** Engellenen kişi profilini **görememeli**
- [ ] **G4** Engeli kaldır → arkadaşlık **geri gelmemeli**, yabancı kalmalı

## H · Hesap

- [ ] **H1** Google ile giriş → Ad Soyad + kullanıcı adı + telefon ekranı
- [ ] **H2** O ekrandan **vazgeç** → hesap **oluşmamalı**, tekrar girişte yine
      sormalı
- [ ] **H3** Alınmış bir kullanıcı adı yaz → anında "alınmış" uyarısı
- [ ] **H4** Ayarlar → Profilim → ad ve kullanıcı adı değişiyor mu
- [ ] **H5** E-posta ve telefon **salt okunur** mu
- [ ] **H6** Tema: Cihaz / Açık / Koyu üçü de çalışıyor mu
- [ ] **H7** Dil: Cihaz / Türkçe / English
- [ ] **H8** Çıkış yap → tekrar giriş sorunsuz mu
- [ ] **H9** Hesabımı Sil → Google ile doğrulama → hesap gidiyor mu
- [ ] **H10** Silinen hesabın kullanıcı adı ve telefonu **tekrar
      kullanılabilir** mi

## I · Bildirme ve moderasyon

- [ ] **I1** Başkasının giftbox'ını aç → sağ üstteki **kırmızı bayrak**
- [ ] **I2** Bayrak → **sebep listesi** açılıyor mu (spam, müstehcen, taciz…)
- [ ] **I3** Bir sebep seç → "Bildirimin alındı" ve ekran kapanıyor mu
- [ ] **I4** O giftbox **senin haritandan düşmüş** olmalı
- [ ] **I5** Aynı kutu **diğer hesapta hâlâ görünmeli**
      *(bir kişinin raporu tek başına içerik silmez)*
- [ ] **I6** Kendi kutunda bayrak **görünmemeli**
- [ ] **I7** Açamadığın (çap dışı) bir kutuda bayrak **görünmemeli**
      *(görmediğin şeyi bildiremezsin)*
- [ ] **I8** Üç ayrı hesaptan aynı kutuyu bildir → kutu **herkesin**
      haritasından düşmeli, sahibi hariç

## J · Arka plan işleri

- [ ] **J1** 24 saati dolan giftbox haritadan düşüyor mu *(uzun vadeli)*
- [ ] **J2** Bir giftbox oluştururken yarıda bırak (fotoğraf seçip vazgeç) →
      ertesi gün sunucuda artık dosya kalmamalı *(gözle görülmez, sadece bilgi)*

## K · Yenileme

- [ ] **K1** Haritada sol üstte menünün yanında **yenile** düğmesi var mı
- [ ] **K2** Bas → dönen gösterge çıkıp duruyor mu, markerlar **kaybolmadan**
      tazeleniyor mu
- [ ] **K3** Haritayı açık bırak, ikinci cihazdan giftbox bırak → **1 dakika
      içinde** kendiliğinden görünmeli
- [ ] **K4** Keşfet sayfasında sağ üstte yenile düğmesi
- [ ] **K5** Aşağı çekip bırakma **her listede** çalışıyor mu:
      Mesajlar (iki sekme), Arkadaşlar (iki sekme), Profil (üç sekme), Keşfet
- [ ] **K6** **Boş** bir listede de aşağı çekilebiliyor mu
      *(eskiden boşken hiçbir şey olmuyordu)*

## L · Arkadaş listesi işlemleri

- [ ] **L1** Arkadaşlık isteğinde **yeşil tik** → istek kabul, "Arkadaş eklendi"
      *(bu düğme hiç bağlı değildi)*
- [ ] **L2** **Çarpı** → istek reddediliyor, satır listeden çıkıyor mu
- [ ] **L3** İki tarafta da listeler doğru güncelleniyor mu
- [ ] **L4** Arkadaş satırında **Mesaj** → o kişiyle sohbet açılıyor mu
      *(eskiden var olmayan bir sohbete gidiyordu)*
- [ ] **L5** Mesaj yazmadan geri çık → Mesajlar listesinde **boş bir sohbet
      görünmemeli**
- [ ] **L6** Arkadaş satırında **üç nokta** → Arkadaşlıktan çıkar / Bildir /
      Engelle
- [ ] **L7** Arkadaşlıktan çıkar → onay soruyor, sonra liste güncelleniyor mu
- [ ] **L8** Üç noktadan **Bildir** → sebep listesi açılıyor mu

## M · Profil ve gezinme

- [ ] **M1** Giftbox aç → oluşturanın fotoğrafına dokun → **profili açılıyor mu**
      *(eskiden gri ekran geliyordu)*
- [ ] **M2** O profilde: fotoğraf, kullanıcı adı, açık giftbox sayısı
- [ ] **M3** Profilde durumuna göre tek düğme: **Arkadaş Ekle** / İstek
      gönderildi / **Kabul et** / **Mesaj**
- [ ] **M4** Sağ üstteki üç noktadan **Bildir** ve **Engelle**
- [ ] **M5** Engelle → profil kapanıyor ve listelerden düşüyor mu
- [ ] **M6** Sohbette **karşı tarafın adına dokun** → profili açılıyor mu
- [ ] **M7** Arkadaş listesinde satıra dokun → profili açılıyor mu
- [ ] **M8** Kendi profilinde **Arkadaş** sayısı artık doğru mu
      *(sürekli 0 görünüyordu)*
- [ ] **M9** Kendi profilinde **Giftbox** sayısı açık kutularını sayıyor mu
- [ ] **M10** Sayılar aşağı çekince tazeleniyor mu

## N · Sohbet: durum, tepki, silme

- [ ] **N1** Birine ilk kez mesaj at → başlıkta **adı ve fotoğrafı** görünüyor mu
      *(eskiden "?" ve "Çevrimdışı" yazıyordu)*
- [ ] **N2** Karşı taraf uygulamayı açıkken **"çevrimiçi"** yazıyor mu
- [ ] **N3** Karşı taraf kapalıyken **hiçbir şey yazmamalı**
      *(bilinmeyeni "çevrimdışı" diye sunmuyoruz)*
- [ ] **N4** Mesaj gönder → tek tik; karşı taraf açınca **çift tik renk
      değiştiriyor** mu
- [ ] **N5** Mesajı **sağa kaydır** → yanıtlama açılıyor mu
      *(yanıt artık uzun basmada değil)*
- [ ] **N6** Mesaja **uzun bas** → hızlı emoji satırı açılıyor mu
- [ ] **N7** Bir emoji seç → baloncuğun altında görünüyor mu
- [ ] **N8** Karşı tarafta **anında** beliriyor mu
- [ ] **N9** Aynı emojiye tekrar bas → tepki kalkıyor mu
- [ ] **N10** Başka bir emoji seç → **iki tane olmuyor**, değişiyor
- [ ] **N11** Emojiye dokun → kendi tepkini kaldırıyor mu
- [ ] **N12** Uzun basınca açılan sayfada **Yanıtla** seçeneği de var mı

## O · Okunmamış sayaçlar

- [ ] **O1** Sohbet listesinde okunmamış mesajda **yuvarlak rozet** var mı
- [ ] **O2** Alt menüde **Mesajlar** ikonunun üstünde toplam sayı çıkıyor mu
- [ ] **O3** Sohbeti aç → rozet sıfırlanıyor mu
- [ ] **O4** 99'dan fazla okunmamış varsa **99+** yazıyor mu *(zor test)*
- [ ] **O5** İstekler sekmesindeki sayı doğru mu

## P · Sohbet silme

- [ ] **P1** Sohbet listesinde bir satıra **uzun bas** → Sohbeti sil çıkıyor mu
- [ ] **P2** Sil → onay soruyor, sonra listeden çıkıyor mu
- [ ] **P3** **Karşı tarafta sohbet duruyor mu** *(silme tek taraflı)*
- [ ] **P4** Karşı taraf yeni mesaj atınca sohbet geri geliyor mu
- [ ] **P5** Geri gelen sohbette **sadece silmeden sonraki** mesajlar var mı

## Q · Tikler, okundu ve gelen mesaj bildirimi

**Açık temada test et** — hata sadece orada görünüyordu.

- [ ] **Q1** Mesaj gönder → karşı taraf kapalıyken **tek tik**
- [ ] **Q2** Karşı taraf uygulamayı açınca → **çift tik** (hâlâ soluk)
- [ ] **Q3** Karşı taraf sohbeti açınca → çift tik **maviye** dönüyor mu
- [ ] **Q4** Üç durum açık temada birbirinden ayırt edilebiliyor mu
      *(asıl hata: kırmızı baloncukta kırmızı tik görünmüyordu)*
- [ ] **Q5** Koyu temada da üçü ayırt ediliyor mu

**Okundu artık hak edilmeli**

- [ ] **Q6** Karşı taraf sohbeti **hiç açmadan** mesaj alırsa tik mavi
      **olmamalı**
- [ ] **Q7** Karşı taraf sohbeti bir kez açıp **çıktıktan sonra** yeni mesaj →
      hâlâ mavi olmamalı *(bildirdiğin asıl hata buydu)*
- [ ] **Q8** Karşı taraf gelen kutusunu açar ama sohbete girmezse → çift tik
      evet, mavi hayır
- [ ] **Q9** Karşı taraf sohbet açıkken telefonu kilitler, sen mesaj atarsın →
      mavi olmamalı; kilidi açınca mavi olmalı
- [ ] **Q10** Karşı tarafta okunmamış rozeti sohbete girmeden **duruyor** mu

**Gelen mesaj bildirimi**

- [ ] **Q11** Başka sekmedeyken mesaj gelince **kişi adı + mesaj metni**
      kartı çıkıyor mu
- [ ] **Q12** Kartta kişinin **fotoğrafı** var mı
- [ ] **Q13** Karta dokununca o sohbet açılıyor mu
- [ ] **Q14** Zaten o sohbet açıkken kart **çıkmıyor** mu
- [ ] **Q15** Başka bir sohbetteyken gelen mesaj için kart çıkıyor mu
- [ ] **Q16** Yabancıdan gelen ilk mesajda kartta **"mesaj isteği"** etiketi
- [ ] **Q17** Birisi mesajına **tepki** bıraktığında kart **çıkmıyor** mu
      *(tepki bildirim değildir)*
- [ ] **Q18** Uygulama arka plandayken kart çıkmıyor, ama açınca rozet doğru mu
- [ ] **Q19** Arka arkaya iki mesaj gelirse ikisi de kart olarak görünüyor mu

## R · Sohbet içi davranış

**Sohbet içindeyken (kritik)**

- [ ] **R1** Sohbetin içindeyken karşıdan mesaj gelince **üstten kart
      çıkmamalı** *(bildirdiğin hata)*
- [ ] **R2** Aynı anda karşı tarafta tik **maviye dönmeli** — sen bakıyorsun
- [ ] **R3** Sohbetten çık, mesaj gelsin → şimdi kart **çıkmalı**, tik mavi
      **olmamalı**
- [ ] **R4** Sohbetin üstüne profil aç, mesaj gelsin → kart çıkmalı
      *(sohbet artık görünmüyor)*
- [ ] **R5** İki sohbet arasında gidip gel → hangisi üstteyse o okundu sayılmalı

**Açılış ve kaydırma**

- [ ] **R6** Sohbete girince **en alta** açılıyor mu, kaydırmadan
- [ ] **R7** Uzun bir sohbette de doğrudan en sonda mı açılıyor
- [ ] **R22** Mesaj **gönderince** en alta geliyor mu
- [ ] **R23** Mesaj **gelince** en alta geliyor mu
- [ ] **R24** Klavye açılınca en alttaki mesaj görünür kalıyor mu
- [ ] **R25** Geçmişi okumak için yukarı kaydır, sonra yeni mesaj gelsin →
      **zorla aşağı atmamalı** *(okuduğun yerden koparmamalı)*

**Tarih ayraçları**

- [ ] **R8** Sohbetin en üstünde ortalanmış bir tarih etiketi var mı
- [ ] **R9** Bugünkü mesajların üstünde **Bugün**
- [ ] **R10** Dünkü mesajların üstünde **Dün**
- [ ] **R11** Son bir hafta içindekilerde **gün adı** (Pazartesi, Salı…)
- [ ] **R12** Daha eskilerde tarih *(31 Aralık 2025 gibi)*
- [ ] **R13** Dili İngilizce yap → Today / Yesterday / Monday / December

**Yanıtlama**

- [ ] **R14** Mesajı sağa kaydır → yanıt kutusu açılıyor **ve klavye
      kendiliğinden geliyor** mu
- [ ] **R15** Yanıtı iptal edince kutu kapanıyor mu

**Tepkiler**

- [ ] **R16** Tepki baloncuğun **alt kenarına yapışık küçük** bir rozet mi
      *(baloncuğu genişletip koca bir daire olmamalı)*
- [ ] **R26** Kısa bir mesaja tepki bırak → baloncuk **genişlememeli**
- [ ] **R17** Kendi tepkin marka renkli çerçeveyle ayrışıyor mu
- [ ] **R18** İkiniz de **aynı** emojiyi bırakın → tek rozet, sağ altında **2**
- [ ] **R19** Farklı emoji bırakın → **iki ayrı** yuvarlak rozet
- [ ] **R20** Kendi rozetine dokun → tepkin kalkıyor mu
- [ ] **R21** Sadece karşı tarafın bıraktığı rozete dokun → **hiçbir şey
      olmamalı** *(senin kaldıracağın bir şey değil)*

## S · Başkasının profili ve açılmış giftbox'lar

**Profil**

- [ ] **S1** Bir kişinin profilini aç → kendi profilin gibi **üç sayı** var mı:
      Gönderi · Arkadaş · Giftbox
- [ ] **S2** Arkadaş sayısı doğru mu *(sadece Giftbox sayısı görünüyordu)*
- [ ] **S3** Arkadaşsanız **Mesaj** ve **Arkadaşlıktan çıkar** düğmeleri
      **yan yana** mı
- [ ] **S4** Arkadaş değilseniz tek düğme tam genişlikte mi
- [ ] **S5** Dar bir ekranda düğme yazıları taşmıyor mu
- [ ] **S6** Sayıların altında Giftbox'ların haritada bulunacağını söyleyen bir
      açıklama var mı
- [ ] **S7** Profile giftbox'tan, sohbetten ve arkadaş listesinden gidince
      **hepsi aynı ekranı** açıyor mu

**Açılmış giftbox'lar**

- [ ] **S8** Bir giftbox aç, geri dön → **haritadan düşmüş** olmalı
- [ ] **S9** Keşfet sekmesinde de görünmemeli
- [ ] **S10** Aynı kişinin **arka arkaya** bıraktığı ikinci giftbox artık
      açılabiliyor mu *(bildirdiğin hata)*
- [ ] **S11** Aynı noktadaki iki giftbox haritada **ayrı ayrı** dokunulabiliyor
      mu
- [ ] **S12** Kendi giftbox'ların kendi haritandan **düşmemeli**
- [ ] **S13** Başkasının açtığı bir kutu **senin** haritanda durmalı

## T · Güvenlik, izin ve gizlilik

**Arkadaşlık durumu her seferinde sorulur**

- [ ] **T1** Arkadaşın olan birinin giftbox'ını aç → düğme **Arkadaş Ekle**
      dememeli, zaten arkadaşsınız
- [ ] **T2** Arkadaş olmayan birinin kutusunda **Arkadaş Ekle** çıkmalı
- [ ] **T3** İstek gönderdiysen **Bekliyor** görünmeli
- [ ] **T4** Profile her girişte durum yeniden sorulmalı: bir cihazda arkadaşlıktan
      çık, diğerinde profili aç → güncel görünmeli

**Arayüz**

- [ ] **T5** Profildeki ikinci düğme artık sadece **Çıkar** yazıyor mu
- [ ] **T6** Onay penceresinde tam cümle duruyor mu
- [ ] **T7** Kendi profilinde **Arkadaş Ekle** düğmesi **kalkmış** olmalı
- [ ] **T8** Haritada zilin **solunda** kişi-ekle ikonu var mı, arkadaşlar
      sayfasını açıyor mu

**Mesaj izni**

- [ ] **T9** Arkadaş olmayan birine mesaj at → **bir tane** gidiyor
- [ ] **T10** İkinci mesajı yazmaya çalış → **yazma kutusu yok**, yerinde
      "isteğin iletildi" notu var
- [ ] **T11** Karşı taraf kabul edince kutu **geri geliyor** mu
- [ ] **T12** Birini arkadaşlıktan çıkar + o kişi "sadece arkadaşlar" ayarında →
      sohbete gir → kutu gizli, **"Arkadaş değilsiniz…"** notu
- [ ] **T13** Bu kontrol sohbete **her girişte** yapılıyor mu *(uygulamayı
      kapatıp açmadan)*
- [ ] **T24** Tekrar arkadaş olun → kutu **geri gelmeli**
- [ ] **T25** Bir mesaj isteğini **kabul et**, sonra o kişiyi arkadaşlıktan
      çıkar → sohbet **açık kalmalı** *(kabul etmek bir söz verir)*

**Giftbox'tan mesaj**

- [ ] **T26** Bir giftbox aç → **Mesaj Gönder** → doğru kişiyle sohbet
      açılıyor mu *(sabit bir örnek sohbete gidiyordu)*
- [ ] **T27** O sohbette kişinin **adı ve fotoğrafı** doğru mu *("?" değil)*
- [ ] **T28** Oradan mesaj gönderilebiliyor mu

**Silinen sohbet**

- [ ] **T29** Sohbeti sil → profilinden **Mesaj**'a bas → eski mesajlar
      **geri gelmemeli** *(bildirdiğin hata)*
- [ ] **T30** O sohbette kişinin adı ve fotoğrafı doğru mu
- [ ] **T31** Yeni mesaj gönder → yalnızca yeni mesajlar görünmeli

**Engelleme**

- [ ] **T14** Birini engelle → arkadaşlıktan **otomatik çıkıyor** mu
- [ ] **T15** Engellinin sohbetinde yazma kutusu yok
- [ ] **T16** Engellinin **profil fotoğrafı görünmüyor** mu (boş kullanıcı
      ikonu)
- [ ] **T17** Engellinin profiline **gidilemiyor** mu
- [ ] **T18** Engelli kişi sana mesaj atamıyor mu

**Çevrimiçi görünürlük**

- [ ] **T19** Ayarlar → Gizlilik → **Çevrimiçi görün** anahtarı var mı
- [ ] **T20** Kapat → karşı taraf seni **çevrimiçi görmemeli**
- [ ] **T21** Kapalıyken **sen de** kimseyi çevrimiçi görmemelisin
- [ ] **T22** Aç → iki yönde de geri gelmeli
- [ ] **T23** Uygulamayı kapatıp aç → ayar **hatırlanıyor** mu

## U · İzin iptali, canlı durum ve sekme yenilenmesi

**Kabul geri alınabilir bir izindir (kritik)**

- [ ] **U1** Mesaj isteğini kabul et, yazışın → arkadaş olun → **arkadaşlıktan
      çıkar** ("sadece arkadaşlar" ayarındayken) → karşı taraf **artık
      yazamıyor** *(bildirdiğin hata — kabul edilmiş sohbet açık kalıyordu)*
- [ ] **U2** Karşı tarafın **açık duran** sohbetinde yazma kutusu **soketle
      anında** kayboluyor mu (ekranı kapatıp açmadan)
- [ ] **U3** Kabul ettiğin bir sohbeti **sil** → karşı taraf yazamıyor
- [ ] **U4** Engelle → engeli kaldır → eski kabul **hortlamıyor**, yabancı
      kuralları geçerli
- [ ] **U5** Politikası "Herkes" olan birinde bunların hiçbiri kapanmıyor
      *(yanlış pozitif yok)*
- [ ] **U6** Kapalı sohbette gönderme denenirse genel hata değil, kutunun
      yerini **"Arkadaş değilsiniz…"** notu alıyor

**Giftbox'ta canlı arkadaşlık durumu**

- [ ] **U7** İstek at → kabul et → arkadaşlıktan çıkar → aynı kişinin **yeni**
      giftbox'ını aç → düğme **Arkadaş Ekle** *(eskiden "istek gönderildi"
      kalıyordu)*
- [ ] **U8** Karşı taraf isteğini kabul ederse, açık giftbox'ta düğme
      kendini güncelliyor mu

**Rozet**

- [ ] **U9** Sana arkadaşlık isteği gelince haritadaki **user+** ikonunda
      kırmızı nokta **anında** yanıyor mu (soket)
- [ ] **U10** İstekleri cevaplayınca nokta sönüyor mu
- [ ] **U11** Uygulamayı yeniden açınca da doğru mu

**Sekme yenilenmesi**

- [ ] **U12** Mesajlar sekmesine her dönüşte liste tazeleniyor mu
- [ ] **U13** Keşfet'e her dönüşte liste tazeleniyor mu
- [ ] **U14** Profile her dönüşte sayılar tazeleniyor mu
- [ ] **U15** Harita sekmesi **kendi zamanlayıcısında** kalıyor (geçişte ekstra
      yenileme yok)
- [ ] **U16** Arkadaşlar sayfası her açılışta tazeleniyor mu

## V · İstek akışı, sil / eşleşmeyi kaldır

**Sohbet açmak istek göndermek değil**

- [ ] **V1** Giftbox → **Mesaj Gönder** → yazma kutusu **açık** geliyor mu
      *(eskiden anında "isteğin iletildi" diyordu)*
- [ ] **V2** Bir şey yaz, gönder → **istek gönderildi** durumuna geçiyor mu
- [ ] **V3** İkinci mesaj yazılamıyor mu (kutu gizli, "isteğin iletildi" notu)
- [ ] **V4** Sohbetten çık, tekrar gir → **yeni istek açılmıyor**, hâlâ
      bekliyor
- [ ] **V5** Karşı taraf kabul edince kutu geri geliyor mu

**Sohbeti sil (hafif olan)**

- [ ] **V6** Sohbet satırına **uzun bas** → iki seçenek: **Sohbeti sil** ve
      **Eşleşmeyi kaldır**
- [ ] **V7** *Sohbeti sil* → sende siliniyor
- [ ] **V8** Karşı taraf **hâlâ yazabiliyor** *(eskiden onu da kesiyordu)*
- [ ] **V9** Karşı taraf yazınca sohbet geri geliyor, sadece yeni mesajlarla

**Eşleşmeyi kaldır (ağır olan)**

- [ ] **V10** *Eşleşmeyi kaldır* → onay penceresi ne olacağını açıklıyor mu
- [ ] **V11** Sonrasında karşı taraf **yazamıyor** — ayarın ne olursa olsun,
      **"Herkes"te bile** *(bildirdiğin açık: politikaya bağlıydı, artık
      kişiye özel kesin bir red)*
- [ ] **V12** Karşı tarafın açık duran sohbetinde kutu **anında** kayboluyor mu
- [ ] **V13** İsteği **gönderen** taraf kendi sohbetini silerse alıcının izni
      **geri alınmıyor** *(iptal etmek ile geri almak farklı)*
- [ ] **V18** Arkadaşken eşleşmeyi kaldır → **arkadaşlık da bitiyor** mu
- [ ] **V19** Kaldırılan kişi sohbete tekrar girse de yazamıyor mu
- [ ] **V20** Geri dönüş: **sen** ona yazarsan sohbet yeniden açılıyor mu
- [ ] **V21** Geri dönüş: yeniden **arkadaş olursanız** yazışma açılıyor mu

**Kaydırarak erişim**

- [ ] **V14** Sohbet satırını **sola kaydır** → sağda iki ikon beliriyor mu
      (çöp kutusu + bağlantı kesme)
- [ ] **V15** Yarıya kadar kaydırıp bırak → açık ya da kapalı konuma
      **oturuyor** mu, arada kalmıyor mu
- [ ] **V16** Çöp kutusu ikonu = Sohbeti sil, kesme ikonu = Eşleşmeyi kaldır
- [ ] **V17** Panel açıkken satıra dokunmak sohbeti açmıyor mu

## W · Gizlilik ekranı

**Erişim ve düzen**

- [ ] **W1** Ayarlar → Gizlilik bölümünde **Engellenenler ve kaldırılan
      eşleşmeler** satırı var mı
- [ ] **W2** Açılınca **iki sekme**: Engellenenler · Kaldırılan eşleşmeler
- [ ] **W3** Her satırda solda **avatar**, yanında ad ve @kullanıcı adı,
      sağda işlem düğmesi
- [ ] **W4** Avatara dokununca tam ekran açılıyor mu
- [ ] **W5** Uzun ad/kullanıcı adı taşmıyor, üç noktayla kısalıyor mu

**Arama**

- [ ] **W6** Üstteki arama kutusu **ada** göre süzüyor mu
- [ ] **W7** **@kullanıcı adına** göre de süzüyor mu
- [ ] **W8** Arama iki sekmede de çalışıyor mu
- [ ] **W9** Temizle (×) düğmesi listeyi geri getiriyor mu

**Yenileme**

- [ ] **W10** Aşağı çekip bırakma iki sekmede de çalışıyor mu
- [ ] **W11** **Boş** listede de çekilebiliyor mu
- [ ] **W12** Ekrana her girişte liste kendini tazeliyor mu

**Engeli kaldırma**

- [ ] **W13** Birini engelle → listede beliriyor mu
- [ ] **W14** **Engeli kaldır** → onay penceresi ne olacağını söylüyor mu
- [ ] **W15** Sonrasında listeden çıkıyor mu
- [ ] **W16** O kişi sana tekrar yazabiliyor mu
- [ ] **W17** Arkadaşlığınız **geri gelmiyor** mu *(onay penceresi bunu
      söylüyor)*

**Eşleşmeyi geri açma**

- [ ] **W18** Bir eşleşmeyi kaldır → ikinci sekmede beliriyor mu
- [ ] **W19** **Geri aç** → listeden çıkıyor mu
- [ ] **W20** Sohbet **gelen kutusuna dönüyor** mu
- [ ] **W21** Karşı taraf tekrar yazabiliyor mu — ayarın "sadece
      arkadaşlar" olsa bile *(geri açmak kabul etmektir)*
- [ ] **W22** Karşı tarafın açık sohbetinde yazma kutusu **anında** geri
      geliyor mu

---

## X · Gönderiler

### Paylaşma
- [ ] **X1** Profil → sağ üstteki **+** ikonu yeni gönderi ekranını açıyor
- [ ] **X2** "Galeriden seç" birden fazla fotoğraf seçtiriyor *(en fazla 10)*
- [ ] **X3** "Fotoğraf çek" kamerayı açıyor
- [ ] **X4** Seçilen **her** fotoğraf kırpma ekranından geçiyor — hiçbiri
      doğrudan yüklenmiyor
- [ ] **X5** Kırpma ekranı **4:5** çerçeve gösteriyor, üçler ızgarası var,
      sürükle + iki parmakla yakınlaştır çalışıyor
- [ ] **X6** Kırpmayı iptal etmek **sadece o fotoğrafı** atıyor, diğerleri
      duruyor
- [ ] **X7** Çoklu seçimde başlıkta "2/5" sayacı görünüyor
- [ ] **X8** Küçük resmi basılı tutup sürükleyerek sıra değiştirilebiliyor
- [ ] **X9** Açıklama en fazla 2200 karakter
- [ ] **X10** "Paylaş" sonrası ızgara **anında** yenileniyor ve profildeki
      **Gönderi sayısı** artıyor
- [ ] **X11** Fotoğraf seçmeden "Paylaş" pasif

### Izgara görünümü
- [ ] **X12** 3 sütun, 2px boşluk, **tüm kareler aynı boyda** (kare)
- [ ] **X13** Karışık en/boy oranı **yok** — hiçbir kare diğerinden uzun değil
- [ ] **X14** Birden fazla fotoğraflı gönderide sağ üstte katman ikonu var
- [ ] **X15** Hiç gönderi yokken boş durum + "İlk gönderini paylaş" düğmesi
- [ ] **X16** Aşağı çekince yenileniyor
- [ ] **X17** 24'ten fazla gönderi varsa aşağı kaydırınca sonraki sayfa
      kendiliğinden yükleniyor

### Detay
- [ ] **X18** Kareye dokununca gönderi detayı açılıyor
- [ ] **X19** Sol üstte **avatar + kullanıcı adı**, dokununca profile gidiyor
- [ ] **X20** Sağ üstte başkasının gönderisinde **bayrak** ikonu
- [ ] **X21** Kendi gönderimde sağ üstte **⋯** ve içinde "Gönderiyi sil"
- [ ] **X22** Fotoğraf **4:5**, çoklu gönderide kaydırılıyor, altta noktalar
      ve sağ üstte "2/5" var
- [ ] **X23** Sol altta kalp, yanında beğeni sayısı

### Beğeni
- [ ] **X24** Fotoğrafa **çift dokunma** → ortada büyük kalp animasyonu
- [ ] **X25** Çift dokunma **sol alttaki kalbi de** dolduruyor (yaylanma
      animasyonuyla)
- [ ] **X26** Zaten beğenilmiş bir fotoğrafa çift dokunma animasyonu
      oynatıyor ama **beğeniyi geri almıyor** ve sayıyı artırmıyor
- [ ] **X27** Sol alttaki kalbe dokunma beğeniyor / dolu kalbe dokunma geri
      alıyor
- [ ] **X28** Sayı **anında** değişiyor, sunucu beklenmiyor
- [ ] **X29** Uçak modunda beğen → kalp eski haline dönüyor ve hata çıkıyor
- [ ] **X30** Detaydan çıkınca ızgaradaki durum tutarlı *(geri dönüp tekrar
      girince aynı)*
- [ ] **X31** Uygulamayı kapatıp açınca beğendiklerin **hâlâ dolu**

### Bildirme ve moderasyon *(mağaza şartı)*
- [ ] **X32** Bayrak → sebep listesi → gönderiliyor
- [ ] **X33** Bildirdiğin gönderi **senin için** listeden kayboluyor
- [ ] **X34** Aynı gönderiyi 3 **farklı** kişi bildirince otomatik kalkıyor —
      sahibi dahil kimse göremiyor
- [ ] **X35** Kendi gönderini bildiremiyorsun

### Sınırlar ve engel
- [ ] **X36** Günde 50 gönderi sınırı — dolunca açıklayıcı mesaj çıkıyor
- [ ] **X37** Gönderi silmek sınırı geri kazandırmıyor
- [ ] **X38** Engellediğin kişinin gönderileri profilinde **görünmüyor**
- [ ] **X39** Seni engelleyenin gönderisini açamıyor ve beğenemiyorsun
- [ ] **X40** Başkasının profilinde gönderi ızgarası var, giftbox'ları yok
      *(giftbox haritada bulunur yazısı duruyor)*

### İzinler *(mağaza şartı)*
- [ ] **X41** iOS'ta ilk galeri erişiminde açıklama metni gönderilerden de
      bahsediyor
- [ ] **X42** Android 13+ fotoğraf seçicide **izin sorulmuyor** (sistem
      seçicisi)
- [ ] **X43** Kamera izni reddedilirse uygulama çökmüyor, hata mesajı çıkıyor

## Y · Harita: gruplama ve kendi giftbox'ların

### Kendi kutuların haritada yok
- [ ] **Y1** Giftbox bıraktıktan sonra haritada **kendi kutunu görmüyorsun**
- [ ] **Y2** Aynı kutu profilindeki Giftbox sekmesinde **duruyor**
- [ ] **Y3** Profildeki kutuda görüntülenme sayısı doğru
- [ ] **Y4** Yarıçapının **dışında** bıraktığın bir kutu bile profilinde
      görünüyor *(harita 1 km ile sınırlı, bu liste değil)*
- [ ] **Y5** Karşı taraf senin kutunu haritasında görüyor
- [ ] **Y6** Alt bantta ("en yakın giftbox") kendi kutun **çıkmıyor**
- [ ] **Y7** Profile her girişte ve aşağı çekince liste yenileniyor

### Gruplama ve dairesel menü
- [ ] **Y8** Aynı noktadan bırakılmış 2+ giftbox tek bir **grup pini** olarak
      görünüyor
- [ ] **Y9** Rozet **5'e kadar sayıyor**, fazlası **5+** yazıyor
- [ ] **Y10** Gruba dokununca **dairesel menü** açılıyor — üyeler halka
      şeklinde diziliyor, arkada hafif bir karartma var
- [ ] **Y11** Halkadaki her karede giftbox işareti, kalan süre rengi ve
      **mesafe** yazıyor
- [ ] **Y12** Bir kareye dokununca o giftbox açılıyor
- [ ] **Y13** Halkada **parmağını gezdirince** hedeflenen kare büyüyor ve her
      geçişte hafif titreşim var; **bırakınca** o giftbox açılıyor
- [ ] **Y14** Menzil dışındaki bir üyeyi seçince menü kapanıp "çok uzak"
      kartı çıkıyor
- [ ] **Y15** Giftbox'ı izleyip **geri döndüğünde menü hâlâ açık** ve
      izlediğin karede **yok**
- [ ] **Y16** Menü, haritada **başka bir yere dokunana kadar kapanmıyor**
- [ ] **Y17** Grup ekran kenarındaysa halka içeri kayıyor ve gerçek yerine
      ince bir çizgi gidiyor
- [ ] **Y18** 12'den fazla üyeli gruba dokununca menü yerine **haritayı
      yakınlaştırıyor**
- [ ] **Y19** Uzaklaştırınca ayrı pinler **kendiliğinden gruplanıyor**
- [ ] **Y20** Yakınlaştırınca gruplar **kendiliğinden ayrılıyor**
- [ ] **Y21** Harita yenilenince pinler **yerinden oynamıyor / titremiyor**
- [ ] **Y22** Harita **döndürülemiyor ve eğilemiyor** *(iki parmakla çevirmeyi
      dene — bindirmelerin yeri buna bağlı)*

### Kalabalık nokta *(ateş)*
- [ ] **Y23** Bir grupta **10 veya daha fazla** giftbox varsa altında
      **alev animasyonu** yanıyor
- [ ] **Y24** 9 giftbox'ta alev **yok**
- [ ] **Y25** Alevli grubun pini de **turuncu/kor** renginde
- [ ] **Y26** Alev haritayla birlikte kayıyor, sabit kalmıyor
- [ ] **Y27** Ekranda iki alev varsa **aynı anda titremiyorlar**
- [ ] **Y28** Alev dokunmayı engellemiyor — altındaki pine basılabiliyor

### Silinen hesap
- [ ] **Y29** Hesabını silince **giftbox'ların haritadan kalkıyor**
- [ ] **Y30** Gönderilerin de kalkıyor
- [ ] **Y31** Başkalarının içeriğine dokunulmuyor
- [ ] **Y32** Aynı Google hesabıyla tekrar üye olunca harita **doğru** —
      başkalarının giftbox'ları görünüyor, hayalet yok
- [ ] **Y33** Çıkış yapıp **başka bir hesapla** girince harita, mesajlar,
      arkadaşlar ve profil **eski hesabın verisini göstermiyor**
- [ ] **Y34** Yeni giftbox beklemeye gerek yok — anında doğru

### Profil sayaçları
- [ ] **Y22** Profilde **Arkadaş** sayısına dokununca arkadaşlar ekranı
      açılıyor
- [ ] **Y23** Gönderi ve Giftbox sayıları dokunulabilir görünmüyor
      *(bir yere gitmiyorlar)*

## Z · Dokunma geri bildirimi

### Hissediliyor mu *(iPhone'da Taptic Engine)*
- [ ] **Z1** Alt menüde sekme değiştirince hafif tık
- [ ] **Z2** Ortadaki **+** düğmesinde daha belirgin bir darbe
- [ ] **Z3** Haritadaki yuvarlak düğmeler (yenile, konum, arkadaşlar)
- [ ] **Z4** Giftbox pinine ve grup pinine dokunma
- [ ] **Z5** Ayarlar satırları ve seçenek listeleri
- [ ] **Z6** Alt sayfadaki (action sheet) seçenekler — **silme/engelleme gibi
      yıkıcı olanlar daha ağır** hissettiriyor
- [ ] **Z7** Onay penceresinde "Onayla" ve "Vazgeç"
- [ ] **Z8** Aşağı çekip bırakınca (yenileme tetiklendiği an)
- [ ] **Z9** Mesaj gönderme
- [ ] **Z10** Gönderiye çift dokunup beğenme
- [ ] **Z11** Profil sekmeleri (gönderi / giftbox / kaydedilenler)
- [ ] **Z12** Uzun basma (mesaja, sohbete)

### Sonuç desenleri
- [ ] **Z13** Başarı bildirimi çıkınca **iki artan** tık
- [ ] **Z14** Hata bildirimi çıkınca **üç** tık — başarıdan ayırt edilebiliyor
- [ ] **Z15** Uyarı bildirimi **iki azalan** tık
- [ ] **Z16** Gelen mesaj bildiriminde **titreşim yok** *(senin yaptığın bir
      şeyin sonucu değil)*
- [ ] **Z17** Aynı işlem için **iki kez** titremiyor

### Ses
- [ ] **Z18** iOS'ta düğmelere dokununca kısa sistem sesi
- [ ] **Z19** Android'de **çift ses yok** *(sistem zaten çalıyor)*
- [ ] **Z20** Seçenek listelerinde her satırda ses **çıkmıyor** (tıkırtı olmaz)

### Ayarlar
- [ ] **Z21** Ayarlar → Tercihler'de "Titreşimli geri bildirim" ve "Dokunma
      sesi" anahtarları var
- [ ] **Z22** Titreşimi kapatınca **hiçbir yerde** titremiyor
- [ ] **Z23** Sesi kapatınca ses gitmiyor ama titreşim duruyor
- [ ] **Z24** Anahtarı açtığın an örnek bir geri bildirim veriyor
- [ ] **Z25** Uygulamayı kapatıp açınca ayar **hatırlanıyor**
- [ ] **Z26** iOS'ta sistem ayarlarından "Sistem Titreşimi" kapalıysa uygulama
      da titremiyor *(cihaz ayarına saygı)*

## Bilinen sınırlar

Bunlar hata değil, henüz yapılmadı:

- Sohbette **fotoğraf gönderme** backend'de hazır ama baloncukta görsel
  çizilmediği için ataç/kamera düğmeleri şimdilik kaldırıldı.
- **Push bildirim yok**: uygulama kapalıyken mesaj geldiğini telefon
  bildirimi olarak göremezsin. Sıradaki iş.
- **Açtığın giftbox'ları tekrar göremezsin**: haritadan ve Keşfet'ten
  düşüyorlar ve bir "açtıklarım" listesi yok. İstediğin buydu; ama
  yürüyüp açtığın bir şeye bir daha bakamamak canını sıkarsa, geçmiş
  sekmesi eklenebilir.
- **QR okuyucu** yok; arkadaş kodunu elle yazıyorsun.
- Tepki seçicide **"daha fazla emoji" (+) düğmesi** yok; şimdilik altı hızlı
  emoji var. Klavye açan geniş seçici, kamera işleriyle birlikte gelecek.
- Çevrimiçi göstergesi tek sunucu örneği için doğru. İkinci örnek eklenince
  Redis'e taşınması gerekecek.
- Gönderilerde **yorum** yok; yalnızca beğeni var. İstenen buydu.
- Bildirimleri inceleyecek bir **moderasyon paneli** yok; raporlar veritabanına
  düşüyor ve üç rapora ulaşan içerik kendiliğinden kalkıyor.
- iOS'un kendi **UINotificationFeedbackGenerator**'ı Flutter tarafından
  açılmıyor; başarı/uyarı/hata desenleri darbelerden bestelendi. Kulağa
  değil ele bakan bir fark, ama birebir aynısı değil — istenirse native
  kanal yazılabilir (Mac'te doğrulanması gerekir).
- **Premium** sayfası yok; dokununca "Yakında" diyor.
- Medya şu an sunucunun diskinde; Cloudflare Images anahtarları gelince
  taşınacak.
- iOS için ayrı Google Maps anahtarı gerekiyor *(mevcut anahtar Android'e
  kısıtlı)*.
- Play Store için gerçek imzalama anahtarı ve onun SHA-1'i Firebase'e
  eklenmeli.
