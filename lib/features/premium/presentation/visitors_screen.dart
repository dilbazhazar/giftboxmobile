import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_refresh.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/visitors_repository.dart';
import '../domain/profile_visitor.dart';
import 'locked_face.dart';
import 'premium_gate.dart';

/// Who has been looking.
///
/// Two numbers at the top and a list under them, and the list is where the
/// difference between paying and not shows. The numbers do not: how many people
/// and how many visits are true for everybody, because a count that is hidden
/// teaches nothing except that something is being hidden.
class VisitorsScreen extends ConsumerStatefulWidget {
  const VisitorsScreen({super.key});

  @override
  ConsumerState<VisitorsScreen> createState() => _VisitorsScreenState();
}

class _VisitorsScreenState extends ConsumerState<VisitorsScreen> {
  @override
  void initState() {
    super.initState();
    // The button in the profile bar keeps this alive, so opening the screen
    // would otherwise show whatever the badge was already holding. Somebody
    // who taps a count is asking whether it has changed.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.invalidate(profileVisitorsProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final async = ref.watch(profileVisitorsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.visitors),
        centerTitle: false,
        titleSpacing: 0,
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppErrorState(
          title: l10n.errorGeneric,
          retryLabel: l10n.retry,
          onRetry: () => ref.invalidate(profileVisitorsProvider),
        ),
        data: (visitors) {
          if (visitors.uniqueVisitors == 0) {
            return EmptyState(
              icon: Icons.visibility_outlined,
              title: l10n.visitorsEmpty,
              body: l10n.visitorsEmptyBody,
            );
          }

          return AppRefresh(
            onRefresh: () async {
              ref.invalidate(profileVisitorsProvider);
              await ref.read(profileVisitorsProvider.future);
            },
            child: ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
              children: [
                _Totals(visitors: visitors),
                const SizedBox(height: AppSpacing.sm),
                for (var i = 0; i < visitors.items.length; i++)
                  _VisitorRow(visitor: visitors.items[i], seed: i),
                if (visitors.locked) ...[
                  if (visitors.hiddenCount > 0)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.page,
                        AppSpacing.md,
                        AppSpacing.page,
                        0,
                      ),
                      child: Row(
                        children: [
                          LockedFaceRow(shown: 0, hidden: visitors.hiddenCount),
                          Text(
                            l10n.visitorsLockedMore(visitors.hiddenCount),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: palette.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  PremiumGate(label: l10n.visitorsUnlock),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.visitors});

  final ProfileVisitors visitors;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Text(
            l10n.visitorsUnique(visitors.uniqueVisitors),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '· ${l10n.visitorsTotal(visitors.totalVisits)}',
            style: TextStyle(fontSize: 13, color: palette.mutedText),
          ),
        ],
      ),
    );
  }
}

class _VisitorRow extends StatelessWidget {
  const _VisitorRow({required this.visitor, required this.seed});

  final ProfileVisitor visitor;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    final subtitle = [
      // A phrase, not a quantity: "7 gün" under somebody's name reads like
      // how long they spent looking rather than when they were last here.
      Formatters.ago(
        visitor.lastViewedAt,
        Localizations.localeOf(context),
      ),
      if (visitor.visits > 1) l10n.visitorsVisitCount(visitor.visits),
    ].join(' · ');

    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          if (visitor.hidden)
            LockedFace(size: 44, seed: seed * 17 + 3)
          else
            UserAvatar(
              media: visitor.avatar,
              fallbackLabel: visitor.name,
              size: 44,
              isPremium: visitor.isPremium,
            ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (visitor.hidden)
                  // A grey bar rather than the word "hidden" repeated down the
                  // page: the shape of a name is enough to say a name is
                  // missing, and it does not read as somebody's actual name.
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
                    visitor.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: palette.mutedText),
                ),
              ],
            ),
          ),
          if (visitor.hidden)
            const Icon(Icons.lock_outline, size: 16, color: AppColors.premium),
        ],
      ),
    );

    if (visitor.hidden || visitor.id == null) return row;

    return InkWell(
      onTap: () => context.push(AppRoutes.person(visitor.id!)),
      child: row,
    );
  }
}
