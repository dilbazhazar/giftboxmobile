import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/theme/app_theme.dart';
import 'package:giftbox/features/auth/presentation/welcome_screen.dart';
import 'package:giftbox/l10n/gen/app_localizations.dart';

/// The two provider marks, measured rather than read.
///
/// Source-reading would not have caught what was wrong here: the widget asked
/// `CustomPaint` for an 18×22 mark and looked correct, but `CustomPaint`'s
/// size is only a preference — under the button's tight 22×22 icon slot it was
/// ignored and the painter was handed a square, drawing Apple's logo a quarter
/// wider than it is. Only laying it out and measuring the result says so.
void main() {
  Widget host(Widget child) => MaterialApp(
    theme: AppTheme.light,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      // The same tight square the sign-in button gives its icon.
      body: Center(child: SizedBox.square(dimension: 22, child: child)),
    ),
  );

  testWidgets('the Apple mark keeps its own proportions in a square slot', (
    tester,
  ) async {
    await tester.pumpWidget(host(const AppleMark()));
    await tester.pumpAndSettle();

    final painted = tester.getSize(
      find.descendant(
        of: find.byType(AppleMark),
        matching: find.byType(CustomPaint),
      ),
    );

    // Apple's own button sizes the mark width: fontSize * (25 / 31),
    // height: fontSize. Anything else is their logo redrawn, which their
    // guidelines forbid as surely as tracing it would be.
    expect(painted.width / painted.height, closeTo(25 / 31, 0.01));

    // And it fits the slot rather than being clipped by it.
    expect(painted.height, lessThanOrEqualTo(22));
    expect(painted.width, lessThanOrEqualTo(22));
  });

  testWidgets('it is not the square it used to be', (tester) async {
    await tester.pumpWidget(host(const AppleMark()));
    await tester.pumpAndSettle();

    final painted = tester.getSize(
      find.descendant(
        of: find.byType(AppleMark),
        matching: find.byType(CustomPaint),
      ),
    );

    expect(
      painted.width,
      lessThan(painted.height),
      reason: 'a square apple is the bug this test exists for',
    );
  });
}
