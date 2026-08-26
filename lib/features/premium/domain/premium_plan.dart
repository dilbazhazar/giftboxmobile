import 'package:flutter/foundation.dart';

/// What a subscription costs and what it is worth against the alternative.
///
/// The weekly plan is the yardstick. Every other plan is the same access bought
/// further ahead, so its saving is whatever it undercuts the weekly rate by
/// over the same span. Writing "%25" beside a price by hand is how a price
/// change quietly turns a discount into a lie — so nothing here is written by
/// hand except the prices themselves.
enum PremiumPlan {
  // Prefixed with the app's name because Apple makes subscription product ids
  // unique across the whole developer account, for ever — the bare names were
  // already spent by an earlier app and even deletion does not free them.
  weekly(weeks: 1, price: 99.99, productId: 'giftbox_premium_weekly'),
  monthly(weeks: 4, price: 299.99, productId: 'giftbox_premium_monthly'),
  yearly(weeks: 52, price: 1099.99, productId: 'giftbox_premium_yearly');

  const PremiumPlan({
    required this.weeks,
    required this.price,
    required this.productId,
  });

  /// How long it buys, counted in the yardstick's unit.
  final int weeks;

  /// What App Store Connect calls it. The server holds the same three
  /// strings, and all three places have to agree character for character — a
  /// mismatch is not an error anyone sees, it is a purchase that verifies
  /// and then grants nothing.
  final String productId;

  static PremiumPlan? byProductId(String id) {
    for (final plan in values) {
      if (plan.productId == id) return plan;
    }
    return null;
  }

  /// Turkish lira. Mock until the stores are wired: these have to match the
  /// products created in App Store Connect and Play Console exactly, and the
  /// price the store reports is the one that must be shown.
  final double price;

  /// The one every price is compared against.
  static const baseline = PremiumPlan.weekly;

  /// Selected when the screen opens, and marked as the one most people take.
  ///
  /// Preselecting is not a trick here: a screen that opens with nothing chosen
  /// asks the reader to make two decisions — which plan, then whether to buy —
  /// when they came to make one.
  static const popular = PremiumPlan.monthly;

  /// What this span would cost at the weekly rate.
  double get comparisonPrice => baseline.price * weeks;

  /// How much of that it undercuts, 0–1. Zero for the yardstick itself.
  double get saving {
    if (this == baseline) return 0;
    return 1 - (price / comparisonPrice);
  }

  /// The saving as whole percent, rounded the way it is displayed.
  int get savingPercent => (saving * 100).round();

  /// True when there is a saving worth putting on a badge.
  bool get hasSaving => savingPercent > 0;

  /// What it works out to per week — the number that makes the plans
  /// comparable at a glance, which is the whole point of showing three.
  double get pricePerWeek => price / weeks;
}

/// Everything a premium subscription includes.
///
/// Ordered by what is most worth having rather than by what is easiest to
/// build: the radius is the reason to buy, and it goes first.
enum PremiumBenefit {
  radius,
  badge,
  unlimited,
  coins,
  visitors;

  /// The radius premium unlocks, in kilometres. Referred to in the copy, so it
  /// lives here rather than inside a translated string where changing it would
  /// mean changing every language.
  static const radiusKm = 30;

  /// What premium does to the daily reward: doubles it. The premium slot
  /// pays exactly what the free slot pays that day, so it is never drawn
  /// beside a bigger number — the mistake both flat figures made, in
  /// opposite directions. The server enforces the same rule in
  /// `DailyRewards.PremiumFor`; a contract test holds the two together.
  static const rewardMultiplier = 2;
}

@immutable
class PremiumOffer {
  const PremiumOffer({required this.plan, required this.selected});

  final PremiumPlan plan;
  final bool selected;
}
