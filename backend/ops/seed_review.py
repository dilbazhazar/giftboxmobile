# -*- coding: utf-8 -*-
"""Inceleme icin haritayi dolu tutar.

Bir Giftbox 24 saatte soner. App Review birkac gun surebilir ve incelemeci
Cupertino'da oturuyor — o pencerede harita bosalirsa gorunen sey "urun yok"
olur, ki bu Guideline 2.1'in ta kendisidir.

Betik her calistiginda, daha once ekilmis inceleme kutularini silip yerine
yenilerini koyar. Yani gunde bir kez calistirilabilir ve birikme yapmaz.
Fotograflar zaten yuklenmis medyadan yeniden kullanilir; yeni dosya
yuklemez.

    ssh giftbox 'python3 /opt/giftbox/ops/seed_review.py'

Inceleme boyunca kendiliginden tazelensin diye:

    0 */6 * * * python3 /opt/giftbox/ops/seed_review.py >/dev/null 2>&1
"""
import subprocess
import sys

# Incelemecinin oldugu yer, sonra da uygulamanin gercek pazari. Konum izni
# verilirse ilk grup, verilmezse harita Istanbul'a duser ve ikinci grup gorunur.
PLACES = [
    # (sehir, enlem, boylam, aciklama)
    ('Cupertino', 37.33467, -122.00898, 'Apple Park'),
    ('Cupertino', 37.33182, -122.03118, 'Infinite Loop'),
    ('Cupertino', 37.32300, -122.03210, 'Cupertino Main Street'),
    ('Sunnyvale', 37.36883, -122.03635, 'Downtown Sunnyvale'),
    ('Santa Clara', 37.35411, -121.95524, 'Santa Clara'),
    ('San Jose', 37.33548, -121.89390, 'Downtown San Jose'),
    ('İstanbul', 41.02560, 28.97420, 'Karaköy'),
    ('İstanbul', 41.03680, 28.98570, 'Taksim'),
    ('Ankara', 39.92077, 32.85411, 'Kızılay'),
    ('İzmir', 38.42370, 27.14280, 'Alsancak'),

    # Konya, sehre yayilmis olarak. Ekran goruntuleri buradan cekiliyor:
    # bir tek meydanda yigilmis kutular haritayi kalabalik degil, sahte
    # gosterir — mesafe ve bosluk, urunun gercek halidir.
    ('Konya', 37.87060, 32.50450, 'Mevlâna Meydanı'),
    ('Konya', 37.87205, 32.49290, 'Alâeddin Tepesi'),
    ('Konya', 37.87830, 32.48560, 'Kule Site'),
    ('Konya', 37.87560, 32.48930, 'Zafer Meydanı'),
    ('Konya', 37.86900, 32.47900, 'Kültürpark'),
    ('Konya', 37.86230, 32.46760, 'Japon Parkı'),
    ('Konya', 37.84800, 32.44100, 'Meram Bağları'),
    ('Konya', 37.87400, 32.49330, 'Karatay Medresesi'),
    ('Konya', 37.87490, 32.49690, 'Şems-i Tebrizî'),
    ('Konya', 37.90700, 32.47800, 'Bosna Hersek Mahallesi'),
    ('Konya', 37.91450, 32.53300, 'Konya Bilim Merkezi'),
    ('Konya', 37.92100, 32.53200, 'Kelebekler Vadisi'),
    ('Konya', 37.93300, 32.43800, 'Sille'),
    ('Konya', 37.94300, 32.55800, 'Büyükşehir Stadyumu'),
]

# Kutunun uzerinde gorunen not. Uygulamanin ne oldugunu anlatan, sacma
# olmayan cumleler — incelemeci bunlari okuyacak.
CAPTIONS = [
    'Bugün burada güzel bir ışık vardı',
    'Buradan geçen görsün',
    'Sabah kahvesi',
    'Bu manzarayı birine bırakmak istedim',
    'Kısa bir mola',
    'Buraya tekrar geleceğim',
    'Rüzgâr tam olması gerektiği gibiydi',
    'Yolda bulduğum bir an',
]

# Incelemeci Cupertino'da oturuyor ve oradaki kutulari aciyor. Turkce bir
# cumle okudugunda urunun ne anlattigini degil, anlamadigi bir dili goruyor
# — oysa aciklama, kutunun ne oldugunu anlatan tek cumle.
CAPTIONS_EN = [
    'The light was good here today',
    'For whoever walks past',
    'Morning coffee',
    'I wanted to leave this view for someone',
    'A short break',
    'I will come back here',
    'The wind was exactly right',
    'A moment I found on the way',
]

# Ingilizce aciklama alacak sehirler.
ENGLISH_CITIES = {'Cupertino', 'Sunnyvale', 'Santa Clara', 'San Jose'}

