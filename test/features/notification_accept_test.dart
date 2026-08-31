import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/theme/app_theme.dart';
import 'package:giftbox/features/friends/data/friendship_repository.dart';
import 'package:giftbox/features/friends/domain/friend_models.dart';
import 'package:giftbox/features/notifications/domain/app_notification.dart';
import 'package:giftbox/features/notifications/presentation/notification_row.dart';
import 'package:giftbox/l10n/gen/app_localizations.dart';

/// Answering a friend request without leaving the list it arrived in.
///
/// Laid out and tapped rather than read: the button is only worth having if it
/// actually reaches the repository, and only correct if it stays out of the
/// rows that have no single request to answer.
void main() {
  late _RecordingFriendships friendships;

  Widget host(AppNotification notification) => ProviderScope(
    overrides: [friendshipRepositoryProvider.overrideWithValue(friendships)],
    child: MaterialApp(
      theme: AppTheme.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: NotificationRow(
          notification: notification,
          onTap: () {},
          onActorTap: (_) {},
        ),
      ),
    ),
  );

  AppNotification request({required List<String> from}) => AppNotification(
    id: 'n1',
    kind: NotificationKind.friendRequest,
    createdAt: DateTime.now().subtract(const Duration(days: 5)),
    isUnread: true,
    actorCount: from.length,
    actors: [
      for (final name in from)
        NotificationActor(id: 'u-$name', username: name, displayName: name),
    ],
  );

  setUp(() => friendships = _RecordingFriendships());

  testWidgets('one request can be accepted from the row it arrived in', (
    tester,
  ) async {
    await tester.pumpWidget(host(request(from: ['dilansoylu'])));
    await tester.pumpAndSettle();

    final accept = find.byIcon(Icons.person_add_alt_1);
    expect(accept, findsOneWidget);

    await tester.tap(accept);
    await tester.pumpAndSettle();

    expect(
      friendships.accepted,
      ['u-dilansoylu'],
      reason: 'the button must reach the repository, not just look like it',
    );

    // The row says what happened rather than vanishing: a line that
    // disappears the instant it is tapped leaves nobody sure what they did.
    expect(find.byIcon(Icons.how_to_reg_rounded), findsOneWidget);
    expect(find.byIcon(Icons.person_add_alt_1), findsNothing);
  });

  testWidgets('a stacked request offers no single answer', (tester) async {
    // "Ayşe, Mehmet and 22 others" is a way of reading many events. There is
    // no one person to accept, so the row keeps sending people to the list.
    await tester.pumpWidget(host(request(from: ['ayse', 'mehmet', 'zeynep'])));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.person_add_alt_1), findsNothing);
  });

  testWidgets('other kinds of notification are untouched', (tester) async {
    await tester.pumpWidget(
      host(
        AppNotification(
          id: 'n2',
          kind: NotificationKind.postLiked,
          createdAt: DateTime.now(),
          isUnread: false,
          actorCount: 1,
          actors: const [
            NotificationActor(id: 'u1', username: 'a', displayName: 'A'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.person_add_alt_1), findsNothing);
  });
}

class _RecordingFriendships extends MockFriendshipRepository {
  final accepted = <String>[];

  @override
  Future<FriendshipState> accept(String userId) async {
    accepted.add(userId);
    return FriendshipState.friends;
  }
}
