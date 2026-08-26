import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/features/premium/domain/premium_plan.dart';

/// The arithmetic behind the offer.
///
/// A discount badge is a claim about money, and it is the one thing on the
/// screen a reader can check. Writing "%25" beside a price by hand is how a
/// price change quietly turns it into a false one — so nothing is written by
/// hand and this is what makes sure it stays that way.
void main() {
  group('what each plan saves', () {
    test('the weekly plan is the yardstick and saves nothing', () {
      expect(PremiumPlan.baseline, PremiumPlan.weekly);
      expect(PremiumPlan.weekly.saving, 0);
      expect(PremiumPlan.weekly.hasSaving, isFalse);
    });

    test('a saving is measured against buying the same span weekly', () {
      // 4 × 99.99 = 399.96, asked 299.99.
      expect(PremiumPlan.monthly.comparisonPrice, closeTo(399.96, 0.001));
      expect(PremiumPlan.monthly.savingPercent, 25);

      // 52 × 99.99 = 5199.48, asked 1099.99.
      expect(PremiumPlan.yearly.comparisonPrice, closeTo(5199.48, 0.001));
      expect(PremiumPlan.yearly.savingPercent, 79);
    });

    test('the longer plan is always the better one', () {
      // If this ever fails, a price was edited into something that makes
      // committing for longer cost more per week — which the screen would
      // still cheerfully present as a saving.
      final byWeek = PremiumPlan.values.map((p) => p.pricePerWeek).toList();
      for (var i = 1; i < byWeek.length; i++) {
        expect(
          byWeek[i],
          lessThan(byWeek[i - 1]),
          reason: '${PremiumPlan.values[i].name} costs more per week than '
              '${PremiumPlan.values[i - 1].name}',
        );
      }
    });

    test('every saving shown is a real one', () {
      for (final plan in PremiumPlan.values.where((p) => p.hasSaving)) {
        expect(plan.price, lessThan(plan.comparisonPrice));
        expect(plan.savingPercent, inInclusiveRange(1, 99));
      }
    });
  });

  group('what opens selected', () {
    test('the popular plan is one of the plans, and not the yardstick', () {
      // Preselecting the weekly plan would be preselecting the worst value on
      // the screen, which is a strange thing to recommend.
      expect(PremiumPlan.values, contains(PremiumPlan.popular));
      expect(PremiumPlan.popular, isNot(PremiumPlan.baseline));
    });

    test('it is the one the screen actually opens on', () {
      expect(PremiumPlan.popular, PremiumPlan.monthly);
    });
  });

  group('the copy matches the numbers', () {
    // The radius and the coin count appear in translated sentences as
    // placeholders. If a translation ever hard-codes them instead, the number
    // in the copy and the number in the code drift apart silently.
    late Map<String, dynamic> tr;
    late Map<String, dynamic> en;

    setUp(() {
      tr = jsonDecode(File('lib/l10n/app_tr.arb').readAsStringSync())
          as Map<String, dynamic>;
      en = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync())
          as Map<String, dynamic>;
    });

    test('the radius is a placeholder, not a number in the sentence', () {
      for (final arb in [tr, en]) {
        expect(arb['premiumBenefitRadius'], contains('{km}'));
        expect(
          arb['premiumBenefitRadius'],
          isNot(contains('${PremiumBenefit.radiusKm}')),
          reason: 'the radius is written into the sentence; changing it in '
              'code would leave this language saying the old number',
        );
      }
    });

    test('the reward benefit promises a doubling, not a figure', () {
      // A number in the copy is a number that goes stale the day the reward
      // track changes; "double" is true whatever the track pays. Both flat
      // figures this replaced failed — 1000 dwarfed the shop, 150 was dwarfed
      // by the free slot it was drawn under.
      for (final arb in [tr, en]) {
        expect(arb['premiumBenefitCoins'], isNot(contains('1000')));
        expect(arb['premiumBenefitCoins'], isNot(contains('150')));
      }
      expect(PremiumBenefit.rewardMultiplier, 2);
    });

    test('both languages carry every premium string', () {
      final trKeys = tr.keys.where((k) => k.startsWith('premium')).toSet();
      final enKeys = en.keys.where((k) => k.startsWith('premium')).toSet();
      expect(trKeys.difference(enKeys), isEmpty, reason: 'missing in English');
      expect(enKeys.difference(trKeys), isEmpty, reason: 'missing in Turkish');
    });

    test('the store requires all three of these on the paywall', () {
      // Apple rejects a subscription screen without them, and it rejects it
      // after review rather than at upload.
      for (final key in const [
        'premiumTerms',
        'premiumPrivacy',
        'premiumRestore',
      ]) {
        expect(tr[key], isNotNull, reason: '$key is missing');
        expect(en[key], isNotNull, reason: '$key is missing');
      }
    });
  });

  test('the wordmark face is bundled', () {
    // The screen sets PREMIUM in a face that is not the app font. If the asset
    // is not declared, Flutter silently falls back to Roboto and the wordmark
    // stops being a wordmark.
    expect(File('assets/fonts/Sevenet7.ttf').existsSync(), isTrue);
    expect(File('pubspec.yaml').readAsStringSync(), contains('Sevenet7'));
  });
}
