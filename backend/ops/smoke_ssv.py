# -*- coding: utf-8 -*-
"""Google'ın imzası olmadan kimse ödül almıyor.

Doğrulama yolunu uçtan uca çalıştırır: kendi ürettiğimiz bir EC anahtarını
sitede yayınlar, sunucuyu ona bakacak şekilde başlatır, gerçek bir geri
çağırma imzalar ve parayı takip eder. Sonunda .env eski hâline döner.
"""
import base64
import json
import os
import shutil
import subprocess
import time
import threading
import urllib.request
import urllib.error
import uuid
from http.server import SimpleHTTPRequestHandler
from socketserver import TCPServer

import jwt
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec

BASE = 'http://127.0.0.1:5090/api/v1'
ISSUER, AUDIENCE = 'giftbox', 'giftbox-app'
ENV = '/opt/giftbox/.env'
BACKUP = '/tmp/.env.ssv-backup'
# Anahtarı kendi sunucumuzdan, docker ağının içinden veriyoruz. Siteden
# vermek Cloudflare'in arkasına düşüyor ve orada isteği kimin yaptığı bir
# soru hâline geliyor; burada tek soru imzanın doğru olup olmadığı.
KEY_DIR = '/tmp/ssv-keys'
KEY_FILE = KEY_DIR + '/keys.json'
KEY_PORT = 8731
KEY_URL = 'http://172.19.0.1:%d/keys.json' % KEY_PORT
KEY_ID = '9182736450'

ok = True


def check(label, got, want):
    global ok
    good = got == want
    ok = ok and good
    print(('  ok   ' if good else '  FAIL ') + label + ': ' + repr(got))


def env(key):
    with open(ENV) as f:
        for line in f:
            if line.startswith(key + '='):
                return line.split('=', 1)[1].strip()
    raise SystemExit('missing ' + key)


