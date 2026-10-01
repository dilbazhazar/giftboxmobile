import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/theme/app_theme.dart';
import 'package:giftbox/features/auth/domain/gender.dart';
import 'package:giftbox/features/auth/presentation/gender_choice.dart';
import 'package:giftbox/features/discover/domain/discover_card.dart';
import 'package:giftbox/features/discover/presentation/discover_screen.dart';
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

  group('when there is nothing left to deal', () {
    test('an empty deck is told apart from one that has not arrived', () {
      // Reported from a device: every Giftbox opened, app restarted, and the
      // start button spun for ever. It was disabled while the deck was empty,
      // and a deck that has already come back empty never fills.
      final screen = _code(
        'lib/features/discover/presentation/discover_screen.dart',
      );
      expect(screen, contains('bool _drained = false;'));
      expect(screen, contains('_drained = fresh.isEmpty;'));

      // The opening screen still comes first: the warning answers a question
      // somebody has asked by pressing the button, not one they have not.
      final body = screen.substring(screen.indexOf('if (!_started)'));
      expect(body.indexOf('_Intro('), lessThan(body.indexOf('_Exhausted(')));
      expect(screen, contains('_Intro(cost: _cost, ready: resolved'));
      expect(
        screen,
        contains('final resolved = deck.hasValue || deck.hasError;'),
        reason: 'the button must not wait for a deck that will never fill',
      );
    });

    test('the run ends on a sentence, not on a swipe that does not move', () {
      final screen = _code(
        'lib/features/discover/presentation/discover_screen.dart',
      );
      expect(screen, contains('itemCount: _cards.length + (_drained ? 1 : 0)'));
      expect(screen, contains('_Exhausted(onBack:'));
    });

    test('a failed deal does not claim everything has been seen', () {
      final screen = _code(
        'lib/features/discover/presentation/discover_screen.dart',
      );
      expect(screen, contains('deck.hasError'));
      expect(screen, contains('_Failed('));
    });
  });

  group('the gender filter is gone', () {
    // App Review classified this as a dating app under Guideline 4.3(b), and
    // the loudest reason was a control that sorted a city's photographs by
    // who left them. A photo-sharing app has no such question to ask. These
    // are here because the cheapest way to earn that rejection again is for
    // somebody to reintroduce it without knowing what it cost.

    test('no screen filters what it shows by the poster', () {
      final offenders = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) {
            final code = f.readAsStringSync();
            return code.contains('GenderFilterProvider') ||
                code.contains('creatorGender:');
          })
          .map((f) => f.path.split(Platform.pathSeparator).last)
          .toSet();

      expect(
        offenders,
        isEmpty,
        reason: 'the map and Discover must not narrow by the creator',
      );
    });

    test('the filter widget itself is not in the tree any more', () {
      expect(
        File('lib/features/map/presentation/gender_filter.dart').existsSync(),
        isFalse,
      );
      expect(
        _code('lib/features/discover/presentation/discover_screen.dart'),
        isNot(contains('onFilter')),
      );
    });
  });

  group('what the card sits above', () {
    test('the caption clears the navigation bar on either platform', () {
      // The shell sets extendBody, so the card runs the full height of the
      // screen and the bar floats on it. The caption is the last line in the
      // block, so it is the line that lands underneath — and it did twice,
      // because Android and iOS disagree about whether `padding.bottom`
      // already accounts for the bar.
      const bar = 62.0;

      // An iPhone: a home indicator, and a padding that knows nothing of the
      // navigation bar sitting above it.
      const iphone = MediaQueryData(
        padding: EdgeInsets.only(bottom: 34),
        viewPadding: EdgeInsets.only(bottom: 34),
      );

      // An Android where the shell's Scaffold has already folded the bar into
      // the padding it hands down.
      const android = MediaQueryData(
        padding: EdgeInsets.only(bottom: 86),
        viewPadding: EdgeInsets.only(bottom: 24),
      );

      // And a phone with no insets of any kind.
      const bare = MediaQueryData();

      for (final (name, media) in [
        ('iphone', iphone),
        ('android', android),
        ('bare', bare),
      ]) {
        expect(
          bottomClearance(media),
          greaterThan(media.viewPadding.bottom + bar),
          reason: 'the caption would be under the bar on $name',
        );
        expect(
          bottomClearance(media),
          greaterThanOrEqualTo(media.padding.bottom),
          reason: 'the caption would be under the safe area on $name',
        );
      }
    });

    test('the card does not offer to befriend the person on it', () {
      // Befriending somebody from a feed of their photographs is the gesture
      // of a dating app, and Guideline 4.3(b) cited this app twice. The
      // control still exists on their profile, which is a visit rather than
      // a swipe.
      final screen = _code(
        'lib/features/discover/presentation/discover_screen.dart',
      );
      expect(screen, isNot(contains('_AddFriend')));
      expect(screen, isNot(contains('l10n.addFriend')));
    });
  });

  group('the card is about a place', () {
    test('the headline is the city, not the person', () {
      // A feed of photographs that leads with whose face it is reads as a
      // feed of people. The place goes in the bold line; the username sits
      // under it in the byline size.
      final screen = _code(
        'lib/features/discover/presentation/discover_screen.dart',
      );
      final place = screen.indexOf('if (card.city != null) card.city!,');
      final who = screen.indexOf("'@\${card.creator.username}'");
      expect(place, greaterThan(-1));
      expect(who, greaterThan(-1));
      expect(
        place,
        lessThan(who),
        reason: 'the place must be rendered above the person',
      );
    });
  });

  group('reporting from the feed', () {
    test('the reason list can be reached all the way down', () {
      // Ten reasons in a Column inside a half-height sheet does not fail
      // loudly: it stops at the bottom edge, and the last reasons stop
      // existing. Two of them had just been added there.
      final sheet = _code(
        'lib/features/moderation/presentation/report_sheet.dart',
      );
      expect(sheet, contains('isScrollControlled: true'));
      expect(sheet, contains('SingleChildScrollView'));
    });
  });

  group('text that has to render on every phone', () {
    test('no emoji newer than the fonts we cannot ship', () {
      // Emoji come from the system font — the one font an app does not ship
      // and cannot check. A 2021 emoji is an empty box on any phone whose
      // font predates it, which is exactly what happened to the end-of-run
      // message.
      //
      // The line is U+1F900. Everything below it is Unicode 6.0 and has been
      // on every Android and every iPhone since before Flutter existed;
      // everything above it is 2016 or later and depends on how recently the
      // device was updated. This does not need to be exact — it needs to be a
      // rule somebody can apply without looking anything up.
      final offenders = <String>[];

      for (final arb in ['lib/l10n/app_tr.arb', 'lib/l10n/app_en.arb']) {
        final source = _read(arb);
        for (final rune in source.runes) {
          if (rune >= 0x1F900) {
            offenders.add(
              '\$arb: U+\${rune.toRadixString(16).toUpperCase()} '
              '\${String.fromCharCode(rune)}',
            );
          }
        }
      }

      expect(
        offenders,
        isEmpty,
        reason: 'these come out as empty boxes on older phones',
      );
    });

    test('the end of a run says it with an icon instead', () {
      final screen = _code(
        'lib/features/discover/presentation/discover_screen.dart',
      );
      // Material icons are compiled into the app, so they render identically
      // everywhere or not at all — and "not at all" cannot happen.
      expect(screen, contains('Icons.check_circle_outline_rounded'));

      for (final arb in ['lib/l10n/app_tr.arb', 'lib/l10n/app_en.arb']) {
        final line = _read(arb)
            .split(String.fromCharCode(10))
            .firstWhere((l) => l.contains('"discoverEmpty"'));
        expect(line.runes.every((r) => r < 0x2600), isTrue);
      }
    });

    test('the panel is themed wherever it appears', () {
      final screen = _code(
        'lib/features/discover/presentation/discover_screen.dart',
      );
      // It is also the last page of a pager whose other pages are photographs
      // on black, so it paints its own background rather than letting that
      // through.
      expect(screen, contains('color: palette.background'));
      expect(screen, contains('final onTrailing = _drained && _index >='));
      expect(screen, contains('_cards.isNotEmpty && !onTrailing'));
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
      // Two surfaces, two rules. The pager is black under every theme —
      // a white gutter beside somebody's photograph is a border nobody asked
      // for — and everything else is an ordinary screen that follows the
      // phone. The light palette's primary is a deep maroon that all but
      // disappears on black, so the red is chosen per surface.
      expect(screen, contains('Color _accentOn(BuildContext context'));
      expect(screen, contains('photo ? AppColors.darkPrimary : context.palette.primary'));
      expect(
        screen,
        contains('backgroundColor: onPhoto ? Colors.black : palette.background'),
        reason: 'the end of a run was black on a light phone',
      );
      expect(
        screen,
        isNot(contains('AppColors.premium')),
        reason: 'Discover is bought with coins, not subscribed to',
      );
    });

    test('the card offers a profile and a flag', () {
      final screen = _code(
        'lib/features/discover/presentation/discover_screen.dart',
      );
      expect(screen, contains('AppRoutes.person(card.creator.id)'));
      expect(
        screen,
        contains('Icons.flag_outlined'),
        reason: 'three dots promise a menu, and there is one action',
      );
      expect(screen, isNot(contains('Icons.more_horiz')));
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
