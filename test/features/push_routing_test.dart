import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/routing/app_routes.dart';
import 'package:giftbox/features/notifications/data/push_service.dart';
import 'package:giftbox/features/notifications/domain/app_notification.dart';

/// Where a tapped push lands.
///
/// The payload carries a banner written by the server and, beside it, the type
/// and ids this reads. Getting the routing wrong is not a crash — it is a
/// notification that opens the wrong screen, which is the kind of fault nobody
/// reports and everybody notices.
void main() {
  String? routeFor(
    String type, {
    String? actorId,
    String? targetId,
    String? selfId,
  }) =>
      PushService.routeFor({
        'type': type,
        if (actorId != null) 'actorId': actorId,
        if (targetId != null) 'targetId': targetId,
      }, selfId: selfId);

  test('a friend request opens the tab that answers it', () {
    // Not the friends list. That is the people who already said yes, and
    // landing there leaves the reader to find what they were told about.
    expect(routeFor('FRIENDREQUEST', actorId: 'u1'), '/friends?tab=requests');
  });

  test('a message request opens the inbox', () {
    expect(routeFor('MESSAGEREQUEST', actorId: 'u1'), '/messages');
  });

  test('an acceptance opens the person who accepted', () {
    expect(routeFor('FRIENDACCEPTED', actorId: 'u9'), '/people/u9');
  });

  test('an opened Giftbox opens that Giftbox', () {
    expect(routeFor('GIFTBOXOPENED', targetId: 'g4'), '/giftbox/g4');
  });

  test('a like opens the post that was liked', () {
    // It used to open /profile — a tab, and the route is pushed. Pushing a
    // shell branch on top of the shell left the bottom tabs dead until the
    // app was restarted, so the tap both failed to show the post and broke
    // navigation on the way.
    expect(routeFor('POSTLIKED', targetId: 'p2', selfId: 'me'), '/posts/me/p2');
  });

  test('a like with nobody signed in still opens the list', () {
    expect(routeFor('POSTLIKED', targetId: 'p2'), '/notifications');
  });

  group('a tab is switched to, never stacked', () {
    // The rule behind the bug above. Pushing a branch of the shell puts a
    // second shell over the first and the tab bar underneath stops
    // responding — which reads as the whole app freezing, not as a bad
    // route. Every kind is listed here on purpose: the next one added is
    // meant to trip this if it points at a tab and nobody noticed.
    test('every notification route is classified correctly', () {
      final byKind = <String, String?>{
        'FRIENDREQUEST': routeFor('FRIENDREQUEST', actorId: 'u1'),
        'MESSAGEREQUEST': routeFor('MESSAGEREQUEST', actorId: 'u1'),
        'FRIENDACCEPTED': routeFor('FRIENDACCEPTED', actorId: 'u9'),
        'GIFTBOXOPENED': routeFor('GIFTBOXOPENED', targetId: 'g4'),
        'POSTLIKED': routeFor('POSTLIKED', targetId: 'p2', selfId: 'me'),
        'REFERRALJOINED': routeFor('REFERRALJOINED'),
        'MESSAGE': routeFor('MESSAGE', actorId: 'u1'),
      };

      // The two that legitimately point at the inbox tab, and nothing else.
      final tabs = byKind.entries
          .where((e) => AppRoutes.isShellTab(e.value!))
          .map((e) => e.key)
          .toSet();
      expect(tabs, {'MESSAGEREQUEST', 'MESSAGE'});
    });

    test('the shell branches are the ones the router actually declares', () {
      expect(AppRoutes.isShellTab(AppRoutes.messages), isTrue);
      expect(AppRoutes.isShellTab(AppRoutes.profile), isTrue);
      expect(AppRoutes.isShellTab(AppRoutes.map), isTrue);
      expect(AppRoutes.isShellTab(AppRoutes.discover), isTrue);
      expect(AppRoutes.isShellTab('/posts/me/p2'), isFalse);
      expect(AppRoutes.isShellTab(AppRoutes.notifications), isFalse);
    });
  });

  group('a message', () {
    test('opens the thread it belongs to', () {
      expect(routeFor('MESSAGE', actorId: 'u1', targetId: 'c7'), '/chat/c7');
    });

    test('falls back to the inbox when the thread is missing', () {
      expect(routeFor('MESSAGE', actorId: 'u1'), '/messages');
    });

    test('is not a notification kind', () {
      // MESSAGE is deliberately absent from NotificationKind: a message earns
      // a banner but no row in the list. If it ever drifted into the enum it
      // would start appearing in the bell, so the route is answered before
      // the enum is consulted — and this is what proves it still is.
      expect(NotificationKind.fromWire('MESSAGE'), NotificationKind.unknown);
      expect(routeFor('MESSAGE', targetId: 'c7'), isNot('/notifications'));
    });
  });

  group('a payload that is missing something', () {
    test('falls back to the list rather than nowhere', () {
      // The server always sends these, but a push that opens nothing at all
      // reads as a broken app — the list is always a defensible answer.
      expect(routeFor('FRIENDACCEPTED'), '/notifications');
      expect(routeFor('GIFTBOXOPENED'), '/notifications');
      expect(routeFor('GIFTBOXOPENED', targetId: ''), '/notifications');
    });

    test('a type this build does not know still opens the list', () {
      // An older app meeting a newer server. It must not drop the tap.
      expect(routeFor('SOMETHING_NEW'), '/notifications');
      expect(routeFor(''), '/notifications');
    });
  });
}
