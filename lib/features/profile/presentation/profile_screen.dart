import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../premium/data/visitors_repository.dart';
import '../../premium/presentation/visitors_button.dart';
import '../../premium/data/premium_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/gift_glyph.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../core/utils/formatters.dart';
import '../../auth/presentation/auth_controller.dart';
import 'avatar_actions.dart';
import 'avatar_viewer.dart';
import '../../media/domain/media.dart';
import '../../giftbox/data/giftbox_repository.dart';
import '../../giftbox/presentation/giftbox_peek.dart';
import '../../giftbox/domain/giftbox.dart';
import '../../posts/data/post_repository.dart';
import '../../posts/presentation/post_grid.dart';
import '../../../core/widgets/app_refresh.dart';
import 'profile_header.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final user = ref.watch(currentUserProvider);

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          // The handle, not the word "profile". You know whose profile this
          // is; what you might not remember is which name you chose.
          title: Text('@${user.username}'),
          // Centred on your own profile: the bar carries an action on each
          // side, and a title pushed against one of them looks like it
          // belongs to that button.
          centerTitle: true,
          titleTextStyle: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          leading: IconButton(
            // A bare plus. The boxed version read as a button drawn inside a
            // button, and the bar already says where it can be pressed.
            icon: Icon(Icons.add, size: 28, color: palette.text),
            tooltip: l10n.newPost,
            onPressed: () => context.push(AppRoutes.createPost),
          ),
          actions: [
            // Beside the plus in the sense that matters: the two things a
            // person does on their own profile are add something and see who
            // has been round. Everything after this is settings.
            const VisitorsButton(),
            IconButton(
              icon: Icon(Icons.qr_code_2, color: palette.text),
              tooltip: l10n.friendCode,
              onPressed: () => context.push(AppRoutes.friendCode),
            ),
            IconButton(
              icon: Icon(Icons.settings_outlined, color: palette.text),
              tooltip: l10n.settings,
              onPressed: () => context.push(AppRoutes.settings),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
        ),
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(
              child: ProfileHeader(
                avatar: user.avatar,
                displayName: user.displayName,
                bio: user.bio,
                // Read through the premium provider rather than off the
                // user, so the badge lights the moment a purchase completes
                // instead of on the next time the profile is fetched.
                isPremium: ref.watch(isPremiumProvider),
                postCount: user.postCount,
                friendCount: user.friendCount,
                giftboxCount: user.giftboxCount,
                avatarHeroTag: '${avatarHeroPrefix('me')}-0',
                // Tap enlarges, long press goes straight to the menu.
                // Editing is reachable from inside the viewer too, so the
                // shortcut is a convenience, not the only way in.
                onAvatarTap: () => showAvatarViewer(
                  context,
                  ref: ref,
                  media: user.avatar,
                  heroPrefix: avatarHeroPrefix('me'),
                  isMine: true,
                ),
                onAvatarLongPress: () => showAvatarActions(context, ref),
                onFriendsTap: () => context.push(AppRoutes.friends),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabBarHeader(
                background: palette.background,
                border: palette.border,
                tabBar: TabBar(
                  // Moving through a set, so the lightest pattern.
                  onTap: (_) => AppHaptics.selection(),
                  // Two, not three. The third was a bookmark tab that never
                  // had anything to bookmark — a permanent empty state behind
                  // an icon, which teaches people that tabs here might be
                  // decoration. It comes back when saving exists.
                  tabs: const [
                    Tab(icon: Icon(Icons.grid_view, size: 20)),
                    Tab(icon: Icon(Icons.card_giftcard, size: 20)),
                  ],
                ),
              ),
            ),
          ],
          body: TabBarView(
            children: [
              AppRefresh(
                onRefresh: () => _refresh(ref),
                child: PostGrid(
                  userId: user.id,
                  emptyTitle: l10n.noPostsYet,
                  emptyBody: l10n.noPostsYetBody,
                  emptyAction: ElevatedButton(
                    onPressed: () => context.push(AppRoutes.createPost),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(200, 46),
                    ),
                    child: Text(l10n.shareFirstPost),
                  ),
                ),
              ),
              AppRefresh(
                onRefresh: () => _refresh(ref),
                child: const _MyGiftboxGrid(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The profile's numbers and its Giftbox grid both come from the map's
  /// read, so pulling anywhere on this screen refreshes the same thing — plus
  /// the wall, which has a read of its own.
  Future<void> _refresh(WidgetRef ref) async {
    await ref.read(authControllerProvider.notifier).refreshUser();
    ref.invalidate(myGiftboxesProvider);
    // Pulled from either tab, so the footprint's count is refreshed from
    // both — it sits in the bar above them.
    ref.invalidate(profileVisitorsProvider);

    final me = ref.read(currentUserProvider);
    await Future.wait([
      ref.read(myGiftboxesProvider.future),
      ref.read(profileVisitorsProvider.future),
      if (me != null) ref.read(postWallProvider(me.id).notifier).refresh(),
    ]);
  }
}

class _TabBarHeader extends SliverPersistentHeaderDelegate {
  const _TabBarHeader({
    required this.tabBar,
    required this.background,
    required this.border,
  });

  final TabBar tabBar;
  final Color background;
  final Color border;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(color: background, child: tabBar);
  }

  @override
  bool shouldRebuild(_TabBarHeader oldDelegate) =>
      oldDelegate.background != background;
}

/// The creator's own Giftboxes, with the reach only they can see.
class _MyGiftboxGrid extends ConsumerWidget {
  const _MyGiftboxGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mine = ref.watch(myGiftboxesProvider);
    final giftboxes = mine.valueOrNull ?? const <Giftbox>[];

    // "You have not dropped one yet" is a claim, and it must not be made
    // while the answer is still in flight.
    if (giftboxes.isEmpty && mine.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (giftboxes.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: AppSpacing.xxxl),
        children: [
          EmptyState(
            icon: Icons.card_giftcard,
            title: l10n.noGiftboxesYet,
            body: l10n.noGiftboxesYetBody,
            action: ElevatedButton(
              onPressed: () => context.push(AppRoutes.createGiftbox),
              style: ElevatedButton.styleFrom(minimumSize: const Size(200, 46)),
              child: Text(l10n.dropGiftbox),
            ),
          ),
        ],
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        110,
      ),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: AppSpacing.sm,
        crossAxisSpacing: AppSpacing.sm,
        childAspectRatio: 1080 / 1920,
      ),
      itemCount: giftboxes.length,
      itemBuilder: (context, i) {
        final giftbox = giftboxes[i];
        final cover = giftbox.media.isEmpty ? null : giftbox.media.first;
        return GestureDetector(
          onTap: () => context.push(AppRoutes.giftbox(giftbox.id)),
          // A hold looks closer and offers the one thing a tap cannot: taking
          // it back. Deliberate enough for a destructive action, and it keeps
          // every tile clean for the taps that only want to open it.
          onLongPress: () => showGiftboxPeek(context, ref, giftbox),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppImage(
                  media: cover,
                  variant: MediaVariant.giftboxThumbnail,
                  placeholderIcon: const GiftGlyph(size: 28),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 5,
                    ),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Color(0xCC000000), Color(0x00000000)],
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.visibility_outlined,
                          size: 13,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${giftbox.viewCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          Formatters.remaining(
                            giftbox.remaining,
                            Localizations.localeOf(context),
                          ),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
