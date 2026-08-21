import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/gift_glyph.dart';
import '../../../core/widgets/responsive.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../giftbox/data/giftbox_repository.dart';
import '../../giftbox/domain/giftbox.dart';

/// Secondary to the map: a plain nearby list, not an infinite global feed.
class DiscoverScreen extends ConsumerWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final giftboxes = ref.watch(nearbyGiftboxesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.nearbyGiftboxes),
        centerTitle: false,
        titleTextStyle: Theme.of(context).textTheme.headlineSmall,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: palette.text),
            tooltip: l10n.refresh,
            onPressed: () => ref.invalidate(nearbyGiftboxesProvider),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: RefreshIndicator(
        color: palette.primary,
        onRefresh: () async {
          ref.invalidate(nearbyGiftboxesProvider);
          await ref.read(nearbyGiftboxesProvider.future);
        },
        child: giftboxes.when(
          // Placeholders keep the layout stable instead of a spinner that
          // blanks the screen and then jumps.
          loading: () => PageWidth(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                110,
              ),
              itemCount: 6,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.md),
              itemBuilder: (_, __) => const GiftboxRowSkeleton(),
            ),
          ),
          error: (_, __) => AppErrorState(
            title: l10n.errorGeneric,
            retryLabel: l10n.retry,
            onRetry: () => ref.invalidate(nearbyGiftboxesProvider),
          ),
          data: (items) {
            if (items.isEmpty) {
              return ListView(
                children: [
                  const SizedBox(height: 120),
                  EmptyState(
                    icon: Icons.explore_outlined,
                    title: l10n.emptyNearby,
                    body: l10n.emptyNearbyBody,
                  ),
                ],
              );
            }
            return PageWidth(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  110,
                ),
                itemCount: items.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, i) => _GiftboxRow(giftbox: items[i]),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GiftboxRow extends StatelessWidget {
  const _GiftboxRow({required this.giftbox});

  final Giftbox giftbox;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context);

    return SurfaceCard(
      onTap: () => context.push(AppRoutes.giftbox(giftbox.id)),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: palette.surface2,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Center(
              child: GiftGlyph(
                size: 28,
                colors: giftbox.canOpen
                    ? GiftGlyphColors.classic
                    : GiftGlyphColors.muted,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      Formatters.distance(giftbox.distanceMeters),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (giftbox.isMine) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: palette.radiusFill,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          l10n.yourGiftbox,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: palette.primary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.droppedAgo(
                    Formatters.shortAgo(giftbox.createdAt, locale),
                  ),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                ),
              ],
            ),
          ),
          // View counts are creator-only data, so they appear on your own
          // boxes and nowhere else.
          if (giftbox.isMine)
            CountPill(
              icon: Icons.visibility_outlined,
              label: '${giftbox.viewCount}',
            )
          else if (!giftbox.canOpen)
            Icon(Icons.lock_outline, size: 17, color: palette.mutedText)
          else
            Icon(Icons.chevron_right, size: 20, color: palette.mutedText),
        ],
      ),
    );
  }
}
