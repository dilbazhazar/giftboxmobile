import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/features/premium/presentation/daily_rewards_header.dart';
import 'package:giftbox/features/premium/presentation/watch_ad_button.dart';
import 'package:giftbox/l10n/gen/app_localizations.dart';

/// Every phone this app runs on, at the width it runs at.
///
/// Not a sample. The header carries a balance, two round buttons and a close
/// button, and it broke on a 393-point screen — which is a size somebody was
/// holding, not an edge case. These are the logical widths of the devices iOS
/// 15 and our Android minimum still cover.
const _widths = <String, double>{
  'iPhone SE (1st gen)': 320,
  'iPhone 12 mini': 360,
  'iPhone SE (3rd gen)': 375,
  'iPhone 14': 390,
  'iPhone 15 Pro': 393,
  'iPhone 15 Pro Max': 430,
  'iPad portrait': 768,
};

/// A balance nobody will ever have, so nobody's ever will be wider.
const _hugeBalance = 999999999;

void main() {
  /// Builds the header on its own, which is the reason it is a public widget
  /// in its own file: no router, no server, no rest of the screen.
  Future<void> pump(
    WidgetTester tester, {
    required double width,
    required int adsRemaining,
    required double caption,
    int balance = _hugeBalance,
  }) async {
    tester.view.physicalSize = Size(width * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('tr'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData.dark(),
        home: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                DailyRewardsHeader(
                  balance: balance,
                  adsRemaining: adsRemaining,
                  adAmount: 15,
                  adResetsAt: DateTime.now().add(
                    const Duration(hours: 6, minutes: 4, seconds: 38),
                  ),
                  watchingAd: false,
                  captionReveal: AlwaysStoppedAnimation<double>(caption),
                  onWatchAd: () {},
                  onDiagnose: () {},
                  onBuyCoins: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  group('the header fits every screen it is drawn on', () {
    for (final entry in _widths.entries) {
      for (final state in const {'offering': 3, 'counting down': 0}.entries) {
        for (final caption in const [0.0, 1.0]) {
          final opened = caption == 1.0 ? 'caption out' : 'caption in';

          testWidgets('${entry.key} — ${state.key}, $opened', (tester) async {
            await pump(
              tester,
              width: entry.value,
              adsRemaining: state.value,
              caption: caption,
            );

            // A RenderFlex that overflows throws during layout and the
            // framework hands it over here. The yellow stripe on a device is
            // the same failure, seen too late.
            expect(
              tester.takeException(),
              isNull,
              reason: '${entry.key} at ${entry.value}pt overflowed',
            );

            // Nothing drawn wider than the screen, which is the other way a
            // row goes wrong: no exception, and content off the edge.
            final header = tester.getSize(find.byType(DailyRewardsHeader));
            expect(header.width, lessThanOrEqualTo(entry.value));
          });
        }
      }
    }

    testWidgets('the close button is not in the header at all',
        (tester) async {
      // Twice adjusted, twice "still not in the corner": a padded row can
      // only approach a corner. The close is pinned to the screen's own
      // corner now, so the header must not carry one — two close buttons is
      // the only thing worse than a wandering one.
      await pump(tester, width: 393, adsRemaining: 3, caption: 1);
      expect(find.byIcon(Icons.close), findsNothing);

      // And the screen pins it with no padding of its own in the way.
      final screen = File(
        'lib/features/premium/presentation/daily_rewards_screen.dart',
      ).readAsStringSync();
      expect(screen, contains('top: 0,'));
      expect(screen, contains('GlassCloseButton('));
    });

    testWidgets('the title does not move when the caption opens',
        (tester) async {
      // The caption's line keeps its height whether the words are out or not,
      // so opening them does not shove the rest of the screen down.
      final positions = <double>[];

      for (final caption in const [0.0, 1.0]) {
        await pump(
          tester,
          width: 393,
          adsRemaining: 3,
          caption: caption,
        );
        positions.add(
          tester.getTopLeft(find.text('GiftCoin Topla')).dy,
        );
      }

      expect(positions.first, positions.last);
    });

    testWidgets('the caption has the whole width to say it in',
        (tester) async {
      // The point of moving it off the row. On the narrowest phone we support,
      // holding a balance nobody will ever have, the caption still gets more
      // room than the entire row had left over before.
      await pump(tester, width: 320, adsRemaining: 3, caption: 1);

      final caption = tester.getSize(find.byType(WatchAdCaption));
      expect(caption.width, greaterThan(280));
      expect(caption.height, WatchAdCaption.height);
    });
  });

  group('the countdown', () {
    test('reads as hours, minutes and seconds', () {
      expect(
        WatchAdCaption.countdown(
          const Duration(hours: 6, minutes: 4, seconds: 38),
        ),
        '06:04:38',
      );
      expect(WatchAdCaption.countdown(const Duration(seconds: 9)), '00:00:09');
    });

    test('never counts below zero', () {
      expect(
        WatchAdCaption.countdown(const Duration(seconds: -5)),
        '00:00:00',
      );
    });
  });
}