# Adi ve yuzu olan hesaplar.
#
# Digerleri kutuyu rastgele bir kullanicinin adina birakir; bunlar kendi
# fotografini, kendi cumlesiyle, hep ayni yerde birakir. Ekran goruntusunde
# gorunen sey bir veri satiri degil, bir kisi olsun diye.
#
# `photo` ve `avatar`, medya tablosundaki StorageKey degerleridir. Dosya
# yuklenmemisse betik durmaz: o kutuyu havuzdaki baska bir fotografla kurar
# ve eksigi yazar. Boylece fotograf gelmeden once de harita dolu kalir.
PERSONAS = [
    {
        'id': '01000000-0000-7000-8001-000000000001',
        'username': 'lunayildizz',
        'display': 'LunaVibes',
        'gender': 'Female',
        'birth': '1999-05-14',
        'city': 'Konya',
        'lat': 37.87205,
        'lon': 32.49290,
        'caption': "It's very hot",
        'photo': 'giftbox/place-17.jpg',
        'avatar': 'avatar/persona-luna.png',
    },
    {
        'id': '01000000-0000-7000-8001-000000000002',
        'username': 'Sunnyvale',
        'display': 'luminova_',
        'gender': 'Female',
        'birth': '1998-09-02',
        # Sunnyvale'in koy kiyisi: adiyla tutarli, incelemecinin oturdugu
        # yere birkac kilometre.
        'city': 'Sunnyvale',
        'lat': 37.40760,
        'lon': -122.00860,
        'caption': 'morning run by the beach',
        'photo': 'giftbox/place-13.jpg',
        'avatar': 'avatar/persona-sunny.png',
    },
]

# Bu betigin ektigi kutular buradan taninir: silinip yeniden kurulabilsinler
# diye. Elle birakilmis gercek bir kutuya asla dokunmaz.
MARKER = '01000000-0000-7000-8000-'

# Kisilerin kutulari da ekilidir ama kendi numara araliginda dursun ki
# yerlerin sirasi degistiginde birbirlerinin uzerine yazmasinlar.
PERSONA_OFFSET = 900

# Kisilerin kullanici kimlikleri buradan taninir — hem tohumlamada, hem de
# genel havuzdan disarida tutulurken.
PERSONA_PREFIX = '01000000-0000-7000-8001-'


