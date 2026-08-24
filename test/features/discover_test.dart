import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/theme/app_theme.dart';
import 'package:giftbox/features/auth/domain/gender.dart';
import 'package:giftbox/features/auth/presentation/gender_choice.dart';
import 'package:giftbox/features/discover/domain/discover_card.dart';
import 'package:giftbox/features/moderation/data/report_repository.dart';
import 'package:giftbox/l10n/gen/app_localizations.dart';

String _read(String path) => File(path).readAsStringSync();

/// The same file with its comments taken out.
///
/// These tests assert that certain things are *absent* from a source file, and
/// the prose explaining why they are absent naturally mentions them. Without
/// this, writing down the reason for a rule breaks the test that enforces it.
String _code(String path) => const LineSplitter()
    .convert(_read(path))
    .where((line) => !line.trimLeft().startsWith('//'))
    .join(String.fromCharCode(10));

/// Who the map shows, and what the far half of it costs.
void main() {
  group('the answer an account gives once', () {
    test('the filter never offers somebody their own side', () {
      // Two buttons, and the second is always the other half. "Only people
      // like me" is a filter for avoiding somebody rather than for finding
      // anybody, and the map is for finding.
      expect(Gender.female.opposite, Gender.male);
      expect(Gender.male.opposite, Gender.female);
    });

    testWidgets('nothing is preselected', (tester) async {
      Gender? chosen;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: GenderChoice(
              value: null,
              onChanged: (value) => chosen = value,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // A default on a question that cannot be re-answered is a guess half the
      // people who tap past it are stuck with.
      expect(chosen, isNull);

      await tester.tap(find.byIcon(Icons.female_rounded));
      expect(chosen, Gender.female);

      await tester.tap(find.byIcon(Icons.male_rounded));
      expect(chosen, Gender.male);
    });

    test('there is no way to change it after the first answer', () {
      // The server refuses a second answer, and the app must not offer one:
      // a button that always fails is worse than no button. Registration and
      // the one-time question are the only two callers.
      final callers = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) => f.readAsStringSync().contains('setGender('))
          .map((f) => f.path.split(Platform.pathSeparator).last)
          .toSet();

      expect(
        callers,
        {
          'auth_repository.dart',
          'auth_controller.dart',
          'gender_question_screen.dart',
        },
        reason: 'a fourth caller is an edit path this feature does not have',
      );
    });

    test('the map is not opened before the question is answered', () {
      final router = _read('lib/core/routing/app_router.dart');
      expect(router, contains('auth.user?.gender == null'));
      expect(router, contains('AppRoutes.genderQuestion'));
    });
  });

  group('what a Discover card is allowed to know', () {
    test('a card carries no coordinates, paid for or not', () {
      // The one place in the app where a stranger hundreds of kilometres away
      // is handed to somebody who never asked for them. A pin there is an
      // address, so the field does not exist to be filled in later.
      final source = _code('lib/features/discover/domain/discover_card.dart');
      expect(source, isNot(contains('latitude')));
      expect(source, isNot(contains('longitude')));
    });

    test('an unpaid card carries no photographs', () {
      // The deck is free and the pictures are what the coins buy. A paywall
      // drawn in the app is one a proxy reads straight through.
      final card = DiscoverCard.fromJson(const {
        'id': 'a',
        'creator': {'id': 'b', 'username': 'someone'},
        'city': 'Ankara',
        'approximateDistanceMeters': 350000,
        'mediaCount': 2,
        // Even if a server ever sent these, there is nowhere for them to land.
        'media': [
          {'id': 'm', 'type': 'GIFTBOX'},
        ],
        'latitude': 39.9,
        'longitude': 32.8,
      });

      expect(card.mediaCount, 2);
      expect(card.city, 'Ankara');
      expect(
        card.toString(),
        isNot(contains('39.9')),
        reason: 'the coordinate had nowhere to go',
      );
    });

    test('the distance is only ever a rounded one', () {
      final server = _read(
        'backend/src/Giftbox.Application/Giftboxes/DiscoverService.cs',
      );
      // Rounded on the server rather than in the app: a value the app rounds
      // is a value the app was sent.
      expect(server, contains('Math.Round(meters / 10_000.0) * 10_000'));
    });
  });

  group('what a swipe costs', () {
    test('the price is the server\'s to state', () {
      final screen = _read(
        'lib/features/discover/presentation/discover_screen.dart',
      );
      // Taken from the deck, so a price change on the server reaches the
      // sentence people read without an app release.
      expect(screen, contains('_cost = deck.cost'));
    });

    test('the sentence about it has a hole for the number', () {
      for (final arb in ['lib/l10n/app_tr.arb', 'lib/l10n/app_en.arb']) {
        final source = _read(arb);
        final line = source
            .split('\n')
            .firstWhere((l) => l.contains('"discoverIntroCost"'));
        expect(
          line,
          contains('{amount}'),
          reason: 'a price written into prose is a price that goes stale in it',
        );
        expect(line, isNot(contains('15')));
      }
    });

    test('the deduction is only animated when money moved', () {
      final screen = _read(
        'lib/features/discover/presentation/discover_screen.dart',
      );
      // A re-open after a dropped connection charges nothing, and a falling
      // "-15" over it would be the app telling somebody it took money it did
      // not take.
      expect(screen, contains('if (result.charged > 0)'));
    });

    test('coins cannot reach inside the circle premium sells', () {
      final server = _read(
        'backend/src/Giftbox.Application/Giftboxes/DiscoverService.cs',
      );
      expect(server, contains('BeyondMeters = AccessRadius.Premium'));
      expect(server, contains('ErrorCodes.DiscoverTooClose'));
    });

    test('a charge is claimed before the money moves', () {
      // The order is the whole correctness argument: if the balance cannot
      // cover it, the charge throws and the claim unwinds with the
      // transaction. The other way round leaves a balance already reduced
      // when the claim turns out to be a duplicate.
      final server = _read(
        'backend/src/Giftbox.Application/Giftboxes/DiscoverService.cs',
      );
      final claim = server.indexOf('TryClaimAsync');
      final apply = server.indexOf('coins.ApplyAsync');
      expect(claim, greaterThan(0));
      expect(apply, greaterThan(claim));
    });

    test('the balance moves in SQL, never read-then-written', () {
      final repo = _read(
        'backend/src/Giftbox.Infrastructure/Persistence/GiftCoinRepository.cs',
      );
      expect(repo, contains('"GiftCoins" = "GiftCoins" + {0}'));
      expect(repo, contains('"GiftCoins" + {0} >= 0'));

      // The daily reward used to do it the other way. Safe while nothing
      // subtracted; a lost update the day Discover did.
      final rewards = _code(
        'backend/src/Giftbox.Application/Premium/DailyRewardService.cs',
      );
      expect(rewards, isNot(contains('me.GiftCoins +=')));
    });
  });

  group('what the feed does when the money runs out', () {
    test('a Giftbox already paid for is not dealt again', () {
      // Reported from a device: the balance ran out, the shop was declined,
      // "start swiping" was pressed, and the Giftbox that had just been bought
      // came back as the first card — which looks exactly like being charged
      // twice for it. The server excludes anything opened; the app was
      // re-dealing its own local list.
      final screen = _code(
        'lib/features/discover/presentation/discover_screen.dart',
      );
      expect(
        screen,
        contains('_cards.where((c) => !_opened.containsKey(c.id))'),
      );
    });

    test('declining the shop does not restart the feed', () {
      final screen = _code(
        'lib/features/discover/presentation/discover_screen.dart',
      );
      // It returns to the last card that was paid for. Leaving somebody on one
      // that cannot open shows a black rectangle; sending them to the opening
      // screen deals the feed again.
      expect(screen, contains('final paid = _lastPaid;'));
      expect(screen, contains('_pager.animateToPage('));
    });
  });

  group('what the feed is painted with', () {
    test('the accents do not come from the ambient theme', () {
      // Every Discover screen is black whatever the phone is set to, and
      // context.palette answers with the light palette on a light device — a
      // deep maroon that all but disappears against black.
      final screen = _code(
        'lib/features/discover/presentation/discover_screen.dart',
      );
      expect(screen, contains('const _accent = AppColors.darkPrimary;'));
      expect(
        screen,
        isNot(contains('palette.primary')),
        reason: 'the chips would render maroon on black for a light-mode phone',
      );
      expect(
        screen,
        isNot(contains('AppColors.premium')),
        reason: 'Discover is bought with coins, not subscribed to',
      );
    });

    test('the card offers a profile, a friend request and a flag', () {
      final screen = _code(
        'lib/features/discover/presentation/discover_screen.dart',
      );
      expect(screen, contains('AppRoutes.person(card.creator.id)'));
      expect(screen, contains('_AddFriend(creator: card.creator)'));
      expect(
        screen,
        contains('Icons.flag_outlined'),
        reason: 'three dots promise a menu, and there is one action',
      );
      expect(screen, isNot(contains('Icons.more_horiz')));

      // The daily allowance is the server's to enforce and the sheet's to
      // explain — neither number is written into the feed.
      expect(screen, contains('LimitNotice.show(context, e.code)'));
    });
  });

  group('the two new ways to report something', () {
    test('both are on the sheet', () {
      final sheet = _read(
        'lib/features/moderation/presentation/report_sheet.dart',
      );
      expect(sheet, contains('ReportReason.misleadingGender'));
      expect(sheet, contains('ReportReason.copyright'));
    });

    test('every reason the app can send is one the server can read', () {
      // The server strips underscores and matches case-insensitively against
      // its own enum. That is a rule two files have to keep between them, in
      // two languages, and nothing else checks it.
      final server = _read('backend/src/Giftbox.Domain/Entities/Report.cs');
      final block = server.substring(
        server.indexOf('public enum ReportReason'),
        server.indexOf('public enum ReportStatus'),
      );

      final known = RegExp(r'^\s{4}([A-Z][A-Za-z]*),?\s*$', multiLine: true)
          .allMatches(block)
          .map((m) => m.group(1)!.toLowerCase())
          .toSet();

      expect(known, contains('misleadinggender'));
      expect(known, contains('copyright'));

      for (final reason in ReportReason.values) {
        expect(
          known,
          contains(reason.wireValue.replaceAll('_', '').toLowerCase()),
          reason: '${reason.name} would be refused as REPORT_REASON_INVALID',
        );
      }
    });
  });
}