def run(argv):
    p = subprocess.Popen(argv, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    out, err = p.communicate()
    return p.returncode, out.decode('utf-8', 'replace'), err.decode('utf-8', 'replace')


def psql(sql):
    code, out, err = run(['docker', 'exec', '-i', 'giftbox-postgres-1',
                          'psql', '-U', 'giftbox', '-d', 'giftbox', '-tAc', sql])
    if code != 0:
        raise SystemExit('psql: ' + err.strip())
    return out.strip()


def compose_up():
    code, out, err = run(['docker', 'compose', '-f',
                          '/opt/giftbox/docker-compose.yml',
                          '--project-directory', '/opt/giftbox', 'up', '-d', 'api'])
    if code != 0:
        raise SystemExit('compose: ' + err.strip())
    # Sağlık gelene kadar bekle
    for _ in range(30):
        try:
            with urllib.request.urlopen('http://127.0.0.1:5090/health', timeout=2) as r:
                if r.status == 200:
                    return
        except Exception:
            pass
        time.sleep(1)
    raise SystemExit('api ayağa kalkmadı')


SECRET = env('JWT_SIGNING_KEY')


def token_for(uid):
    now = int(time.time())
    return jwt.encode({'sub': str(uid), 'iss': ISSUER, 'aud': AUDIENCE,
                       'iat': now, 'exp': now + 1800, 'jti': str(uuid.uuid4())},
                      SECRET, algorithm='HS256')


def call(method, path, tok=None):
    headers = {'Authorization': 'Bearer ' + tok} if tok else {}
    req = urllib.request.Request(BASE + path, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req) as r:
            body = r.read().decode()
            return r.status, (json.loads(body) if body else None)
    except urllib.error.HTTPError as e:
        body = e.read().decode()
        try:
            body = json.loads(body)
        except ValueError:
            pass
        return e.code, body


def code_of(body):
    return body.get('code') if isinstance(body, dict) else body


def b64url(raw):
    return base64.urlsafe_b64encode(raw).decode().rstrip('=')


def callback(private, view_id, user_id, transaction_id, tamper=False):
    """Google'ın gönderdiği sırayla kurar ve imzalar."""
    signed = (
        'ad_network=5450213213286189855'
        '&ad_unit=8238295624'
        '&custom_data=' + view_id +
        '&reward_amount=15'
        '&reward_item=GiftCoin'
        '&timestamp=' + str(int(time.time() * 1000)) +
        '&transaction_id=' + transaction_id +
        '&user_id=' + user_id
    )
    signature = private.sign(signed.encode(), ec.ECDSA(hashes.SHA256()))

    if tamper:
        # İmza doğru, ama içerik imzalandıktan sonra değişti. Doğrulayıcının
        # yakalaması gereken tek şey bu.
        signed = signed.replace('reward_amount=15', 'reward_amount=9999')

    url = ('http://127.0.0.1:5090/api/v1/rewards/ad/ssv?' + signed +
           '&signature=' + b64url(signature) + '&key_id=' + KEY_ID)

    req = urllib.request.Request(url, method='GET')
    try:
        with urllib.request.urlopen(req) as r:
            return r.status
    except urllib.error.HTTPError as e:
        e.read()
        return e.code


uid = str(uuid.uuid4())
tok = token_for(uid)
restore_needed = False

try:
    # --- Kendi anahtarımızı yayınla --------------------------------------
    private = ec.generate_private_key(ec.SECP256R1())
    pem = private.public_key().public_bytes(
        serialization.Encoding.PEM,
        serialization.PublicFormat.SubjectPublicKeyInfo).decode()

    os.makedirs(KEY_DIR, exist_ok=True)
    with open(KEY_FILE, 'w') as f:
        json.dump({'keys': [{'keyId': int(KEY_ID), 'pem': pem,
                             'base64': ''}]}, f)

    os.chdir(KEY_DIR)
    TCPServer.allow_reuse_address = True
    server = TCPServer(('0.0.0.0', KEY_PORT), SimpleHTTPRequestHandler)
    threading.Thread(target=server.serve_forever, daemon=True).start()

    shutil.copy(ENV, BACKUP)
    restore_needed = True
    with open(ENV, 'a') as f:
        f.write('\nADS_REQUIRE_VERIFICATION=true\n')
        f.write('ADS_KEYS_URL=' + KEY_URL + '\n')

    print('0. Sunucu doğrulama zorunlu ve bizim anahtarımıza bakıyor')
    compose_up()
    with urllib.request.urlopen(KEY_URL) as r:
        check('anahtar dosyası yayında', r.status, 200)
    code, out, err = run(['docker', 'exec', 'giftbox-api-1',
                          'curl', '-s', '-o', '/dev/null',
                          '-w', '%{http_code}', KEY_URL])
    check('sunucu anahtara ulaşıyor', out.strip(), '200')

    psql("""
        insert into users ("Id", "Username", "DisplayName", "FriendCode",
                           "Email", "CreatedAt", "UpdatedAt",
                           "IsPremium", "Status", "GiftCoins")
        values ('%s', 'ssv_%s', 'SSV', 'SV%s',
                'ssv_%s@example.com', now(), now(), false, 0, 0)
    """ % (uid, uid[:8], uid[:6].upper(), uid[:8]))

    print('1. İmzasız hiçbir şey ödenmiyor')
    status, start = call('POST', '/rewards/ad', tok)
    check('görüntüleme verildi', status, 200)
    view = start['viewId']

    time.sleep(5.5)
    status, body = call('POST', '/rewards/ad/%s/claim' % view, tok)
    check('telefonun sözü yetmiyor', status, 409)
    check('sebep', code_of(body), 'AD_NOT_VERIFIED')
    check('bakiye', call('GET', '/rewards/daily', tok)[1]['balance'], 0)

    print('2. Kurcalanmış imza reddediliyor')
    check('durum', callback(private, view, uid, 'tx-tampered', tamper=True), 400)
    check('bakiye', call('GET', '/rewards/daily', tok)[1]['balance'], 0)

    print('3. Yanlış anahtarla imzalanmış geri çağırma reddediliyor')
    other = ec.generate_private_key(ec.SECP256R1())
    check('durum', callback(other, view, uid, 'tx-wrongkey'), 400)
    check('bakiye', call('GET', '/rewards/daily', tok)[1]['balance'], 0)

    print('4. Google\'ın imzası ödüyor')
    check('durum', callback(private, view, uid, 'tx-1'), 200)
    status, body = call('GET', '/rewards/daily', tok)
    check('bakiye', body['balance'], 15)
    check('kalan hak', body['adsRemaining'], 4)

    row = psql("""
        select ("VerifiedAt" is not null), coalesce("TransactionId", '-')
        from rewarded_ad_views where "Id" = '%s'
    """ % view).split('|')
    check('doğrulandı damgası', row[0], 't')
    check('işlem kimliği', row[1], 'tx-1')

    print('5. Tekrar gönderilen geri çağırma ikinci kez ödemiyor')
    check('durum', callback(private, view, uid, 'tx-1-retry'), 200)
    check('bakiye', call('GET', '/rewards/daily', tok)[1]['balance'], 15)
    check('defter satırı', int(psql("""
        select count(*) from giftcoin_entries
        where "UserId" = '%s' and "Reason" = 'RewardedAd'
    """ % uid)), 1)
    check('ilk damga korundu', psql("""
        select "TransactionId" from rewarded_ad_views where "Id" = '%s'
    """ % view), 'tx-1')

    print('6. Uygulama artık ödendiğini görüyor')
    status, body = call('POST', '/rewards/ad/%s/claim' % view, tok)
    check('durum', status, 200)
    check('doğrulanmış', body['verified'], True)
    check('tutar', body['amount'], 15)
    check('bakiye', body['balance'], 15)

    print('7. Bilinmeyen görüntüleme imzalı bile olsa para üretmiyor')
    stranger = str(uuid.uuid4())
    check('durum', callback(private, stranger, uid, 'tx-ghost'), 200)
    check('bakiye', call('GET', '/rewards/daily', tok)[1]['balance'], 15)

finally:
    psql("""delete from users where "Id" = '%s'""" % uid)
    try:
        server.shutdown()
    except NameError:
        pass
    if os.path.exists(KEY_FILE):
        os.remove(KEY_FILE)
    if restore_needed:
        shutil.copy(BACKUP, ENV)
        os.remove(BACKUP)
        compose_up()
    print('temizlendi, sunucu eski ayarlarında')

print('SONUÇ: ' + ('GEÇTİ' if ok else 'KALDI'))
