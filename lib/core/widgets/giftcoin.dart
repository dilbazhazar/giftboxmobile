import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// The GiftCoin mark.
///
/// One widget rather than an `Image.asset` written out wherever coins appear,
/// so the day the artwork changes it changes in one place — and so nothing can
/// quietly go on using the painted placeholder this replaced.
class GiftCoinMark extends StatelessWidget {
  const GiftCoinMark({super.key, this.size = 24});

  final double size;

  /// The bag, used for a balance and anywhere a single coin is meant.
  static const asset = 'assets/brand/coins/giftcoin.png';

  @override
  Widget build(BuildContext context) => Image.asset(
    asset,
    width: size,
    height: size,
    // The bags are drawn with room around them; letting them fill the box
    // keeps a 20px coin the same weight as a 20px icon beside it.
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
  );
}

/// A balance, grouped the way money is read.
///
/// 1.490 rather than 1490, and 1.125.480 rather than a number nobody can take
/// in at a glance. Grouped by the reader's locale, not by ours: the separator
/// is a full stop in Turkish and a comma in English, and getting it backwards
/// makes a balance look like a decimal.
String formatGiftCoins(BuildContext context, int amount) =>
    NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    ).format(amount);

/// The balance with its mark, as one thing.
class GiftCoinBalance extends StatelessWidget {
  const GiftCoinBalance({
    super.key,
    required this.amount,
    this.size = 22,
    this.fontSize = 15,
    this.color,
  });

  final int amount;
  final double size;
  final double fontSize;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GiftCoinMark(size: size),
        SizedBox(width: size * 0.3),
        // Flexible, because this is the only thing in a header row whose
        // width nobody controls: the number is however long somebody's
        // balance is. Everything beside it is a fixed control that has to
        // stay where it is, so when a row runs out of space the number is
        // what gives — a shortened balance a tap away from the exact figure,
        // rather than a close button pushed off the screen.
        Flexible(
          child: Text(
            formatGiftCoins(context, amount),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: color ?? Theme.of(context).textTheme.titleMedium?.color,
            ),
          ),
        ),
      ],
    );
  }
}
