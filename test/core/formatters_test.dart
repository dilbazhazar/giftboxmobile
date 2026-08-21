import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/utils/formatters.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  // Month and weekday names for the locales these tests read.
  setUpAll(initializeDateFormatting);

  const tr = Locale('tr');

  group('distance', () {
    test('renders metres below a kilometre', () {
      expect(Formatters.distance(120), '120 m');
      expect(Formatters.distance(999), '999 m');
    });

    test('renders kilometres above a kilometre', () {
      expect(Formatters.distance(1200), '1.2 km');
      expect(Formatters.distance(30000), '30 km');
    });
  });

  group('remaining', () {
    test('shows hours and minutes', () {
      expect(
        Formatters.remaining(const Duration(hours: 18, minutes: 20), tr),
        '18 sa 20 dk',
      );
    });

    test('shows only minutes under an hour', () {
      expect(Formatters.remaining(const Duration(minutes: 42), tr), '42 dk');
    });

    test('marks an elapsed lifetime as expired', () {
      expect(
        Formatters.remaining(const Duration(minutes: -1), tr),
        'süresi doldu',
      );
    });
  });

  group('Formatters.initial', () {
    test('uses the first letter of the name', () {
      expect(Formatters.initial('Hazar Dilbaz'), 'H');
    });

    test('keeps Turkish letters intact', () {
      expect(Formatters.initial('Şeyma'), 'Ş');
      expect(Formatters.initial('ırmak'), 'I');
      expect(Formatters.initial('çınar'), 'Ç');
    });

    test('capitalises i the Turkish way in Turkish', () {
      // Dart uppercases locale-invariantly, so "irem" would otherwise show an
      // undotted I on the avatar of every Turkish name starting with an i.
      expect(Formatters.initial('irem', locale: const Locale('tr')), 'İ');
      expect(Formatters.initial('irem', locale: const Locale('en')), 'I');
      expect(Formatters.initial('irem'), 'I');
    });

    test('does not slice a multi-code-unit character in half', () {
      expect(Formatters.initial('🎁 Giftbox'), '🎁');
    });

    test('falls back when there is no name to work with', () {
      expect(Formatters.initial(null), '?');
      expect(Formatters.initial('   '), '?');
    });
  });

  group('Formatters.dayLabel', () {
    // A fixed Thursday, so "last week" means the same thing every run.
    final now = DateTime(2026, 8, 20, 15, 0);
    const tr = Locale('tr');
    const en = Locale('en');

    String label(DateTime day, Locale locale) => Formatters.dayLabel(
      day,
      locale,
      today: locale.languageCode == 'tr' ? 'Bugün' : 'Today',
      yesterday: locale.languageCode == 'tr' ? 'Dün' : 'Yesterday',
      now: now,
    );

    test('today and yesterday get words, not dates', () {
      expect(label(DateTime(2026, 8, 20, 9), tr), 'Bugün');
      expect(label(DateTime(2026, 8, 19, 23, 59), tr), 'Dün');
      expect(label(DateTime(2026, 8, 20, 9), en), 'Today');
    });

    test('the rest of the week is a weekday name, in the reader language', () {
      // Monday of the same week.
      expect(label(DateTime(2026, 8, 17), tr), 'Pazartesi');
      expect(label(DateTime(2026, 8, 17), en), 'Monday');
    });

    test('a full week back stops being a weekday', () {
      // Seven days is where "Thursday" starts meaning two different days.
      final older = label(DateTime(2026, 8, 13), tr);
      expect(older, isNot('Perşembe'));
      expect(older, contains('2026'));
    });

    test('older days are dated in the reader locale', () {
      expect(label(DateTime(2025, 12, 31), tr), contains('Aralık'));
      expect(label(DateTime(2025, 12, 31), en), contains('December'));
    });

    test('the day boundary is the calendar, not twenty-four hours', () {
      // A minute past midnight is a new day, even though it is minutes ago.
      expect(Formatters.sameDay(DateTime(2026, 8, 20, 0, 1), now), isTrue);
      expect(Formatters.sameDay(DateTime(2026, 8, 19, 23, 59), now), isFalse);
    });
  });
}
