-- Bir hesabın Keşfet geçmişini sıfırlar.
--
-- Test için: açılmış GiftBox'lar tekrar dağıtılır ve tekrar ücretlendirilir.
--
--   ssh giftbox 'docker exec -i giftbox-postgres-1 psql -U giftbox -d giftbox \
--     -v ON_ERROR_STOP=1 -v email=hdilbaz1@gmail.com' < backend/ops/reset-discover.sql
--
-- Neden yalnızca `giftbox_views` silmek yetmiyor:
--
-- Bir GiftBox kişi başına ömür boyu bir kez ödenir, ve bunu sağlayan şey
-- defterdeki `(UserId, Reason, SubjectId)` tekil indeksidir. Yalnızca açılma
-- işaretini silseydik kutu yeniden dağıtılır ama **bedava** açılırdı: bakiye
-- oynamaz, "-15" animasyonu çıkmaz, yani test edilmek istenen şey artık test
-- edilmiyor olurdu.
--
-- Bu yüzden ücret iddiaları da siliniyor. Silinince defter toplamı harcanan
-- kadar yükseleceği için aynı miktar bakiyeye geri veriliyor — hesap kendini
-- açıklayabilir kalıyor, ki defterin tek varlık sebebi budur.

BEGIN;

SELECT u."Email",
       count(e.*) AS opened_boxes,
       coalesce(sum(-e."Delta"), 0) AS coins_being_refunded
FROM users u
LEFT JOIN giftcoin_entries e
       ON e."UserId" = u."Id" AND e."Reason" = 'DiscoverOpen'
WHERE u."Email" = :'email'
GROUP BY u."Email";

WITH me AS (
  SELECT "Id" FROM users WHERE "Email" = :'email'
), spent AS (
  SELECT coalesce(sum(-e."Delta"), 0) AS total
  FROM giftcoin_entries e, me
  WHERE e."UserId" = me."Id" AND e."Reason" = 'DiscoverOpen'
)
UPDATE users u SET "GiftCoins" = u."GiftCoins" + spent.total
FROM me, spent
WHERE u."Id" = me."Id";

DELETE FROM giftcoin_entries e
USING users u
WHERE u."Id" = e."UserId"
  AND u."Email" = :'email'
  AND e."Reason" = 'DiscoverOpen';

DELETE FROM giftbox_views v
USING users u
WHERE u."Id" = v."ViewerId" AND u."Email" = :'email';

COMMIT;

-- Bakiye ile defter toplamı hâlâ aynı sayı olmalı.
SELECT u."GiftCoins" AS balance,
       coalesce((SELECT sum(e."Delta") FROM giftcoin_entries e
                 WHERE e."UserId" = u."Id"), 0) AS ledger_sum,
       (SELECT count(*) FROM giftbox_views v
        WHERE v."ViewerId" = u."Id") AS still_opened
FROM users u WHERE u."Email" = :'email';

SELECT count(*) AS boxes_available_again FROM giftboxes
WHERE "Status" = 'Active' AND "ExpiresAt" > now();
