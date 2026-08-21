import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Display helpers. All values arrive from the backend in UTC and are converted
/// to local time exactly once, here at the presentation edge.
abstract final class Formatters {
  /// The single grapheme that stands in for a missing photo.
  ///
  /// Grapheme-based rather than `substring(0, 1)`: a name starting with an
  /// emoji or a combining mark would otherwise be sliced in half.
  static String initial(String? label, {Locale? locale}) {
    final trimmed = (label ?? '').trim();
    if (trimmed.isEmpty) return '?';

    final first = trimmed.characters.first;
    // Turkish keeps the dot: the capital of "i" is "İ". Dart's uppercasing is
    // locale-invariant, so without this every Turkish name starting with an i
    // wears the wrong letter — and usernames arrive lowercase.
    if (locale?.languageCode == 'tr' && first == 'i') return 'İ';
    return first.toUpperCase();
  }

  /// Whether two moments fall on the same calendar day, locally.
  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// The separator a chat puts above the first message of each day.
  ///
  /// Today and yesterday get their own words, the rest of the past week gets
  /// its weekday name, and anything older gets a date. A conversation is read
  /// downwards in the present tense, so "Monday" is more use than a number
  /// until it is far enough back that the number is the only honest answer.
  ///
  /// The weekday and date come from [DateFormat] in the reader's locale, so
  /// the order of the parts and the names are the locale's business, not ours.
  static String dayLabel(
    DateTime day,
    Locale locale, {
    required String today,
    required String yesterday,
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    if (sameDay(day, reference)) return today;

    final previous = reference.subtract(const Duration(days: 1));
    if (sameDay(day, previous)) return yesterday;

    final tag = locale.toLanguageTag();
    final midnight = DateTime(reference.year, reference.month, reference.day);
    final elapsed = midnight.difference(DateTime(day.year, day.month, day.day));

    // Inside the last week a weekday name is unambiguous; beyond it, "Monday"
    // could be any of several and the date has to take over.
    return elapsed.inDays < 7
        ? DateFormat.EEEE(tag).format(day)
        : DateFormat.yMMMMd(tag).format(day);
  }

  static String distance(int meters) {
    if (meters < 1000) return '$meters m';
    final km = meters / 1000;
    return '${km.toStringAsFixed(km < 10 ? 1 : 0)} km';
  }

  /// Compact elapsed label: `2 dk`, `3 sa`, `4 g`.
  static String shortAgo(DateTime time, Locale locale) {
    final tr = locale.languageCode == 'tr';
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return tr ? 'şimdi' : 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} ${tr ? 'dk' : 'min'}';
    if (diff.inHours < 24) return '${diff.inHours} ${tr ? 'saat' : 'h'}';
    return '${diff.inDays} ${tr ? 'gün' : 'd'}';
  }

  /// Countdown to expiry: `18 sa 20 dk`.
  static String remaining(Duration duration, Locale locale) {
    final tr = locale.languageCode == 'tr';
    if (duration.isNegative) return tr ? 'süresi doldu' : 'expired';
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    if (hours == 0) return '$minutes ${tr ? 'dk' : 'min'}';
    return '$hours ${tr ? 'sa' : 'h'} $minutes ${tr ? 'dk' : 'min'}';
  }

  static String clock(DateTime time) => DateFormat.Hm().format(time);

  /// Conversation list timestamps: today shows the clock, older shows a date.
  static String conversationTime(DateTime time, Locale locale) {
    final now = DateTime.now();
    final sameDay =
        now.year == time.year && now.month == time.month && now.day == time.day;
    if (sameDay) return DateFormat.Hm().format(time);
    if (now.difference(time).inDays < 7) {
      return DateFormat.E(locale.toLanguageTag()).format(time);
    }
    return DateFormat('dd.MM.yy').format(time);
  }
}
