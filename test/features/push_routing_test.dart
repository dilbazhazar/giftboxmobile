import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/features/notifications/data/push_service.dart';
import 'package:giftbox/features/notifications/domain/app_notification.dart';

/// Where a tapped push lands.
///
/// The payload carries a banner written by the server and, beside it, the type
/// and ids this reads. Getting the routing wrong is not a crash — it is a
/// notification that opens the wrong screen, which is the kind of fault nobody
/// reports and everybody notices.
void main() {
  String? routeFor(String type, {String? actorId, String? targetId}) =>
      PushService.routeFor({
        'type': type,
        if (actorId != null) 'actorId': actorId,
        if (targetId != null) 'targetId': targetId,
      });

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

  test('a like opens your own profile, where the post is', () {
    expect(routeFor('POSTLIKED', targetId: 'p2'), '/profile');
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
