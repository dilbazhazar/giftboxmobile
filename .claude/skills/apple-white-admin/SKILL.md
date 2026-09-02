---
name: apple-white-admin
description: GiftBox yönetim paneli ve beyaz-zemin web yüzeyleri için Apple tarzı tasarım belirteçleri ve kuralları. Panel sayfası eklerken, admin UI stillendirirken veya "apple tarzı" bir arayüz istendiğinde kullan.
---

# Apple beyaz tasarım dili (yönetim paneli)

Kaynak: ux-ui-agent-skills arşivindeki apple-demo örneğinden damıtıldı;
canlı uygulaması `admin/src/styles.css`. Yeni panel sayfaları bu belirteçleri
kullanır, yenilerini icat etmez.

## Belirteçler

| belirteç | değer | rol |
|---|---|---|
| `--pale` | `#f5f5f7` | sayfa zemini (asla saf beyaz sayfa) |
| `--ink` | `#1d1d1f` | metin; siyah değil |
| `--muted` | `#6e6e73` | ikincil metin |
| `--line` | `#d2d2d7` | çizgiler, girdi çerçeveleri |
| `--action` | `#0071e3` | TEK eylem mavisi (hover `#0077ed`) |
| `--danger` | `#de3131` | yıkıcı eylem |
| `--card-radius` | `18px` | kartlar |
| `--pill` | `980px` | düğmeler, rozetler, sekmeler |

## Kurallar

- Font: `'SF Pro Text', -apple-system, BlinkMacSystemFont, 'Segoe UI', ...`;
  başlıklar `SF Pro Display` + `letter-spacing: -0.02em`.
- Kartlar beyaz (`#fff`), zemin `--pale`; derinlik gölgeyle değil zemin
  farkıyla kurulur — gölge en fazla `0 1px 4px rgba(0,0,0,0.04)`.
- Düğme = pill. Birincil dolu mavi, ikincil `quiet` (şeffaf zemin, mavi
  metin), yıkıcı dolu kırmızı. Kenarlıklı düğme yok.
- Üst çubuk: `rgba(255,255,255,0.85)` + `backdrop-filter: saturate(180%)
  blur(20px)`, altta 1px `--line`.
- Durum rozetleri pill; renkler %10-12 saydam zemin + tam renk metin
  (ör. yasaklı: `rgba(222,49,49,0.1)` üstüne `--danger`).
- Odak: `border-color: --action` + `0 0 0 3px rgba(0,113,227,0.15)` halka.
- Tablolar: başlıklar 12px büyük harf `--muted`; satır ayracı `#f0f0f2`
  (çerçeveden bir ton açık); hover `#fafafc`.

## Panelin yapısı

`admin/` — Vite + React 18, yönlendirici yok (sekmeler state). Jeton
`sessionStorage`'da (`admin/src/api.js`), API çağrıları aynı origin'den
`/api/admin/v1/...`. Üretim: `managment.dropgiftbox.info`, nginx conf
`/etc/nginx/conf.d/giftbox-admin.conf` (sunucuda). Dağıtım:

```
cd admin && npm run build
tar -czf /tmp/admin-dist.tgz -C dist . && scp /tmp/admin-dist.tgz giftbox:/tmp/
ssh giftbox 'tar -xzf /tmp/admin-dist.tgz -C /opt/giftbox/admin && rm /tmp/admin-dist.tgz'
```
