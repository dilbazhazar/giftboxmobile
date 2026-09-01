import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/gen/app_localizations.dart';

/// Types the dots for you.
///
/// Somebody entering a birthday types eight digits and expects the separators
/// to appear: `12101999` becomes `12.10.1999` while they type. The formatter
/// works on the digits alone and re-inserts the dots every keystroke, which is
/// the only version that also behaves on the way back out — a formatter that
/// merely appends a dot after the second character leaves a trailing `12.`
/// when the third digit is deleted, and then refuses the next one.
class BirthDateInputFormatter extends TextInputFormatter {
  const BirthDateInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final capped = digits.length > 8 ? digits.substring(0, 8) : digits;

    final buffer = StringBuffer();
    for (var i = 0; i < capped.length; i++) {
      // After the day and after the month, never at the very end: a dot
      // hanging off the last character looks like a field waiting for
      // something that is not coming.
      if (i == 2 || i == 4) buffer.write('.');
      buffer.write(capped[i]);
    }

    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      // Always at the end. Anything cleverer fights the person who is holding
      // backspace, and nobody edits the middle of a date.
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// A birthday, typed or picked, and never editable afterwards.
class BirthDateField extends StatelessWidget {
  const BirthDateField({
    super.key,
    required this.controller,
    required this.enabled,
    required this.onChanged,
    required this.onPick,
    this.error,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onChanged;
  final VoidCallback onPick;

  /// Shown under the field once somebody has tried to submit.
  final String? error;

  /// The eight digits, or null when there are not eight of them.
  static DateTime? parse(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 8) return null;

    final day = int.tryParse(digits.substring(0, 2));
    final month = int.tryParse(digits.substring(2, 4));
    final year = int.tryParse(digits.substring(4));
    if (day == null || month == null || year == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    if (year < 1900) return null;

    final date = DateTime(year, month, day);
    // February the 31st parses into March; a date that moved is a date that
    // was never real.
    if (date.day != day || date.month != month || date.year != year) {
      return null;
    }
    return date;
  }

  /// Whole years, counting the birthday that has not arrived yet — the same
  /// arithmetic the server does, so the app never promises what it refuses.
  static int ageOn(DateTime birth, DateTime today) {
    var age = today.year - birth.year;
    if (today.month < birth.month ||
        (today.month == birth.month && today.day < birth.day)) {
      age--;
    }
    return age;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          enabled: enabled,
          keyboardType: TextInputType.number,
          inputFormatters: const [BirthDateInputFormatter()],
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            hintText: l10n.birthDateHint,
            errorText: error,
            suffixIcon: IconButton(
              icon: Icon(
                Icons.calendar_today_outlined,
                size: 19,
                color: palette.mutedText,
              ),
              tooltip: l10n.birthDatePick,
              onPressed: enabled ? onPick : null,
            ),
          ),
        ),
      ],
    );
  }
}
