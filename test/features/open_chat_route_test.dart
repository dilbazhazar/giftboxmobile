import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/routing/app_routes.dart';
import 'package:giftbox/features/messages/data/chat_realtime.dart';
import 'package:go_router/go_router.dart';

/// Whether a chat is on screen decides two things at once: that an arriving
/// message counts as read, and that it does not interrupt with a notification.
///
/// Getting it from the router's `uri` looked right and was not: `context.push`
/// leaves that pointing at whatever the chat was opened from, so the app
/// believed the messages list was showing while the user sat inside the
/// conversation. These tests drive a real router the way the app does.
void main() {
  final rootKey = GlobalKey<NavigatorState>();
  final shellKey = GlobalKey<NavigatorState>();

  Widget page(String label) => Scaffold(body: Text(label));

  GoRouter buildRouter() => GoRouter(
    navigatorKey: rootKey,
    initialLocation: AppRoutes.map,
    routes: [
      // The same shape as the app: tabs in an indexed shell, and the chat
      // pushed above them on the root navigator.
      StatefulShellRoute.indexedStack(
        parentNavigatorKey: rootKey,
        builder: (_, __, shell) => Scaffold(body: shell),
        branches: [
          StatefulShellBranch(
            navigatorKey: shellKey,
            routes: [
              GoRoute(path: AppRoutes.map, builder: (_, __) => page('map')),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.messages,
                builder: (_, __) => page('messages'),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.chatPattern,
        parentNavigatorKey: rootKey,
        builder: (_, __) => page('chat'),
      ),
      GoRoute(
        path: AppRoutes.personPattern,
        parentNavigatorKey: rootKey,
        builder: (_, __) => page('person'),
      ),
    ],
  );

  testWidgets('a pushed chat is recognised as the open thread', (tester) async {
    final router = buildRouter();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    router.go(AppRoutes.messages);
    await tester.pumpAndSettle();
    expect(openChatIdOf(router), isNull, reason: 'the list is not a chat');

    router.push(AppRoutes.chat('abc-123'));
    await tester.pumpAndSettle();
    expect(
      openChatIdOf(router),
      'abc-123',
      reason: 'pushing a chat must be visible to the read-receipt rule',
    );
  });

  testWidgets('leaving the chat stops it being the open thread', (
    tester,
  ) async {
    final router = buildRouter();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    router.push(AppRoutes.chat('abc-123'));
    await tester.pumpAndSettle();

    rootKey.currentState!.pop();
    await tester.pumpAndSettle();

    // The case that started all this: standing on the list while messages
    // arrive must not mark them read.
    expect(openChatIdOf(router), isNull);
  });

  testWidgets('a screen pushed over the chat covers it', (tester) async {
    final router = buildRouter();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    router.push(AppRoutes.chat('abc-123'));
    await tester.pumpAndSettle();

    // Opening the other person's profile from inside the conversation hides
    // it; messages arriving behind that are not being read.
    router.push(AppRoutes.person('u1'));
    await tester.pumpAndSettle();
    expect(openChatIdOf(router), isNull);

    rootKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(openChatIdOf(router), 'abc-123', reason: 'back on the chat');
  });

  testWidgets('moving between two chats tracks the top one', (tester) async {
    final router = buildRouter();
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    router.push(AppRoutes.chat('first'));
    await tester.pumpAndSettle();
    router.push(AppRoutes.chat('second'));
    await tester.pumpAndSettle();
    expect(openChatIdOf(router), 'second');

    rootKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(openChatIdOf(router), 'first');
  });
}
