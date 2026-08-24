import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/features/giftbox/domain/giftbox.dart';
import 'package:giftbox/features/media/presentation/camera_screen.dart';
import 'package:giftbox/features/premium/domain/profile_visitor.dart';
import 'package:giftbox/features/premium/presentation/premium_gate.dart';

/// What the free plan allows, and what the app is allowed to know about the
/// people behind a paywall.
void main() {
  group('a withheld identity is withheld, not covered up', () {
    // The point of the blur is that the reader cannot tell who somebody is.
    // A blur drawn over a name the response already carried fails that for
    // anybody who reads a network log, and this is a paid feature — so the
    // parsing has to keep working when the identity simply is not there.
    test('a hidden visitor parses with nothing identifying in it', () {
      final visitor = ProfileVisitor.fromJson({
        'id': null,
        'username': null,
        'displayName': null,
        'avatar': null,
        'visits': 3,
        'lastViewedAt': '2026-08-22T09:00:00Z',
        'hidden': true,
      });

      expect(visitor.hidden, isTrue);
      expect(visitor.id, isNull);
      expect(visitor.username, isNull);
      expect(visitor.avatar, isNull);
      // The parts that are not about identity still arrive: they are what
      // makes the locked list worth looking at.
      expect(visitor.visits, 3);
      expect(visitor.lastViewedAt, isNotNull);
    });

    test('a hidden Giftbox viewer does too', () {
      final viewer = GiftboxViewer.fromJson({
        'id': null,
        'username': null,
        'openedAt': '2026-08-22T09:00:00Z',
        'hidden': true,
      });

      expect(viewer.hidden, isTrue);
      expect(viewer.id, isNull);
      expect(viewer.username, isNull);
      expect(viewer.openedAt, isNotNull);
    });

    test('an unlocked one carries everything', () {
      final visitor = ProfileVisitor.fromJson({
        'id': 'u1',
        'username': 'ayse',
        'displayName': 'Ayşe',
        'isPremium': true,
        'visits': 1,
        'lastViewedAt': '2026-08-22T09:00:00Z',
        'hidden': false,
      });

      expect(visitor.hidden, isFalse);
      expect(visitor.name, 'Ayşe');
      expect(visitor.isPremium, isTrue);
    });

    test('a locked list still says how many there are', () {
      final visitors = ProfileVisitors.fromJson({
        'uniqueVisitors': 7,
        'totalVisits': 19,
        'items': [],
        'hiddenCount': 5,
        'locked': true,
      });

      // The counts are true for everybody. Hiding them would teach the reader
      // nothing except that something is being hidden.
      expect(visitors.uniqueVisitors, 7);
      expect(visitors.totalVisits, 19);
      expect(visitors.locked, isTrue);
    });
  });

  group('the limits the client must recognise', () {
    test('every one of them has a notice', () {
      // These arrive as error codes and must never surface as "something went
      // wrong": each is a rule the reader can act on, and one of them is not
      // even about them.
      for (final code in LimitNotice.codes) {
        expect(LimitNotice.handles(code), isTrue);
      }
      expect(LimitNotice.handles('MESSAGE_NOT_ALLOWED'), isFalse);
      expect(LimitNotice.handles('UNKNOWN'), isFalse);
    });

    test('the codes match the ones the server sends', () {
      final server = File(
        'backend/src/Giftbox.Application/Errors/AppError.cs',
      ).readAsStringSync();

      for (final code in LimitNotice.codes) {
        expect(
          server,
          contains('"$code"'),
          reason: 'the app handles $code but the server never sends it',
        );
      }
    });
  });

  group('the numbers the copy quotes', () {
    late String server;

    setUp(() {
      server = File(
        'backend/src/Giftbox.Domain/Entities/QuotaUsage.cs',
      ).readAsStringSync();
    });

    int constant(String name) {
      final match = RegExp(
        'const int $name = ([0-9]+);',
      ).firstMatch(server);
      expect(match, isNotNull, reason: '$name is gone from the server');
      return int.parse(match!.group(1)!);
    }

    // The sheet says "10 a day" and "3 at once". Those numbers are typed into
    // the Dart and enforced in the C#, and nothing else makes them agree.
    test('ten friend requests a day', () {
      expect(constant('FreeFriendRequestsPerDay'), 10);
    });

    test('five people a day', () {
      expect(constant('FreeConversationsPerDay'), 5);
    });

    test('there is no second conversation limit', () {
      // There were two — a daily count and a cap on how many threads could be
      // open at once — and the second was dropped because a cap you can free
      // by ending a conversation limits nothing on its own and the pair of
      // them could not be explained in one sentence.
      expect(server, isNot(contains('FreeOpenConversations')));
    });

    test('the allowance is read from the messages, not a counter', () {
      // A counter says "four used". It cannot say "and one of them was
      // Ahmet", which is what makes the second message to Ahmet free.
      final service = File(
        'backend/src/Giftbox.Application/Messages/MessageService.cs',
      ).readAsStringSync();
      expect(service, contains('PeersWrittenToAsync'));
      expect(
        service,
        contains('peers.Contains(recipientId)'),
        reason: 'writing again to somebody already counted must cost nothing',
      );
    });

    test('the day turns in Turkey', () {
      // Not UTC. A limit that resets at 03:00 local is a limit somebody will
      // report as broken.
      expect(server, contains('TimeSpan.FromHours(3)'));
    });
  });

  group('a visit is counted once', () {
    test('the database refuses the duplicate rather than the code', () {
      // The debounce used to read "has this person looked recently" and then
      // insert. Two requests arriving together both read no, and both wrote —
      // which happened in production twice, inside half a millisecond. The
      // only symptom is a visit count reading high, which nobody reports.
      final entity = File(
        'backend/src/Giftbox.Domain/Entities/ProfileView.cs',
      ).readAsStringSync();
      expect(entity, contains('SlotOf'));

      final context = File(
        'backend/src/Giftbox.Infrastructure/Persistence/GiftboxDbContext.cs',
      ).readAsStringSync();
      expect(context, contains('v.ProfileId, v.ViewerId, v.Window }'));
      expect(
        context,
        contains('.IsUnique()'),
        reason: 'without the unique index the race is back',
      );

      final repository = File(
        'backend/src/Giftbox.Infrastructure/Persistence/PremiumRepositories.cs',
      ).readAsStringSync();
      expect(
        repository,
        contains('ON CONFLICT'),
        reason: 'the insert must be one statement, not check-then-write',
      );
      expect(
        repository,
        isNot(contains('if (recent) return false;')),
        reason: 'the check-then-write version is back',
      );
    });
  });

  group('the visitor count is asked for again', () {
    // The profile lives in an IndexedStack, so its initState runs once per
    // launch. Read once and never again, the footprint's count is whatever it
    // was when the app started — which is exactly how it behaved, and the
    // symptom is a number that is simply wrong with nothing to indicate it.
    String read(String path) => File(path).readAsStringSync();

    test('on entering the profile tab', () {
      final shell = read('lib/core/routing/app_shell.dart');
      expect(
        shell,
        contains('ref.invalidate(profileVisitorsProvider)'),
        reason: 'entering the tab is the moment somebody checks the number',
      );
    });

    test('on pulling the profile down', () {
      final profile = read(
        'lib/features/profile/presentation/profile_screen.dart',
      );
      expect(profile, contains('ref.invalidate(profileVisitorsProvider)'));
      expect(
        profile,
        contains('ref.read(profileVisitorsProvider.future)'),
        reason: 'the pull must wait for it, or the spinner lies',
      );
    });

    test('on opening the list itself', () {
      // The badge keeps the provider alive, so the screen would open on
      // whatever the badge was already holding.
      final screen = read(
        'lib/features/premium/presentation/visitors_screen.dart',
      );
      expect(screen, contains('ref.invalidate(profileVisitorsProvider)'));
    });
  });

  group('the map reaches the same distance for everybody', () {
    late String service;

    setUp(() {
      service = File(
        'backend/src/Giftbox.Application/Giftboxes/GiftboxService.cs',
      ).readAsStringSync();
    });

    test('the search radius does not shrink with the reader', () {
      // It used to be five times the reader's access radius: five kilometres
      // on a free account and a hundred and fifty on a paid one. Two people
      // standing together saw different cities, and a free reader could not
      // see the thing they were being asked to pay for.
      expect(service, contains('AccessRadius.Map'));
      expect(
        service,
        isNot(contains('radius * 5')),
        reason: 'the map is bounded by the reader again',
      );
    });

    test('the map reaches exactly as far as a subscription opens', () {
      expect(service, contains('public const int Map = Premium;'));
    });

    test('only opening is gated', () {
      // canOpen is what the free plan changes; whether a pin exists is not.
      expect(service, contains('distanceMeters <= radiusMeters'));
    });
  });

  group('the camera', () {
    String read(String path) => File(path).readAsStringSync();

    test('is reachable even when the gallery was refused', () {
      // Saying no to the library is not saying no to the camera, and a picker
      // that offers nothing but a settings button when somebody declines is a
      // dead end where a photo could have been taken.
      final picker = read(
        'lib/features/media/presentation/photo_picker_screen.dart',
      );
      expect(picker, contains('onCamera: _camera'));
    });

    test('asks for the permission it uses', () {
      // The plugin fails at runtime rather than at build time, so a missing
      // declaration is a black screen on a device and nothing at all here.
      expect(
        read('android/app/src/main/AndroidManifest.xml'),
        contains('android.permission.CAMERA'),
      );
      expect(
        read('ios/Runner/Info.plist'),
        contains('NSCameraUsageDescription'),
      );
    });

    test('returns the shape it promised', () {
      // The viewfinder dims everything outside the frame. Handing back the
      // sensor's whole picture would make that dimming a lie.
      final camera = read(
        'lib/features/media/presentation/camera_screen.dart',
      );
      // Measured from the widget that drew the frame, not from the window: the
      // crop has to undo the very `cover` the preview did.
      expect(camera, contains('viewAspect: view.width / view.height'));
      expect(
        camera,
        contains('mirror: _isFront'),
        reason: 'a front-camera shot comes back reversed from how it was framed',
      );
    });

    test('keeps only what was inside the bright window', () {
      // A tall phone showing a 3:4 sensor: `cover` throws the sides away
      // before anything is dimmed, so the sensor's full width was never on
      // screen and cannot be in the photo.
      final window = cropWindow(
        source: const Size(1080, 1440),
        aspectRatio: 4 / 5,
        viewAspect: 1080 / 2400,
      );

      // 1440 * 0.45 = 648 of the sensor survived the preview, and 648 / 0.8
      // is how tall the bright band was.
      expect(window.width, closeTo(648, 0.5));
      expect(window.height, closeTo(810, 0.5));
      expect(window.width / window.height, closeTo(4 / 5, 0.001));

      // Centred, and comfortably inside the sensor on both axes.
      expect(window.center.dx, closeTo(540, 0.5));
      expect(window.center.dy, closeTo(720, 0.5));

      // The bug this replaced: cutting 4:5 straight out of the raw file gave
      // 1080 x 1350, which is everything the dimming said was gone.
      expect(window.width, lessThan(1080));
      expect(window.height, lessThan(1350));
    });

    test('never asks for more than there is', () {
      // A frame taller than the screen — a tablet, where 9:16 does not fit.
      // Nothing was dimmed there, so the window narrows rather than reaching
      // past the sensor for height it was never shown.
      final window = cropWindow(
        source: const Size(1080, 1440),
        aspectRatio: 9 / 16,
        viewAspect: 1536 / 2048,
      );

      expect(window.width / window.height, closeTo(9 / 16, 0.001));
      expect(window.left, greaterThanOrEqualTo(0));
      expect(window.top, greaterThanOrEqualTo(0));
      expect(window.right, lessThanOrEqualTo(1080));
      expect(window.bottom, lessThanOrEqualTo(1440));
    });
  });

  test('nobody is told about a Giftbox being opened any more', () {
    // It became something you read on the Giftbox. If the notification came
    // back, a busy Giftbox would ring its owner's phone all afternoon about
    // one event, and the paid list would be redundant.
    final giftbox = File(
      'backend/src/Giftbox.Application/Giftboxes/GiftboxService.cs',
    ).readAsStringSync();

    expect(
      giftbox,
      isNot(contains('NotificationType.GiftboxOpened')),
      reason: 'the Giftbox-opened notification is being raised again',
    );
  });
}
