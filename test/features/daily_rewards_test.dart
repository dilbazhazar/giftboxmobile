import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/widgets/giftcoin.dart';
import 'package:giftbox/features/premium/domain/coin_pack.dart';
import 'package:giftbox/features/premium/domain/daily_reward.dart';
import 'package:giftbox/features/premium/domain/premium_plan.dart';

/// The run, and what the app is allowed to know about it.
///
/// None of the amounts, the streak or the claimability are decided here — they
/// arrive from the server, which is the only place they can be decided safely.
/// What is checked is that the app carries them faithfully, and that the
/// numbers the copy leans on are still the numbers the server pays.
void main() {
  group('what the app is told', () {
    test('a claimable day is exactly one of the seven', () {
      final rewards = DailyRewards.fromJson({
        'balance': 105,
        'streak': 3,
        'claimedToday': false,
        'isPremium': false,
        'resetsAt': '2026-08-24T00:00:00+03:00',
        'days': [
          for (var day = 1; day <= 7; day++)
            {
              'day': day,
              'freeAmount': 10 * day,
              'premiumAmount': 1000,
              'claimed': day < 3,
              'claimable': day == 3,
            },
        ],
      });

      expect(rewards.days, hasLength(7));
      expect(rewards.days.where((d) => d.claimable), hasLength(1));
      expect(rewards.hasClaim, isTrue);
      expect(rewards.streak, 3);
    });

    test('once today is taken there is nothing to claim', () {
      final rewards = DailyRewards.fromJson({
        'balance': 105,
        'streak': 3,
        'claimedToday': true,
        'isPremium': false,
        'resetsAt': '2026-08-24T00:00:00+03:00',
        'days': [
          for (var day = 1; day <= 7; day++)
            {
              'day': day,
              'freeAmount': 10 * day,
              'premiumAmount': 1000,
              'claimed': day <= 3,
              'claimable': false,
            },
        ],
      });

      // Both, on purpose. The button reads hasClaim and the copy reads
      // claimedToday, and a state where they disagreed would show somebody a
      // live button over the words "you have taken today's".
      expect(rewards.claimedToday, isTrue);
      expect(rewards.hasClaim, isFalse);
    });

    test('a claim reports both slots and the new balance', () {
      final claim = DailyRewardClaim.fromJson({
        'streak': 7,
        'freeAmount': 1000,
        'premiumAmount': 1000,
        'balance': 4000,
      });

      expect(claim.total, 2000);
      expect(claim.balance, 4000);
    });

    test('a free account is paid nothing from the premium slot', () {
      final claim = DailyRewardClaim.fromJson({
        'streak': 1,
        'freeAmount': 15,
        'premiumAmount': 0,
        'balance': 15,
      });

      expect(claim.premiumAmount, 0);
      expect(claim.total, 15);
    });
  });

  group('the numbers the server pays', () {
    late String server;

    setUp(() {
      server = File(
        'backend/src/Giftbox.Domain/Entities/DailyReward.cs',
      ).readAsStringSync();
    });

    test('the seven days climb to a thousand', () {
      // The last day is worth more than the first six together. That is what
      // makes a run worth finishing, and flattening it would quietly remove
      // the reason to come back on the fourth day.
      expect(server, contains('[15, 30, 60, 155, 240, 500, 1000]'));
    });

    test('the premium slot mirrors the free one, exactly', () {
      // The board draws the premium slot directly under the free slot, so
      // any premium figure smaller than its neighbour reads as the paid tier
      // losing. Mirroring cannot lose: it is never in a comparison. The
      // paywall promises a doubling, so the server paying anything other
      // than the free amount again would make the promise a lie.
      expect(server, contains('PremiumFor(int streak) => FreeFor(streak)'));
      expect(PremiumBenefit.rewardMultiplier, 2);
    });

    test('the premium slot pays at claim time, never retroactively', () {
      // Six days collected free and a subscription bought on the seventh
      // doubles the seventh only. A claimed day is a closed row — and that is
      // the conversion pressure, not a bug: with back-pay the smart move is
      // always to wait for day seven, and nobody subscribes early for a
      // benefit that waiting hands them anyway.
      final serviceFile = File(
        'backend/src/Giftbox.Application/Premium/DailyRewardService.cs',
      ).readAsStringSync();
      expect(
        serviceFile,
        contains('me.IsPremium ? DailyRewards.PremiumFor(streak) : 0'),
        reason: 'premium must be read at the moment of the claim',
      );
      expect(
        serviceFile,
        isNot(contains('ExecuteUpdate')),
        reason: 'no path may reopen already-claimed rows',
      );
    });

    test('a run is seven days', () {
      expect(server, contains('CycleLength = 7'));
    });

    test('missing a day starts again', () {
      // The mechanic is that the run can be lost. If this ever became
      // "carry on where you left off", the board would still be drawn the
      // same way and would be lying about the stakes.
      expect(server, contains('return 1;'));
      expect(server, contains('last == today.AddDays(-1)'));
    });
  });

  group('the shop', () {
    test('the packs are what was agreed on 2026-08-26', () {
      expect(CoinPack.small.coins, 150);
      expect(CoinPack.small.price, 29.99);
      expect(CoinPack.medium.coins, 300);
      expect(CoinPack.medium.price, 54.99);
      expect(CoinPack.large.coins, 600);
      expect(CoinPack.large.price, 99.99);
      expect(CoinPack.huge.coins, 1500);
      expect(CoinPack.huge.price, 199.99);
    });

    test('a pack is a whole number of Discover swipes', () {
      // A pack is bought to be spent, and an amount that does not divide by
      // the swipe price ends as a stranded remainder at the bottom of the
      // balance — small enough to be worthless, visible enough to read as
      // theft. The first version sold 500, which is 33 swipes and 5 coins of
      // exactly that.
      for (final pack in CoinPack.values) {
        expect(
          pack.coins % 15,
          0,
          reason: '${pack.name} would strand ${pack.coins % 15} coins',
        );
      }
    });

    test('every bigger bag is strictly better value', () {
      // Strictly, not merely no-worse: the first ladder priced the second
      // pack at exactly the first pack's rate, which put a computed "0%
      // better" on its tile and answered "why buy bigger" with nothing. The
      // whole reason to show a ladder is that each step up has an argument.
      final perCoin = CoinPack.values.map((p) => p.price / p.coins).toList();
      for (var i = 1; i < perCoin.length; i++) {
        expect(
          perCoin[i],
          lessThan(perCoin[i - 1]),
          reason: '${CoinPack.values[i].name} gives no reason to prefer it '
              'over ${CoinPack.values[i - 1].name}',
        );
      }
    });

    test('the badges say what the ladder actually gives', () {
      // 3,00 -> 2,75 -> 2,50 -> 2,00 lira a swipe, stated against the
      // smallest pack. The yardstick carries no badge about itself.
      expect(CoinPack.small.hasValueBadge, isFalse);
      expect(CoinPack.medium.valuePercent, 8);
      expect(CoinPack.large.valuePercent, 17);
      expect(CoinPack.huge.valuePercent, 33);
    });

    test('every pack has artwork that exists', () {
      for (final pack in CoinPack.values) {
        expect(
          File(pack.asset).existsSync(),
          isTrue,
          reason: '${pack.asset} is missing, and the tile would be empty',
        );
      }
      expect(File(GiftCoinMark.asset).existsSync(), isTrue);
    });

    test('the artwork is declared, or it ships as a blank square', () {
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('assets/brand/coins/'),
      );
    });

    test('exactly one pack is recommended', () {
      // A board where three tiles are "popular" recommends nothing.
      expect(
        CoinPack.values.where((p) => p.isPopular),
        hasLength(1),
      );
      expect(CoinPack.popular, CoinPack.large);
    });

    test('nothing on the coin pages is gold any more', () {
      // Coins, the run and the subscription are one economy. The shop had its
      // own colour for a while and read as a separate product.
      for (final path in const [
        'lib/features/premium/presentation/buy_giftcoins_screen.dart',
        'lib/features/premium/presentation/daily_rewards_screen.dart',
        'lib/features/premium/presentation/reward_dock.dart',
      ]) {
        expect(
          File(path).readAsStringSync(),
          isNot(contains('0xFFFFD976')),
          reason: '$path still carries the old gold',
        );
      }
    });

    test('a pack knows what the store will call it', () {
      // Written down now so the products are created against something rather
      // than invented twice, in two places, differently. App-prefixed because
      // Apple treats a product id as spent for ever once any app on the
      // account has used it, and the bare name already had been.
      expect(CoinPack.huge.productId, 'giftbox_coins_1500');
    });
  });

  group('what the server refuses to take from the client', () {
    test('the claim carries no amount', () {
      final repository = File(
        'lib/features/premium/data/visitors_repository.dart',
      ).readAsStringSync();

      // A claim that posted a number would be an app naming its own reward.
      expect(
        repository,
        contains("post<Map<String, dynamic>>(\n        '/rewards/daily/claim',\n      )"),
        reason: 'the claim must send no body',
      );
    });

    test('one claim per person per day, held by the database', () {
      final context = File(
        'backend/src/Giftbox.Infrastructure/Persistence/GiftboxDbContext.cs',
      ).readAsStringSync();
      expect(context, contains('r.UserId, r.Day }).IsUnique()'));

      final repository = File(
        'backend/src/Giftbox.Infrastructure/Persistence/PremiumRepositories.cs',
      ).readAsStringSync();
      expect(
        repository,
        contains('ON CONFLICT (\\"UserId\\", \\"Day\\") DO NOTHING'),
        reason: 'two taps at once would otherwise pay twice',
      );
    });
  });
}
