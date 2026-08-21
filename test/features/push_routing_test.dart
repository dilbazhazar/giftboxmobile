import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/features/notifications/data/push_service.dart';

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

  test('a friend request opens the list that answers it', () {
    expect(routeFor('FRIENDREQUEST', actorId: 'u1'), '/friends');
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
