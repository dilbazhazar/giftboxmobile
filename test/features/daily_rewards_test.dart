import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/features/premium/domain/daily_reward.dart';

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

    test('the premium slot is flat', () {
      expect(server, contains('PremiumDaily = 1000'));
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