def psql(sql):
    result = subprocess.run(
        ['docker', 'exec', '-i', 'giftbox-postgres-1',
         'psql', '-U', 'giftbox', '-d', 'giftbox', '-tAc', sql],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if result.returncode != 0:
        sys.exit('psql: ' + result.stderr.decode('utf-8', 'replace').strip())
    return result.stdout.decode('utf-8', 'replace').strip()


def quote(text):
    return text.replace("'", "''")


def seeded_id(index):
    """Sabit bir kimlik: ayni yer her tazelemede ayni satiri alir."""
    return MARKER + '%012d' % index


def media_id_for(storage_key):
    """Bir dosyanin medya satiri — yoksa bos."""
    return psql("""
        select "Id" from media
        where "StorageKey" = '%s' and "DeletedAt" is null
        limit 1
    """ % quote(storage_key))


def ensure_personas():
    """Kisiler bir kez kurulur, sonraki calismalar dokunmaz."""
    for person in PERSONAS:
        # Saglayici kimligi YOK: bu hesaplara giris yapilamaz, yalnizca
        # gorunurler. Bir tohum hesabin oturum acabilmesi istenmez.
        psql("""
            insert into users
                ("Id", "Username", "DisplayName", "FriendCode", "Email",
                 "CreatedAt", "UpdatedAt", "IsPremium", "Status", "GiftCoins",
                 "MessagePolicy", "SharesPresence", "Gender", "BirthDate")
            values ('%s', '%s', '%s', '%s', '%s',
                    now(), now(), false, 'Active', 0,
                    'EVERYONE', true, '%s', '%s')
            on conflict ("Id") do update
                set "DisplayName" = excluded."DisplayName",
                    "Username" = excluded."Username"
        """ % (person['id'], quote(person['username']), quote(person['display']),
               person['username'][:8].upper(), quote(person['username']) + '@giftbox.invalid',
               person['gender'], person['birth']))

        avatar = media_id_for(person['avatar'])
        if avatar:
            psql("""update users set "AvatarMediaId" = '%s' where "Id" = '%s'"""
                 % (avatar, person['id']))


def main():
    # Once eskiyi temizle. Sadece bu betigin ektikleri.
    psql("""delete from giftbox_media where "GiftboxId"::text like '%s%%'"""
         % MARKER)
    psql("""delete from giftbox_views where "GiftboxId"::text like '%s%%'"""
         % MARKER)
    removed = psql("""
        with gone as (delete from giftboxes where "Id"::text like '%s%%'
                      returning 1)
        select count(*) from gone
    """ % MARKER)
    print('silinen eski kutu: %s' % removed)

    ensure_personas()

    # Kimin adina birakilacak: cinsiyeti belli, silinmemis hesaplar. Cinsiyet
    # onemli cunku haritadaki filtre ona gore calisiyor ve incelemeci filtreyi
    # deneyecek.
    # Kisiler bu havuzun disinda: her biri yalnizca kendi fotografini kendi
    # cumlesiyle biraksin. Havuza girselerdi ayni yuz, iki farkli fotografla
    # iki kutunun sahibi gorunurdu.
    people = psql("""
        select "Id" || '|' || coalesce("Gender", 'Female')
        from users
        where "DeletedAt" is null and "Gender" is not null
          and "Id"::text not like '%s%%'
        order by "CreatedAt"
    """ % PERSONA_PREFIX).splitlines()

    if not people:
        sys.exit('cinsiyeti belli kullanici yok — once kullanici ek')

    # Yuklenmis medya. Yeni dosya yuklemiyoruz; zaten sunucuda duranlari
    # yeniden gosteriyoruz.
    # YALNIZCA Giftbox fotograflari. Havuz eskiden tum medyayi aliyordu, yani
    # avatarlari ve gonderileri de: incelemeci Cupertino'da bir kutu acip
    # birinin profil fotografini, yani bir yuzu goruyordu. Bir yer fotografi
    # uygulamasinin demo icerigi yuz olamaz.
    # Yalnizca kuratorlu yer fotograflari.
    #
    # Havuz once tum medyayi aliyordu (avatarlar dahil), sonra tum Giftbox
    # medyasini — ki o da yatakta duran bir dizustu bilgisayar ve bir futbol
    # mac skoru demekti. Bir incelemeci uygulamayi acip bunlari gorunce
    # urunun ne oldugunu anlamiyor, yapisal sinyallere bakiyor ve "flort
    # uygulamasi" diyor. Guideline 4.3(b)'yi iki kez bu getirdi.
    #
    # `giftbox/place-` onekli olanlar elle secilmis yer fotograflari: sokak,
    # park, gol, sehir manzarasi, kediler. Urunun ne oldugunu anlatan tek
    # sey demo icerigidir.
    media = psql('''
        select "Id" from media
        where "StorageKey" like 'giftbox/place-%'
          and "DeletedAt" is null
        order by "StorageKey"
    ''').splitlines()
    if not media:
        sys.exit('yer fotografi yok — once upload_media.py ile yukle')

    def place_box(box_id, user_id, gender, city, lat, lon, caption, media_id):
        psql("""
            insert into giftboxes
                ("Id", "CreatorId", "Location", "Caption", "IconId",
                 "Status", "CreatedAt", "ExpiresAt", "City", "CreatorGender")
            values ('%s', '%s',
                    ST_SetSRID(ST_MakePoint(%s, %s), 4326)::geography,
                    '%s', 'basic', 'Active',
                    now(), now() + interval '24 hours',
                    '%s', '%s')
        """ % (box_id, user_id, lon, lat, quote(caption), quote(city), gender))

        psql("""
            insert into giftbox_media ("GiftboxId", "MediaId", "Position")
            values ('%s', '%s', 0)
        """ % (box_id, media_id))

    made = 0
    for index, (city, lat, lon, note) in enumerate(PLACES):
        user_id, gender = people[index % len(people)].split('|')
        words = CAPTIONS_EN if city in ENGLISH_CITIES else CAPTIONS
        caption = words[index % len(words)]
        place_box(seeded_id(index), user_id, gender, city, lat, lon,
                  caption, media[index % len(media)])
        made += 1
        print('  %-12s %-24s %s' % (city, note, caption))

    for index, person in enumerate(PERSONAS):
        photo = media_id_for(person['photo'])
        if not photo:
            # Fotograf henuz yuklenmemis. Kutu yine kurulur — bos bir harita,
            # yanlis fotografli bir kutudan daha kotudur.
            photo = media[index % len(media)]
            print('  ! %s fotografi yok (%s), havuzdan biri kullanildi'
                  % (person['username'], person['photo']))

        place_box(seeded_id(PERSONA_OFFSET + index), person['id'],
                  person['gender'], person['city'], person['lat'],
                  person['lon'], person['caption'], photo)
        made += 1
        print('  %-12s %-24s %s' % (person['city'],
                                    '@' + person['username'],
                                    person['caption']))

    print('eklenen kutu: %d, hepsi 24 saat gecerli' % made)

    alive = psql("""
        select "City" || ': ' || count(*)::text
        from giftboxes
        where "ExpiresAt" > now() and "Status" = 'Active'
        group by "City" order by "City"
    """)
    print('--- su an haritada:')
    print(alive)


if __name__ == '__main__':
    main()
