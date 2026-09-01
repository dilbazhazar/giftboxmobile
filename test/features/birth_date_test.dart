import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/features/auth/presentation/birth_date_field.dart';

/// Typing a birthday, and the arithmetic that decides whether it is allowed.
void main() {
  const formatter = BirthDateInputFormatter();

  /// Types [input] one character at a time, the way a person does, so the
  /// formatter is exercised on every intermediate value rather than once on
  /// a finished string.
  String type(String input) {
    var value = TextEditingValue.empty;
    for (final char in input.split('')) {
      final next = TextEditingValue(
        text: value.text + char,
        selection: TextSelection.collapsed(offset: value.text.length + 1),
      );
      value = formatter.formatEditUpdate(value, next);
    }
    return value.text;
  }

  /// Holds backspace [times] from [start].
  String erase(String start, int times) {
    var value = TextEditingValue(
      text: start,
      selection: TextSelection.collapsed(offset: start.length),
    );
    for (var i = 0; i < times; i++) {
      if (value.text.isEmpty) break;
      final shorter = value.text.substring(0, value.text.length - 1);
      value = formatter.formatEditUpdate(
        value,
        TextEditingValue(
          text: shorter,
          selection: TextSelection.collapsed(offset: shorter.length),
        ),
      );
    }
    return value.text;
  }

  group('the dots type themselves', () {
    test('eight digits become a date', () {
      expect(type('12101999'), '12.10.1999');
    });

    test('the dots arrive with the digit after them, not before', () {
      // A dot hanging off the end looks like a field waiting for something
      // that is not coming.
      expect(type('1'), '1');
      expect(type('12'), '12');
      expect(type('121'), '12.1');
      expect(type('1210'), '12.10');
      expect(type('12101'), '12.10.1');
    });

    test('deleting walks back the same way', () {
      // The bug this shape avoids: a formatter that appends a dot after the
      // second character leaves "12." when the third digit goes, and then
      // refuses the next one.
      expect(erase('12.10.1999', 1), '12.10.199');
      expect(erase('12.10.1999', 2), '12.10.19');
      expect(erase('12.10.1999', 3), '12.10.1');

      // One press, and both the digit and the dot it was holding up go. The
      // alternative leaves "12.10." on screen and costs a second press to
      // remove a character nobody typed.
      expect(erase('12.10.1999', 4), '12.10');
      expect(erase('12.10.1999', 5), '12.1');
      expect(erase('12.10.1999', 6), '12');
      expect(erase('12.10.1999', 7), '1');
      expect(erase('12.10.1999', 8), '');
    });

    test('a ninth digit is not accepted', () {
      expect(type('121019999'), '12.10.1999');
    });

    test('pasted punctuation is ignored, digits are kept', () {
      expect(type('12/10/1999'), '12.10.1999');
      expect(type('12.10.1999'), '12.10.1999');
    });
  });

  group('what counts as a date', () {
    test('a complete one parses', () {
      expect(BirthDateField.parse('12.10.1999'), DateTime(1999, 10, 12));
    });

    test('an incomplete one does not', () {
      expect(BirthDateField.parse('12.10.19'), isNull);
      expect(BirthDateField.parse(''), isNull);
    });

    test('a date that never existed does not', () {
      // 31 February parses into March in a naive implementation. A date that
      // moved is a date that was never real.
      expect(BirthDateField.parse('31.02.1999'), isNull);
      expect(BirthDateField.parse('32.01.1999'), isNull);
      expect(BirthDateField.parse('12.13.1999'), isNull);
    });

    test('a leap day in a leap year does', () {
      expect(BirthDateField.parse('29.02.2000'), DateTime(2000, 2, 29));
      expect(BirthDateField.parse('29.02.1999'), isNull);
    });
  });

  group('the age it works out', () {
    final today = DateTime(2026, 9, 1);

    test('counts the birthday that has not arrived yet', () {
      // Eighteen tomorrow is seventeen today, and seventeen cannot register.
      expect(BirthDateField.ageOn(DateTime(2008, 9, 2), today), 17);
      expect(BirthDateField.ageOn(DateTime(2008, 9, 1), today), 18);
      expect(BirthDateField.ageOn(DateTime(2008, 8, 31), today), 18);
    });

    test('agrees with the server, which is the one that decides', () {
      // Both sides count whole years the same way; the app draws the line so
      // nobody types a date only to be refused a screen later, and the server
      // draws it because a client is a messenger.
      final server = File(
        'backend/src/Giftbox.Application/Auth/AuthService.cs',
      ).readAsStringSync();
      expect(server, contains('MinimumAge = 18'));
      expect(server, contains('if (birth > today.AddYears(-age)) age--;'));
    });
  });
}
