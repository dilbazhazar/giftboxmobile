import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/friends/data/friendship_repository.dart';
import '../../features/giftbox/data/giftbox_repository.dart';
import '../../features/messages/data/chat_repository.dart';
import '../../features/posts/data/post_repository.dart';
import '../../features/profile/presentation/public_profile_screen.dart';
import '../../features/notifications/data/push_service.dart';
import '../../features/auth/presentation/auth_controller.dart';

/// Throws away every cached read when the signed-in person changes.
///
/// Riverpod caches by provider, not by account, so a map, an inbox and a
/// friends list all survive a sign-out. Sign back in — or delete the account
/// and register again — and the app answers with what the *previous* person
/// could see, which is at best stale and at worst somebody else's data.
///
/// It shows up in an odd way: a freshly re-registered account sees an empty
/// map, because the answer still on hand is the old account's, and that one
/// had every nearby Giftbox filtered out as already-opened or its own. It
/// looks like the Giftboxes are gone until something forces a refresh.
///
/// So the rule is stated once, here, rather than at every sign-out call site:
/// a new identity means every read starts again.
final sessionScopeProvider = Provider<void>((ref) {
  String? previous = ref.read(currentUserProvider)?.id;

  ref.listen(currentUserProvider, (_, user) {
    final next = user?.id;
    if (next == previous) return;
    previous = next;

    // Signing out clears them too. Leaving the last account's data in memory
    // until the next sign-in is a second person's problem waiting to happen.
    ref.invalidate(nearbyGiftboxesProvider);
    ref.invalidate(myGiftboxesProvider);
    ref.invalidate(friendsProvider);
    ref.invalidate(friendRequestsProvider);
    ref.invalidate(publicProfileProvider);
    ref.invalidate(conversationsProvider);
    ref.invalidate(messagesControllerProvider);
    // Auto-disposing, so it only lingers while a wall is on screen — but a
    // profile open across a sign-out is exactly that case.
    ref.invalidate(postWallProvider);

    // The device follows the person. Signing in registers this phone against
    // the new account; signing out hands it back, so the next person to hold
    // it does not receive the last person's notifications.
    ref.read(pushServiceProvider).onIdentityChanged();
  });
});
