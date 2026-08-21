import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/gift_glyph.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../core/utils/formatters.dart';
import '../../auth/presentation/auth_controller.dart';
import 'avatar_actions.dart';
import 'avatar_viewer.dart';
import '../../media/domain/media.dart';
import '../../giftbox/data/giftbox_repository.dart';
import '../../giftbox/domain/giftbox.dart';
import '../../posts/data/post_repository.dart';
import '../../posts/presentation/post_grid.dart';
import '../../../core/widgets/app_refresh.dart';
import 'profile_stats.dart';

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
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.profile),
          centerTitle: false,
          titleTextStyle: Theme.of(context).textTheme.headlineSmall,
          actions: [
            IconButton(
              icon: Icon(Icons.add_box_outlined, color: palette.text),
              tooltip: l10n.newPost,
              onPressed: () => context.push(AppRoutes.createPost),
            ),
            IconButton(
              icon: Icon(Icons.settings_outlined, color: palette.text),
              onPressed: () => context.push(AppRoutes.settings),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
        ),
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  const SizedBox(height: AppSpacing.sm),
                  Semantics(
                    label: user.avatar == null
                        ? l10n.editAvatarSemantics
                        : l10n.viewAvatarSemantics,
                    button: true,
                    child: GestureDetector(
                      // Tap enlarges, long press goes straight to the menu.
                      // Editing is reachable from inside the viewer too, so
                      // the shortcut is a convenience, not the only way in.
                      onTap: () => showAvatarViewer(
                        context,
                        ref: ref,
                        media: user.avatar,
                        heroPrefix: avatarHeroPrefix('me'),
                        isMine: true,
                      ),
                      onLongPress: () => showAvatarActions(context, ref),
                      child: Hero(
                        tag: '${avatarHeroPrefix('me')}-0',
                        child: UserAvatar(
                          media: user.avatar,
                          fallbackLabel: user.displayName,
                          size: 96,
                          // A hairline in the page's own border colour. The
                          // brand ring that used to sit here read as a status
                          // badge on a photo that carries no status.
                          borderColor: palette.border,
                          borderWidth: 1,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '@${user.username}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      InkWell(
                        onTap: () => context.push(AppRoutes.friendCode),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.qr_code_2,
                            size: 20,
                            color: palette.mutedText,
                          ),
                        ),
                      ),
                      if (user.isPremium) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.workspace_premium,
                          size: 18,
                          color: palette.primary,
                        ),
                      ],
                    ],
                  ),
                  if (user.bio != null && user.bio!.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xxxl,
                      ),
                      child: Text(
                        user.bio!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ProfileStat(value: user.postCount, label: l10n.posts),
                      const ProfileStatDivider(),
                      ProfileStat(
                        value: user.friendCount,
                        label: l10n.friends,
                        // The number is the obvious place to reach for when
                        // you want the list behind it.
                        onTap: () => context.push(AppRoutes.friends),
                      ),
                      const ProfileStatDivider(),
                      ProfileStat(
                        value: user.giftboxCount,
                        label: l10n.giftboxes,
                      ),
                    ],
                  ),
                  // No "add friend" button here. Adding people is something
                  // you do from the map, where the people are — see the icon
                  // beside the bell.
                  const SizedBox(height: AppSpacing.lg),
                ],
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
                  tabs: const [
                    Tab(icon: Icon(Icons.grid_view, size: 20)),
                    Tab(icon: Icon(Icons.card_giftcard, size: 20)),
                    Tab(icon: Icon(Icons.bookmark_border, size: 20)),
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
              AppRefresh(
                onRefresh: () => _refresh(ref),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: 100),
                    EmptyState(
                      icon: Icons.bookmark_border,
                      title: l10n.emptyNearby,
                    ),
                  ],
                ),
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

    final me = ref.read(currentUserProvider);
    await Future.wait([
      ref.read(myGiftboxesProvider.future),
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
