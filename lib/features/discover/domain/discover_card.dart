import '../../giftbox/domain/giftbox.dart';
import '../../media/domain/media.dart';

/// A Giftbox in another city, before anybody has paid for it.
///
/// Deliberately not a [Giftbox]. Two things a Giftbox has are missing here and
/// both are missing because the server never sent them: there are no
/// photographs, which are what the coins buy, and there are no coordinates at
/// all.
///
/// The second one is the important one. This is the only place in the app
/// where a stranger four hundred kilometres away is handed to somebody who
/// never asked for them, chosen by which half of the map they are not in. A
/// pin in that context is an address, so the card carries a town and a
/// distance rounded to ten kilometres and stops there. Modelling it as a
/// Giftbox with two empty fields would leave a latitude sitting in the class,
/// waiting for the day somebody fills it in.
class DiscoverCard {
  const DiscoverCard({
    required this.id,
    required this.creator,
    required this.approximateDistanceMeters,
    required this.iconId,
    required this.mediaCount,
    required this.isPremiumCreator,
    required this.createdAt,
    this.city,
  });

  final String id;
  final GiftboxCreator creator;

  /// The town, as the phone that dropped it named it. Null when it could not.
  final String? city;

  /// To the nearest ten kilometres, and no closer.
  final int approximateDistanceMeters;

  final String iconId;

  /// How many photographs are waiting, so the card can say what it holds
  /// before it holds it.
  final int mediaCount;

  final bool isPremiumCreator;
  final DateTime createdAt;

  factory DiscoverCard.fromJson(Map<String, dynamic> json) => DiscoverCard(
    id: json['id'] as String,
    creator: GiftboxCreator.fromJson(json['creator'] as Map<String, dynamic>),
    city: json['city'] as String?,
    approximateDistanceMeters: json['approximateDistanceMeters'] as int? ?? 0,
    iconId: json['iconId'] as String? ?? 'basic',
    mediaCount: json['mediaCount'] as int? ?? 0,
    isPremiumCreator: json['isPremiumCreator'] as bool? ?? false,
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}

/// What the free half of Discover hands over: cards, a balance and a price.
class DiscoverDeck {
  const DiscoverDeck({
    required this.items,
    required this.balance,
    required this.cost,
  });

  final List<DiscoverCard> items;

  /// The balance as the server holds it. Read from here rather than kept by
  /// the app, so a claim on another device shows up on the next deal.
  final int balance;

  /// What one swipe costs. Sent by the server rather than written down here,
  /// because a price in two places is a price one of them will forget.
  final int cost;

  factory DiscoverDeck.fromJson(Map<String, dynamic> json) => DiscoverDeck(
    items: (json['items'] as List<dynamic>? ?? [])
        .map((e) => DiscoverCard.fromJson(e as Map<String, dynamic>))
        .toList(),
    balance: json['balance'] as int? ?? 0,
    cost: json['cost'] as int? ?? 0,
  );
}

/// The same card, paid for, with the photographs.
class DiscoverGiftbox {
  const DiscoverGiftbox({
    required this.id,
    required this.creator,
    required this.approximateDistanceMeters,
    required this.iconId,
    required this.isPremiumCreator,
    required this.createdAt,
    required this.media,
    this.city,
    this.caption,
  });

  final String id;
  final GiftboxCreator creator;
  final String? city;
  final int approximateDistanceMeters;
  final String? caption;
  final String iconId;
  final bool isPremiumCreator;
  final DateTime createdAt;
  final List<Media> media;

  factory DiscoverGiftbox.fromJson(Map<String, dynamic> json) =>
      DiscoverGiftbox(
        id: json['id'] as String,
        creator: GiftboxCreator.fromJson(
          json['creator'] as Map<String, dynamic>,
        ),
        city: json['city'] as String?,
        approximateDistanceMeters:
            json['approximateDistanceMeters'] as int? ?? 0,
        caption: json['caption'] as String?,
        iconId: json['iconId'] as String? ?? 'basic',
        isPremiumCreator: json['isPremiumCreator'] as bool? ?? false,
        createdAt:
            DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.now(),
        media: (json['media'] as List<dynamic>? ?? [])
            .map((e) => Media.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// One swipe, and what it cost.
class DiscoverOpened {
  const DiscoverOpened({
    required this.giftbox,
    required this.balance,
    required this.charged,
  });

  final DiscoverGiftbox giftbox;
  final int balance;

  /// Zero when this Giftbox had already been paid for — a retry after a
  /// dropped connection. The falling "-15" reads this rather than the app's
  /// own arithmetic, so it is never shown for money that did not move.
  final int charged;

  factory DiscoverOpened.fromJson(Map<String, dynamic> json) => DiscoverOpened(
    giftbox: DiscoverGiftbox.fromJson(json['giftbox'] as Map<String, dynamic>),
    balance: json['balance'] as int? ?? 0,
    charged: json['charged'] as int? ?? 0,
  );
}
