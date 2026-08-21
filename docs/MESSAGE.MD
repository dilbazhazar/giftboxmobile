Mevcut Flutter uygulamamda gelen mesaj bildirimlerini WhatsApp'a mümkün olduğunca benzer şekilde tasarlamanı istiyorum.

ÖNEMLİ:

* Öncelikle mevcut Flutter projemin notification altyapısını incele.
* Mevcut kullanılan paketleri, Android/iOS notification yapılarını, Firebase Cloud Messaging (FCM) kullanımını ve mevcut notification kodlarını tespit et.
* Gereksiz yere yeni paket ekleme.
* Mevcut mimariyi bozma.
* Eğer mevcut yapı yetersizse en doğru ve production-ready çözümü öner ve uygula.
* Android ve iOS davranışlarını ayrı ayrı değerlendir.

İSTEDİĞİM BİLDİRİM DAVRANIŞI:

WhatsApp'taki mesaj bildirimlerine mümkün olduğunca yakın bir yapı istiyorum.

ÖRNEK 1 — TEK MESAJ:

Bir kullanıcıdan mesaj geldiğinde notification şu mantıkta görünmeli:

[ KULLANICI AVATARI ]

Ali
Merhaba, nasılsın?

Burada:

* Avatar olarak mesajı gönderen kişinin avatar/iconu gösterilsin.
* Notification başlığı gönderen kişinin adı olsun.
* Notification içeriği gönderilen mesaj olsun.
* Avatar mümkünse notification sisteminin desteklediği kişi/large icon alanında gösterilsin.
* Notification uygulamanın kendi iconundan ziyade mümkün olduğunca gönderen kişiyi temsil etsin.

ÖRNEK 2 — AYNI KİŞİDEN ARKA ARKAYA MESAJLAR:

Ali:
"Merhaba"

Ali:
"Nasılsın?"

Ali:
"Bugün müsait misin?"

Bu durumda 3 ayrı bağımsız notification göstermek istemiyorum.

WhatsApp benzeri şekilde bunları GRUPLAMAK istiyorum.

Notification mümkün olduğunca şu mantıkta görünmeli:

Ali
3 yeni mesaj

veya Android'in MessagingStyle desteği uygunsa:

Ali
Merhaba
Nasılsın?
Bugün müsait misin?

Mesajlar notification içinde ayrı mesajlar olarak gösterilebilsin.

ÖNEMLİ:
Sadece aynı kişiden gelen ARKA ARKAYA mesajları aynı notification conversation/thread içerisinde grupla.

Örneğin:

Ali → Merhaba
Ali → Nasılsın?
Mehmet → Selam
Ali → Akşam görüşürüz

Burada Ali'nin ilk iki mesajı bir grup olabilir, Mehmet ayrı bir grup olmalı, daha sonra gelen Ali mesajı ise yeni bir mesaj olarak mevcut Ali conversation/thread mantığına eklenmeli.

Yani tüm Ali mesajlarını geçmişten beri tek bir notification altında sonsuza kadar birleştirme.

CONVERSATION MANTIĞI:

Her kullanıcı için mümkünse stabil bir conversation/thread ID kullan.

Örneğin:

conversationId = senderId

veya uygulamadaki mevcut chat/conversation ID.

Aynı conversationId üzerinden gelen mesajlar aynı notification conversation içerisinde güncellenebilsin.

Yeni mesaj geldiğinde eski notification'ı çöpe atıp tamamen yeni notification oluşturmak yerine mümkün olduğunca mevcut notification'ı UPDATE ET.

ANDROID:

Android tarafında WhatsApp benzeri mesaj notification'ı için mümkünse:

NotificationCompat.MessagingStyle

ve uygun Android conversation/people API'lerini kullan.

Android'in desteklediği şekilde:

* Person
* avatar/icon
* sender name
* MessagingStyle
* individual messages
* conversation/thread
* notification group
* notification channel
* unread message count

özelliklerini değerlendir.

Android'in farklı sürümlerinde davranış değişebileceği için minimum desteklenen Android sürümümüzü dikkate al.

Eğer Flutter paketi üzerinden MessagingStyle tam olarak mümkün değilse:

* mevcut paket ile yapılabilecekleri belirle,
* gerekirse Android native Kotlin tarafına küçük bir bridge yaz,
* Flutter'dan native notification metodunu çağır,
* bunu production-ready şekilde yap.

IOS:

iOS tarafında Android'deki MessagingStyle'ın birebir aynısını varsayma.

iOS'ta:

* notification title
* body
* avatar/profile image
* threadIdentifier
* mutable-content / Notification Service Extension gerekiyorsa
* communication notification özellikleri
* notification grouping

gibi desteklenen özellikleri değerlendir.

iOS'un desteklediği ölçüde WhatsApp benzeri conversation grouping yap.

Android'de bulunan bir özelliği iOS'ta varmış gibi simüle etmeye çalışma.

FIREBASE / FCM:

Uygulama FCM kullanıyorsa mevcut FCM payload yapısını incele.

Notification payload ile data payload arasındaki farkı dikkate al.

Mesaj bildirimlerinde mümkünse DATA-ONLY payload kullanıp notification'ı uygulamanın kendisinin oluşturmasını değerlendir.

Örneğin backend'den mantıksal olarak şu bilgiler gelebilir:

{
"type": "message",
"messageId": "...",
"senderId": "...",
"senderName": "Ali",
"senderAvatar": "...",
"conversationId": "...",
"message": "Merhaba",
"timestamp": "...",
"badge": 3
}

Ancak mevcut backend yapımı bozma.

Mevcut payload yapısını incele ve ona göre adapte ol.

