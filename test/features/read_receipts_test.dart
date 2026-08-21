import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/routing/app_routes.dart';
import 'package:giftbox/features/messages/data/chat_realtime.dart';

/// The rule behind read receipts: a message is only read when its thread is
/// the thread on screen.
///
/// This used to be a flag the chat screen set on open and cleared on close.
/// It survived leaving the screen, so every later message in that thread was
/// marked read from wherever the user actually was — and the sender was told
/// somebody looked when nobody had. Asking the router removes the state that
/// could go stale, and these tests pin the one decision that replaced it.
void main() {
  group('which conversation is on screen', () {
    test('a chat route names its conversation', () {
      expect(chatIdFromLocation('/chat/abc-123'), 'abc-123');
    });

    test('agrees with the route the app actually pushes', () {
      const id = '01a02049-1111-4222-8333-444455556666';
      expect(chatIdFromLocation(AppRoutes.chat(id)), id);
    });

    test('every other screen is reading nothing', () {
      // The list of chats is not a chat. This is the exact case that was
      // broken: standing here while messages arrived marked them read.
      expect(chatIdFromLocation(AppRoutes.messages), isNull);
      expect(chatIdFromLocation(AppRoutes.map), isNull);
      expect(chatIdFromLocation(AppRoutes.profile), isNull);
      expect(chatIdFromLocation(AppRoutes.friends), isNull);
      expect(chatIdFromLocation('/'), isNull);
    });

    test('a route that merely starts with the chat path does not count', () {
      expect(chatIdFromLocation('/chatter/abc'), isNull);
      expect(chatIdFromLocation('/chat'), isNull);
      expect(chatIdFromLocation('/chat/'), isNull);
    });

    test('a screen pushed above a chat is not the chat', () {
      // A profile opened from inside a conversation covers it, and messages
      // arriving behind it are not being read.
      expect(chatIdFromLocation('/chat/abc/anything'), isNull);
      expect(chatIdFromLocation(AppRoutes.person('u1')), isNull);
    });
  });
}
