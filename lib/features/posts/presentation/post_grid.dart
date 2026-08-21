import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../media/domain/media.dart';
import '../data/post_repository.dart';
import '../domain/post.dart';

/// One person's wall as a grid of square tiles.
///
/// Three across with hairline gaps, because that is the density at which a
/// wall reads as a body of work rather than as a list of photographs. Tiles
/// are square while the photos are 4:5, so each is centre-cropped — a uniform
/// grid is worth the slivers it costs.
///
/// The next page is fetched when a tile near the end is built, not from a
/// scroll listener, so the grid pages the same way whether it scrolls itself
/// or sits inside a page that scrolls for it.
class PostGrid extends ConsumerWidget {
  const PostGrid({
    super.key,
    required this.userId,
    this.emptyTitle,
    this.emptyBody,
    this.emptyAction,
    this.bottomPadding = 110,
    this.shrinkWrap = false,
  });

  final String userId;

  final String? emptyTitle;
  final String? emptyBody;
  final Widget? emptyAction;

  /// Room for whatever floats over the bottom of the page.
  final double bottomPadding;

  /// Set when the grid lives inside something that already scrolls. Two
  /// scrollable areas on one axis is a page that fights the thumb.
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final wall = ref.watch(postWallProvider(userId));

    return wall.when(
      loading: () => _Frame(
        shrinkWrap: shrinkWrap,
        child: _GridSkeleton(shrinkWrap: shrinkWrap),
      ),
      error: (_, __) => _Frame(
        shrinkWrap: shrinkWrap,
        child: EmptyState(icon: Icons.wifi_off, title: l10n.errorGeneric),
      ),
      data: (page) {
        if (page.items.isEmpty) {
          return _Frame(
            shrinkWrap: shrinkWrap,
            child: EmptyState(
              icon: Icons.grid_view,
              title: emptyTitle ?? l10n.noPostsYet,
              body: emptyBody,
              action: emptyAction,
            ),
          );
        }

        return GridView.builder(
          shrinkWrap: shrinkWrap,
          physics: shrinkWrap
              ? const NeverScrollableScrollPhysics()
              : const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(2, 2, 2, bottomPadding),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
            childAspectRatio: PostFormat.gridAspectRatio,
          ),
          itemCount: page.items.length,
          itemBuilder: (context, i) {
            // A row early, so the next tiles are already there by the time the
            // thumb reaches them.
            if (page.hasMore && i >= page.items.length - 6) {
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => ref.read(postWallProvider(userId).notifier).loadMore(),
              );
            }
            return PostGridTile(post: page.items[i]);
          },
        );
      },
    );
  }
}

/// Keeps the loading, empty and error states pullable when the grid owns the
/// scroll, and plain boxes when it does not.
class _Frame extends StatelessWidget {
  const _Frame({required this.shrinkWrap, required this.child});

  final bool shrinkWrap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (shrinkWrap) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
        child: child,
      );
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: AppSpacing.xxxl),
      children: [child],
    );
  }
}

class PostGridTile extends StatelessWidget {
  const PostGridTile({super.key, required this.post});

  final Post post;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Semantics(
      button: true,
      label: l10n.openPost,
      child: GestureDetector(
        onTap: () {
          AppHaptics.tap();
          context.push(AppRoutes.post(post.author.id, post.id));
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppImage(
              media: post.cover,
              variant: MediaVariant.postThumbnail,
              placeholderIcon: const Icon(Icons.image_outlined, size: 22),
            ),
            if (post.hasCarousel)
              const Positioned(
                top: 5,
                right: 5,
                child: Icon(
                  Icons.collections,
                  size: 15,
                  color: Colors.white,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton({required this.shrinkWrap});

  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
      ),
      itemCount: shrinkWrap ? 6 : 9,
      itemBuilder: (context, _) => ColoredBox(color: palette.surface),
    );
  }
}
