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
}
