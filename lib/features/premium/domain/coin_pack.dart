import 'package:flutter/foundation.dart';

/// A bag of GiftCoins, as sold.
///
/// Consumable rather than a subscription: bought once, added to a balance, and
/// gone when it is spent. That distinction is the whole product description —
/// people have been trained by a decade of apps to assume anything they buy
/// might quietly renew, and the only cure is saying plainly that this one does
/// not.
/// The amounts are multiples of what a Discover swipe costs, on purpose.
/// A pack is bought to be spent, and 500 coins at 15 a swipe is 33 swipes
/// with 5 coins stranded at the bottom of the balance — small enough to be
/// worthless, visible enough to read as theft. Every pack here divides
/// cleanly: 10, 20, 40 and 100 swipes.
///
/// The ladder is priced so each step up is strictly better value —
/// 3,00 → 2,75 → 2,50 → 2,00 lira per swipe. The first version priced the
/// second pack at exactly the first pack's rate, which put a computed "0%
/// better" on its tile and answered "why buy bigger" with nothing.
enum CoinPack {
  small(coins: 150, price: 29.99, art: '150'),
  medium(coins: 300, price: 54.99, art: '300'),
  large(coins: 600, price: 99.99, art: '600'),
  huge(coins: 1500, price: 199.99, art: '1500');

  const CoinPack({
    required this.coins,
    required this.price,
    required this.art,
  });

  /// What lands in the balance.
  final int coins;

  /// Turkish lira. Mock until the stores are wired: these have to match the
  /// products created in App Store Connect and Play Console exactly, and once
  /// they exist the price shown must come from the store rather than from
  /// here — a store localises, discounts, and is the only thing that knows
  /// what the buyer will actually be charged.
  final double price;

  final String art;

  String get asset => 'assets/brand/coins/$art.png';

  /// What the store actually calls it — which is not always what the
  /// pattern says it should.
  ///
  /// App-prefixed like the subscriptions: Apple treats product ids as spent
  /// for ever once used anywhere in the account, so a name another app has
  /// touched is a name this one can never have.
  ///
  /// The double s in the 300 pack is NOT a typo and must never be "fixed".
  /// The clean id was created in App Store Connect, deleted by mistake, and
  /// is now spent for ever — the same rule that forced the prefix. The id is
  /// invisible to users; the only way it can hurt anybody is if somebody
  /// tidies it here and silently disconnects the live product.
  String get productId => switch (this) {
    CoinPack.medium => 'giftbox_coinss_300',
    _ => 'giftbox_coins_$coins',
  };

  /// How much better value than the smallest bag, 0–1.
  ///
  /// Computed rather than written on the tiles by hand, for the same reason
  /// the subscription savings are: a price change that leaves a stale badge
  /// behind turns a discount into a false claim.
  double get valueOverSmallest {
    const base = CoinPack.small;
    if (this == base) return 0;
    final mine = price / coins;
    final theirs = base.price / base.coins;
    return 1 - (mine / theirs);
  }

  int get valuePercent => (valueOverSmallest * 100).round();

  bool get hasValueBadge => valuePercent > 0;

  /// The one the tile is drawn around.
  ///
  /// Not the cheapest and not the biggest: the pack somebody who has decided
  /// to buy something usually lands on. Marking it is a recommendation, and a
  /// recommendation is only worth anything if it is one thing.
  static const popular = CoinPack.large;

  bool get isPopular => this == popular;
}

@immutable
class CoinPurchaseResult {
  const CoinPurchaseResult({required this.pack, required this.balance});

  final CoinPack pack;
  final int balance;
}
