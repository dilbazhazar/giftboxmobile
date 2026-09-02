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
    ('Konya', 37.87135, 32.48464, 'Mevlana'),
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

# Bu betigin ektigi kutular buradan taninir: silinip yeniden kurulabilsinler
# diye. Elle birakilmis gercek bir kutuya asla dokunmaz.
MARKER = '01000000-0000-7000-8000-'


def psql(sql):
    result = subprocess.run(
        ['docker', 'exec', '-i', 'giftbox-postgres-1',
         'psql', '-U', 'giftbox', '-d', 'giftbox', '-tAc', sql],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if result.returncode != 0:
        sys.exit('psql: ' + result.stderr.decode('utf-8', 'replace').strip())
    return result.stdout.decode('utf-8', 'replace').strip()


def seeded_id(index):
    """Sabit bir kimlik: ayni yer her tazelemede ayni satiri alir."""
    return MARKER + '%012d' % index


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

    # Kimin adina birakilacak: cinsiyeti belli, silinmemis hesaplar. Cinsiyet
    # onemli cunku haritadaki filtre ona gore calisiyor ve incelemeci filtreyi
    # deneyecek.
    people = psql("""
        select "Id" || '|' || coalesce("Gender", 'Female')
        from users
        where "DeletedAt" is null and "Gender" is not null
        order by "CreatedAt"
    """).splitlines()

    if not people:
        sys.exit('cinsiyeti belli kullanici yok — once kullanici ek')

    # Yuklenmis medya. Yeni dosya yuklemiyoruz; zaten sunucuda duranlari
    # yeniden gosteriyoruz.
    media = psql('select "Id" from media order by "CreatedAt" desc').splitlines()
    if not media:
        sys.exit('medya yok — once fotograf yukle')

    made = 0
    for index, (city, lat, lon, note) in enumerate(PLACES):
        person = people[index % len(people)]
        user_id, gender = person.split('|')
        box_id = seeded_id(index)
        caption = CAPTIONS[index % len(CAPTIONS)].replace("'", "''")

        psql("""
            insert into giftboxes
                ("Id", "CreatorId", "Location", "Caption", "IconId",
                 "Status", "CreatedAt", "ExpiresAt", "City", "CreatorGender")
            values ('%s', '%s',
                    ST_SetSRID(ST_MakePoint(%s, %s), 4326)::geography,
                    '%s', 'basic', 'Active',
                    now(), now() + interval '24 hours',
                    '%s', '%s')
        """ % (box_id, user_id, lon, lat, caption, city, gender))

        psql("""
            insert into giftbox_media ("GiftboxId", "MediaId", "Position")
            values ('%s', '%s', 0)
        """ % (box_id, media[index % len(media)]))

        made += 1
        print('  %-12s %-24s %s' % (city, note, caption))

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
