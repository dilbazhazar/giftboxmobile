# -*- coding: utf-8 -*-
"""Bir fotografi medya havuzuna koyar.

Uygulamanin yukleme ucu bir oturum ister; bu betik onu atlar ve dosyayi
dogrudan medya biriminin icine yazip satirini acar. Tek kullanicisi
inceleme tohumlamasidir: `seed_review.py` icindeki kisilerin fotograflari
bu yolla girer.

    python3 upload_media.py <dosya> <storage-key> <sahip-kullanici-id>

Ornek:

    python3 upload_media.py /tmp/luna.png \\
        giftbox/persona-luna.png 01000000-0000-7000-8001-000000000001

Ayni storage-key ile ikinci kez calistirilirsa dosyayi degistirir ve
mevcut satiri gunceller — yani fotografi degistirmek icin kutulari
silmek gerekmez.
"""
import os
import struct
import subprocess
import sys
import uuid

CONTAINER = 'giftbox-api-1'
MEDIA_ROOT = '/data/media'

CONTENT_TYPES = {
    '.png': 'image/png',
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.webp': 'image/webp',
    '.heic': 'image/heic',
}


def psql(sql):
    result = subprocess.run(
        ['docker', 'exec', '-i', 'giftbox-postgres-1',
         'psql', '-U', 'giftbox', '-d', 'giftbox', '-tAc', sql],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if result.returncode != 0:
        sys.exit('psql: ' + result.stderr.decode('utf-8', 'replace').strip())
    return result.stdout.decode('utf-8', 'replace').strip()


def dimensions(path):
    """PNG ve JPEG icin en/boy. Bilinmiyorsa (None, None) — tablonun
    yarisi zaten oyle ve uygulama olcuyu dosyadan okuyor."""
    with open(path, 'rb') as handle:
        head = handle.read(32)

        if head[:8] == b'\x89PNG\r\n\x1a\n':
            width, height = struct.unpack('>II', head[16:24])
            return width, height

        if head[:2] == b'\xff\xd8':
            handle.seek(2)
            while True:
                marker = handle.read(2)
                if len(marker) < 2 or marker[0] != 0xFF:
                    return None, None
                # SOF0..SOF15, cerceve boyutunu tasiyan isaretler; DHT/DAC
                # ve yeniden baslatma isaretleri disinda.
                if marker[1] in range(0xC0, 0xD0) and marker[1] not in (0xC4, 0xC8, 0xCC):
                    handle.read(3)
                    height, width = struct.unpack('>HH', handle.read(4))
                    return width, height
                size = struct.unpack('>H', handle.read(2))[0]
                handle.seek(size - 2, os.SEEK_CUR)

    return None, None


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)

    path, key, owner = sys.argv[1], sys.argv[2], sys.argv[3]

    if not os.path.isfile(path):
        sys.exit('dosya yok: ' + path)

    folder = key.split('/')[0]
    if folder not in ('avatar', 'giftbox', 'post'):
        sys.exit('storage-key avatar/, giftbox/ veya post/ ile baslamali')

    extension = os.path.splitext(key)[1].lower()
    if extension not in CONTENT_TYPES:
        sys.exit('desteklenmeyen uzanti: ' + extension)

    if psql("""select 1 from users where "Id" = '%s'""" % owner) != '1':
        sys.exit('boyle bir kullanici yok: ' + owner)

    size = os.path.getsize(path)
    width, height = dimensions(path)
    media_type = {'avatar': 'Avatar', 'giftbox': 'Giftbox', 'post': 'Post'}[folder]

    # Once dosya, sonra satir. Ters sirada, satiri olan ama dosyasi olmayan
    # bir medya kalirdi: uygulama onu gostermeye calisir ve 404 alir.
    subprocess.run(['docker', 'exec', CONTAINER,
                    'mkdir', '-p', MEDIA_ROOT + '/' + folder], check=True)
    subprocess.run(['docker', 'cp', path,
                    '%s:%s/%s' % (CONTAINER, MEDIA_ROOT, key)], check=True)

    existing = psql("""select "Id" from media where "StorageKey" = '%s'""" % key)
    if existing:
        psql("""
            update media
               set "ByteSize" = %d, "Width" = %s, "Height" = %s,
                   "ContentType" = '%s', "DeletedAt" = null,
                   "ConfirmedAt" = now()
             where "Id" = '%s'
        """ % (size, width or 'null', height or 'null',
               CONTENT_TYPES[extension], existing))
        print('guncellendi: %s (%s)' % (key, existing))
        return

    media_id = str(uuid.uuid4())
    psql("""
        insert into media
            ("Id", "OwnerId", "Type", "Visibility", "StorageKey",
             "ContentType", "ByteSize", "Width", "Height",
             "CreatedAt", "ConfirmedAt")
        values ('%s', '%s', '%s', 'Public', '%s',
                '%s', %d, %s, %s, now(), now())
    """ % (media_id, owner, media_type, key,
           CONTENT_TYPES[extension], size, width or 'null', height or 'null'))

    print('eklendi: %s (%s) %sx%s %d bayt'
          % (key, media_id, width or '?', height or '?', size))


if __name__ == '__main__':
    main()
