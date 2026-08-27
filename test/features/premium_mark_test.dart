import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/features/friends/domain/friend_models.dart';
import 'package:giftbox/features/giftbox/domain/giftbox.dart';
import 'package:giftbox/features/messages/domain/chat_models.dart';
import 'package:giftbox/features/notifications/domain/app_notification.dart';
import 'package:giftbox/features/posts/domain/post.dart';

/// Whether a person's premium survives the trip from the API to a widget.
///
/// The mark is drawn from one boolean, and if that boolean is missing anywhere
/// along the way the ring simply does not appear — which looks exactly like
/// somebody not being subscribed. There is nothing to notice and nothing to
/// report, so the parsing is checked here instead of on a phone.
void main() {
  Map<String, dynamic> person(bool premium) => {
    'id': 'u1',
    'username': 'ayse',
    'displayName': 'Ayşe',
    'isPremium': premium,
  };

  group('every summary the client parses keeps it', () {
    test('a friend', () {
      expect(Friend.fromJson(person(true)).isPremium, isTrue);
      expect(Friend.fromJson(person(false)).isPremium, isFalse);
    });

    test('a chat peer', () {
      expect(ChatPeer.fromJson(person(true)).isPremium, isTrue);
    });

    test('a notification actor', () {
      expect(NotificationActor.fromJson(person(true)).isPremium, isTrue);
    });

    test('a post author', () {
      expect(PostAuthor.fromJson(person(true)).isPremium, isTrue);
    });

    test('somebody who opened a Giftbox', () {
      expect(
        GiftboxViewer.fromJson({
          'id': 'u1',
          'username': 'ayse',
          'openedAt': '2026-08-22T10:00:00Z',
          'isPremium': true,
        }).isPremium,
        isTrue,
      );
    });

    test('an older server that does not send it means no, not a crash', () {
      // The field has to be optional: a client can be newer than the server
      // it is talking to, and a missing flag should mean "not premium"
      // rather than a parse failure that empties a whole list.
      final without = {'id': 'u1', 'username': 'ayse'};
      expect(Friend.fromJson(without).isPremium, isFalse);
      expect(ChatPeer.fromJson(without).isPremium, isFalse);
      expect(NotificationActor.fromJson(without).isPremium, isFalse);
      expect(PostAuthor.fromJson(without).isPremium, isFalse);
    });

    test('copyWith does not quietly drop it', () {
      // Presence updates arrive over the socket and rebuild these through
      // copyWith. A field left out of copyWith is a ring that vanishes the
      // first time somebody comes online.
      final friend = Friend.fromJson(person(true));
      expect(friend.copyWith(isOnline: true).isPremium, isTrue);

      final peer = ChatPeer.fromJson(person(true));
      expect(peer.copyWith(isOnline: true).isPremium, isTrue);
    });
  });

  group('the server sends it', () {
    // Read from the contract rather than the wire: these records are what the
    // API serialises, and a field absent here is a field absent everywhere.
    String contract(String name) =>
        File('backend/src/Giftbox.Contracts/$name').readAsStringSync();

    test('on every person summary a response carries', () {
      final records = {
        'FriendContracts.cs': ['FriendResponse', 'FriendRequestResponse'],
        'MessageContracts.cs': ['ChatPeerResponse'],
        'NotificationContracts.cs': ['NotificationActorResponse'],
        'PostContracts.cs': ['PostAuthorResponse'],
        'GiftboxContracts.cs': ['GiftboxViewerResponse'],
      };

      for (final entry in records.entries) {
        final source = contract(entry.key);
        for (final record in entry.value) {
          final declaration = RegExp(
            'record $record\\(([^)]*)\\)',
            dotAll: true,
          ).firstMatch(source);

          expect(declaration, isNotNull, reason: '$record is gone');
          expect(
            declaration!.group(1),
            contains('IsPremium'),
            reason: '$record does not carry premium, so every avatar built '
                'from it draws as though the person were not subscribed',
          );
        }
      }
    });
  });

  group('the badge is a star, everywhere', () {
    String read(String path) => File(path).readAsStringSync();

    test('no verified tick is left anywhere', () {
      // The tick was borrowed vocabulary: on every other app that glyph means
      // "this account is who it claims to be". Premium is a subscription, not
      // an identity check, and the star is what the website already sells it
      // with — a badge that differs between the page and the app is two
      // badges.
      final offenders = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) => f.readAsStringSync().contains('Icons.verified'))
          .map((f) => f.path)
          .toList();

      expect(offenders, isEmpty);
    });

    test("the mark is drawn from the site's own path", () {
      final avatar = read('lib/core/widgets/user_avatar.dart');
      final site = read('frontend/src/pages/Home.jsx');

      // The star's first two commands, shared by both files. If the website's
      // artwork changes, this is what notices.
      expect(avatar, contains('_StarPainter'));
      expect(site, contains('M12 2 8.9 8.3 2 9.3'));
      expect(avatar, contains('moveTo(12 * scale, 2 * scale)'));
      expect(avatar, contains('lineTo(8.9 * scale, 8.3 * scale)'));
    });

    test('the paywall wears the same mark it sells', () {
      for (final screen in [
        'lib/features/premium/presentation/premium_benefits.dart',
        'lib/features/premium/presentation/premium_screen.dart',
      ]) {
        expect(read(screen), contains('PremiumTick('));
      }
    });
  });

  group('the plan row in settings', () {
    test('sends a subscriber to manage and everyone else to the paywall', () {
      final settings = File(
        'lib/features/settings/presentation/settings_screen.dart',
      ).readAsStringSync();

      expect(settings, contains('_PlanTile(isPremium:'));
      expect(
        settings,
        contains(
          'isPremium ? AppRoutes.manageSubscription : AppRoutes.premium',
        ),
        reason: 'one row, two destinations, chosen by what the account has',
      );
      // The preview on the right is the whole point of the row.
      expect(settings, contains('l10n.planPremium : l10n.planFree'));
    });
  });

  group('one person, one badge, one name', () {
    String read(String path) => File(path).readAsStringSync();

    test('nothing draws a second badge beside a name', () {
      // The avatar already wears the star. A mark beside the name as well is
      // the app saying the same thing twice on the same row and trusting
      // neither — and workspace_premium was a third shape besides.
      final offenders = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          // The exact identifier, not a prefix: workspace_premium_outlined
          // is a section icon on the manage screen and a row icon in
          // settings, and neither is a badge pinned to somebody's name.
          .where(
            (f) => RegExp(
              r'Icons\.workspace_premium(?![_A-Za-z])',
            ).hasMatch(f.readAsStringSync()),
          )
          .map((f) => f.path)
          .toList();

      expect(offenders, isEmpty);
    });

    test('a person is named, then handled', () {
      // Somebody recognises a face and a name; the handle is what they read
      // to be sure. Both screens show the name first and the @handle quietly
      // underneath.
      for (final screen in [
        'lib/features/giftbox/presentation/giftbox_detail_screen.dart',
        'lib/features/giftbox/presentation/giftbox_viewers_screen.dart',
      ]) {
        // Whitespace-insensitive: the formatter breaks this expression
        // across lines differently depending on how deeply it is nested.
        // Asserted as separate facts rather than one adjacent string: the
        // formatter breaks `?.trim().isNotEmpty` across lines at some nesting
        // depths and not others, and a test that cares where the line ends is
        // a test that fails on a reformat.
        final source = read(screen);
        expect(source, contains('displayName'));
        expect(source, contains('isNotEmpty'));
        expect(
          source,
          contains(r"'@$"),
          reason: 'the handle should be rendered, quietly, under the name',
        );
      }
    });

    test('the server sends the name the rows need', () {
      final contracts = read(
        'backend/src/Giftbox.Contracts/GiftboxContracts.cs',
      );
      final viewer = contracts.substring(
        contracts.indexOf('record GiftboxViewerResponse'),
      );
      expect(viewer.substring(0, 220), contains('DisplayName'));
    });

    test('every face the detail read shows is actually loaded', () {
      // The mapper reads the avatar navigation property first and falls back
      // to the provider photo URL, so a missing ThenInclude does not fail —
      // it silently leaves everyone who uploaded a photo showing an initial
      // while Google sign-ins keep theirs.
      final repo = read(
        'backend/src/Giftbox.Infrastructure/Persistence/GiftboxRepository.cs',
      );
      expect(
        RegExp(r'ThenInclude\(c => c!\.Avatar\)').allMatches(repo).length,
        3,
        reason: 'every creator include needs its avatar',
      );
      expect(repo, contains('ThenInclude(u => u!.Avatar)'));
    });
  });
}
