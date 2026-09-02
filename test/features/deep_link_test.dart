import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/routing/deep_links.dart';
import 'package:giftbox/core/utils/formatters.dart';

String _read(String path) => File(path).readAsStringSync();

/// A QR code that encodes a link nothing listens for is a picture of a link.
void main() {
  group('what a scanned code resolves to', () {
    test('the app scheme carries the friend code', () {
      expect(DeepLinks.codeIn(Uri.parse('giftbox://friend/AB12CD')), 'AB12CD');
      expect(DeepLinks.codeIn(Uri.parse('giftbox://friend/AB12CD/')), 'AB12CD');
    });

    test('so does the web address the QR actually encodes', () {
      // A profile's code encodes https://dropgiftbox.com/u/<code>, not the
      // scheme: a camera pointed at giftbox:// on a phone without the app
      // reports a link it cannot open, which is a dead end.
      expect(
        DeepLinks.codeIn(Uri.parse('https://dropgiftbox.com/u/AB12CD')),
        'AB12CD',
      );
    });

    test('anything else resolves to nothing', () {
      for (final link in [
        'giftbox://friend',
        'giftbox://something/AB12CD',
        'https://dropgiftbox.com/tr/privacy',
        'https://dropgiftbox.com/',
      ]) {
        expect(
          DeepLinks.codeIn(Uri.parse(link)),
          isNull,
          reason: '$link should not look like a friend code',
        );
      }
    });
  });

  group('the platforms know what the scheme means', () {
    test('the QR encodes the address the website serves', () {
      final screen = _read(
        'lib/features/profile/presentation/friend_code_screen.dart',
      );
      expect(screen, contains(r"'https://dropgiftbox.com/u/$friendCode'"));

      // And the website has a route for it, outside the language prefix
      // because a scanned link should not have to guess which language the
      // person scanning it reads.
      expect(_read('frontend/src/routes.jsx'), contains("path: '/u/:code'"));
    });

    test('iOS and Android both register giftbox://', () {
      // Without these the phone has no idea what the scheme means and a scan
      // does nothing, which is indistinguishable from a broken feature.
      final plist = _read('ios/Runner/Info.plist');
      expect(plist, contains('<string>giftbox</string>'));
      expect(plist, contains('CFBundleURLSchemes'));

      final manifest = _read('android/app/src/main/AndroidManifest.xml');
      expect(manifest, contains('android:scheme="giftbox"'));
      expect(manifest, contains('android.intent.category.BROWSABLE'));
    });

    test('the engine is told not to route the link itself', () {
      // Left on, Flutter hands the incoming URI straight to GoRouter as a
      // location — and giftbox://friend/AB12CD is not a route, so the app
      // opened on "GoException: no routes for location". The scheme worked
      // perfectly; the link simply had two readers and one of them could not
      // read it.
      expect(
        _read('ios/Runner/Info.plist'),
        contains('FlutterDeepLinkingEnabled'),
      );
      expect(
        _read('android/app/src/main/AndroidManifest.xml'),
        contains('flutter_deeplinking_enabled'),
      );
    });

    test('a code that leads nowhere says so', () {
      // Silence was the first answer and it was the wrong one: somebody who
      // deliberately pointed a camera at something did ask a question, and an
      // app that opens and does nothing looks broken.
      final source = _read('lib/core/routing/deep_links.dart');
      expect(source, contains('linkProfileMissing'));
      expect(source, contains('AppFeedbackVariant.error'));

      for (final arb in ['lib/l10n/app_tr.arb', 'lib/l10n/app_en.arb']) {
        expect(_read(arb), contains('"linkProfileMissing"'));
        expect(_read(arb), contains('"linkProfileMissingBody"'));
      }
    });

    test('something listens, at launch and while running', () {
      // A link can start the app from nothing, or arrive while it is already
      // open. Reading only one of those is a feature that works exactly half
      // the time, and the half it fails on is the one a reviewer tries.
      final source = _read('lib/core/routing/deep_links.dart');
      expect(source, contains('getInitialLink'));
      expect(source, contains('uriLinkStream'));

      // And it is started at the root, before any screen exists.
      expect(_read('lib/app.dart'), contains('deepLinksProvider'));
    });
  });

  group('when something happened', () {
    const locale = Locale('tr');

    test('just now is not "simdi once"', () {
      // droppedAgo reads "{time} bırakıldı", so the phrase has to stand on
      // its own. Gluing the word onto a compact label produced "şimdi önce
      // bırakıldı", which is not a sentence in any language.
      expect(Formatters.ago(DateTime.now(), locale), 'az önce');
      expect(Formatters.ago(DateTime.now(), const Locale('en')), 'just now');
    });

    test('everything else is a phrase, not a quantity', () {
      final now = DateTime.now();
      expect(
        Formatters.ago(now.subtract(const Duration(minutes: 12)), locale),
        '12 dakika önce',
      );
      expect(
        Formatters.ago(now.subtract(const Duration(hours: 2)), locale),
        '2 saat önce',
      );
      expect(
        Formatters.ago(now.subtract(const Duration(days: 7)), locale),
        '7 gün önce',
      );
    });

    test('the compact one is still there for a chip', () {
      // Two different jobs. "7 gün" fits in a corner; "7 gün önce" reads
      // under a name. The bug was using the first where the second belonged.
      expect(
        Formatters.shortAgo(
          DateTime.now().subtract(const Duration(days: 7)),
          locale,
        ),
        '7 gün',
      );
    });

    test('the lists that read as a sentence use the sentence', () {
      for (final screen in [
        'lib/features/premium/presentation/visitors_screen.dart',
        'lib/features/giftbox/presentation/giftbox_viewers_screen.dart',
      ]) {
        final source = _read(screen);
        expect(source, contains('Formatters.ago('));
        expect(source, isNot(contains('Formatters.shortAgo(')));
      }
    });

    test('the countdown is pinned, and the name is what gives', () {
      // "23 sa 37 dk kaldı" arrived as "23 sa 37 dk kald": a fixed-width chip
      // pushed off the right edge by a Spacer, with the name beside it free
      // to grow. Same shape as the daily reward header, same fix.
      final screen = _read(
        'lib/features/giftbox/presentation/giftbox_detail_screen.dart',
      );
      final row = screen.substring(
        screen.indexOf('label: l10n.viewProfile'),
        screen.indexOf('_RemainingChip(progress:'),
      );
      expect(row, isNot(contains('Spacer()')));
      expect(screen, contains('Expanded('));
    });
  });
}