AVATAR:

Gönderen kişinin avatarı URL üzerinden geliyorsa:

* Avatar URL'den indirilebilmeli.
* Notification için uygun bitmap/image formatına dönüştürülmeli.
* Cache mekanizması kullanılmalı.
* Her notification geldiğinde aynı avatar tekrar indirilmemeli.
* Avatar indirilemezse fallback avatar kullanılmalı.
* Network hatası notification'ın gösterilmesini engellememeli.

Eğer uygulamada kullanıcıların avatar/icon sistemi zaten varsa onu kullan.

Özellikle benim uygulamamda kullanıcıların özel avatar/iconları olabileceğini dikkate al.

BİLDİRİM TIKLAMA DAVRANIŞI:

Notification'a tıklandığında doğrudan ilgili conversation/chat ekranı açılmalı.

Örneğin:

Ali'den mesaj geldi
↓
Notification'a tıklandı
↓
ChatScreen
↓
conversationId = ilgili conversation

uygulamaya aktarılmalı.

Uygulama:

* foreground
* background
* terminated/killed

durumlarının tamamında doğru davranmalı.

GRUPLAMA:

Birden fazla kişiden mesaj geldiğinde bunların birbirine karışmasını istemiyorum.

Örneğin:

Ali:
Merhaba
Nasılsın?

Mehmet:
Selam

Ayşe:
Merhaba

Ali:
Akşam müsait misin?

Her kullanıcının/conversation'ın notification grouping mantığı doğru çalışmalı.

Android'de notification group key ve conversationId kullanımını değerlendir.

Ayrıca notification drawer'da mümkün olduğunca temiz ve WhatsApp benzeri bir görünüm oluştur.

BADGE:

Uygulama iconundaki okunmamış mesaj sayısını mümkün olduğunca doğru yönet.

Örneğin:

Ali → 2 mesaj
Mehmet → 3 mesaj

Toplam unread = 5

Notification badge mümkünse 5 olarak gösterilsin.

Mevcut uygulamadaki unread message sistemini bozma.

DUPLICATE MESAJ:

Aynı messageId iki kere push edilirse iki notification mesajı oluşturulmasın.

messageId bazlı duplicate kontrolü yap.

Örneğin:

messageId = abc123

aynı abc123 tekrar gelirse:

* yeni mesaj ekleme
* notification'ı tekrar oluşturma

CACHE / STORAGE:

Notification grouping uygulama yeniden başlatıldığında da mümkün olduğunca tutarlı çalışmalı.

Gerekirse lokal olarak:

* conversationId
* senderId
* lastMessageId
* messages
* unreadCount

gibi minimum gerekli notification state'i sakla.

Ancak gereksiz veri tutma.

GÜVENLİK:

Notification içeriğinde hassas veri konusunda mevcut uygulamanın yapısını dikkate al.

Backend'den gelen kullanıcı verilerini doğrudan güvenilir kabul etme.

AVATAR URL ve payload değerlerini güvenli şekilde işle.

KOD MİMARİSİ:

Kodun tamamını tek bir dosyaya doldurma.

Mümkünse şu tarz temiz bir yapı oluştur:

NotificationService
├── FirebaseNotificationService
├── AndroidNotificationService
├── IOSNotificationService
├── NotificationGroupingService
├── NotificationAvatarService
└── NotificationStateService

Mevcut projenin mimarisine göre isimleri değiştirebilirsin.

AMAÇ:

Sonuç olarak kullanıcı şunu hissetmeli:

WhatsApp'ta biri bana mesaj attığında nasıl kişi adı + avatar + mesaj içeriği + aynı kişiden gelen mesajların gruplanması varsa, benim Flutter uygulamamda da mümkün olan en yakın native deneyimi istiyorum.

Özellikle Android'de MessagingStyle + Person + avatar + conversation grouping özelliklerini maksimum seviyede kullan.

ÖNEMLİ GELİŞTİRME KURALI:

Kod yazmaya başlamadan önce mevcut projeyi analiz et.

Bana önce:

1. Mevcut notification altyapısını
2. Kullanılan Flutter paketlerini
3. FCM yapısını
4. Android notification yapısını
5. iOS notification yapısını
6. Mevcut mesaj modelini
7. Mevcut conversation/chat modelini
8. Backend'den gelen push payload'ını

tespit ettiğini göster.

Ardından hangi dosyaları değiştireceğini listele.

Sonra implementasyona geç.

Her değişiklikte mevcut çalışan özellikleri bozma.

Son olarak bana:

* değiştirilen dosyaları
* eklenen dosyaları
* eklenen paketleri
* Android native değişiklikleri
* iOS native değişiklikleri
* FCM payload gereksinimlerini
* test senaryolarını

ayrıntılı şekilde açıkla.

Özellikle şu testleri gerçekleştir:

TEST 1:
Ali → Merhaba

TEST 2:
Ali → Merhaba
Ali → Nasılsın?

TEST 3:
Ali → Merhaba
Mehmet → Selam
Ali → Nasılsın?
Mehmet → Neredesin?

TEST 4:
Aynı messageId iki kere gönderilsin.

TEST 5:
Uygulama foreground'da.

TEST 6:
Uygulama background'da.

TEST 7:
Uygulama tamamen kapalıyken.

TEST 8:
Avatar URL çalışmıyor.

TEST 9:
İnternet bağlantısı yok.

TEST 10:
10+ farklı kişiden aynı anda mesaj geliyor.

Her testte beklenen notification davranışını kontrol et.

Bana sadece teorik açıklama verme; mevcut projeyi inceleyip uygulanabilir production-ready çözümü oluştur.
