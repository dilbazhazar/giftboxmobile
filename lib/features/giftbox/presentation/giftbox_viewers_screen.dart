import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../premium/presentation/locked_face.dart';
import '../../premium/presentation/premium_gate.dart';
import 'giftbox_detail_screen.dart' show giftboxSummaryProvider;
import '../domain/giftbox.dart';

/// Everyone who walked to a Giftbox.
///
/// The count was already on the Giftbox; this is the list behind it. For a free
/// owner every row is anonymous — the times are real, the faces are not anybody
/// — and the way out is at the bottom rather than covering the list, because
/// what is being sold is easier to want once you can see how much of it there
/// is.
class GiftboxViewersScreen extends ConsumerWidget {
  const GiftboxViewersScreen({super.key, required this.giftboxId});

  final String giftboxId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(giftboxSummaryProvider(giftboxId));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.giftboxViewers),
        centerTitle: false,
        titleSpacing: 0,
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: l10n.errorGeneric,
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(giftboxSummaryProvider(giftboxId)),
        ),
        data: (giftbox) {
          if (giftbox.viewers.isEmpty) {
            return EmptyState(
              icon: Icons.visibility_outlined,
              title: l10n.giftboxViewersEmpty,
            );
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.md,
                  AppSpacing.page,
                  AppSpacing.sm,
                ),
                child: Text(
                  l10n.viewCount(giftbox.viewCount),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              for (var i = 0; i < giftbox.viewers.length; i++)
                _ViewerRow(viewer: giftbox.viewers[i], seed: i),
              if (giftbox.viewersLocked)
                PremiumGate(label: l10n.giftboxViewersLocked),
            ],
          );
        },
      ),
    );
  }
}

class _ViewerRow extends StatelessWidget {
  const _ViewerRow({required this.viewer, required this.seed});

  final GiftboxViewer viewer;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    final when = l10n.openedAt(
      Formatters.shortAgo(viewer.openedAt, Localizations.localeOf(context)),
    );

    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          if (viewer.hidden)
            LockedFace(size: 44, seed: seed * 23 + 11)
          else
            UserAvatar(
              media: viewer.avatar,
              fallbackLabel: viewer.username,
              size: 44,
              isPremium: viewer.isPremium,
            ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (viewer.hidden)
                  Container(
                    width: 96 + (seed % 3) * 22,
                    height: 12,
                    decoration: BoxDecoration(
                      color: palette.mutedText.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  )
                else
                  Text(
                    viewer.displayName?.trim().isNotEmpty ?? false
                        ? viewer.displayName!
                        : (viewer.username ?? ''),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                const SizedBox(height: 4),
                Text(
                  // The handle rides with the time rather than taking a line
                  // of its own: a row this size has room for a name and one
                  // quiet line, and the handle is the quieter half of it.
                  viewer.hidden || viewer.username == null
                      ? when
                      : '@${viewer.username} · $when',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: palette.mutedText),
                ),
              ],
            ),
          ),
          if (viewer.hidden)
            const Icon(Icons.lock_outline, size: 16, color: AppColors.premium),
        ],
      ),
    );

    if (viewer.hidden || viewer.id == null) return row;

    return InkWell(
      onTap: () => context.push(AppRoutes.person(viewer.id!)),
      child: row,
    );
  }
}
