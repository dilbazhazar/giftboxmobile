import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/theme/app_theme.dart';
import 'package:giftbox/core/widgets/app_sheet.dart';

/// The sheet container paints its own grabber. Material paints one too when
/// the theme asks for it, and the two stack into what reads as two sheets.
void main() {
  Widget host(void Function(BuildContext) onPressed) => MaterialApp(
    theme: AppTheme.light,
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => onPressed(context),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );

  testWidgets('a sheet shows exactly one grabber', (tester) async {
    await tester.pumpWidget(
      host(
        (context) => showAppSheet<void>(
          context: context,
          title: 'Message requests',
          child: const SizedBox(height: 120),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Message requests'), findsOneWidget);
    // Material's own handle is a semantics-annotated widget; ours is a plain
    // container, so counting the Material one is what catches the regression.
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.bySemanticsLabel('Dismiss'),
      ),
      findsNothing,
      reason: 'the theme grabber must stay off; the container draws its own',
    );
  });

  testWidgets('the theme still asks for a grabber by default', (tester) async {
    // Guards the other direction: sheets opened straight from Material still
    // get a handle, so turning it off in showAppSheet is a deliberate local
    // choice rather than the whole app quietly losing it.
    expect(AppTheme.light.bottomSheetTheme.showDragHandle, isTrue);
  });
}
