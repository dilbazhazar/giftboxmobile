import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/feedback/app_haptics.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/giftcoin.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/visitors_repository.dart';

/// The way to the daily run, parked in the corner of the map.
///
/// A banner above a button, because the two say different things and only one
/// of them changes: the button is always there, and the banner is a countdown
/// that has to keep running whether or not anybody is looking at it. Putting
/// the time inside the button would mean a control whose label moves, which is
/// a control people stop reading.
///
/// Bottom left, where the map has nothing: the pins are wherever they are, and
/// the right-hand side already belongs to the locate button.
class RewardDock extends ConsumerStatefulWidget {
  const RewardDock({super.key});

  @override
  ConsumerState<RewardDock> createState() => _RewardDockState();
}

class _RewardDockState extends ConsumerState<RewardDock> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Once a minute. The countdown is hours long and a second hand on it would
    // be a repaint every second for the life of the map.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rewards = ref.watch(dailyRewardsProvider).valueOrNull;
    final ready = rewards?.hasClaim ?? false;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The banner only exists while there is something to count down to.
        // "Ready" is its own state and does not need a clock.
        if (rewards != null && !ready)
          _Banner(until: rewards.resetsAt, label: l10n.dailyRewardsNextShort),
        if (rewards != null && !ready) const SizedBox(height: 6),
        _Button(
          ready: ready,
          onTap: () {
            AppHaptics.selection();
            context.push(AppRoutes.dailyRewards);
          },
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.until, required this.label});

  final DateTime until;
  final String label;

  @override
  Widget build(BuildContext context) {
    final left = until.difference(DateTime.now());
    if (left.isNegative) return const SizedBox.shrink();

    final hours = left.inHours;
    final minutes = left.inMinutes % 60;
    final clock = hours > 0 ? '${hours}s ${minutes}dk' : '${minutes}dk';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: Colors.black.withValues(alpha: 0.62),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.schedule, size: 12, color: Colors.white70),
          const SizedBox(width: 5),
          Text(
            '$label $clock',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({required this.ready, required this.onTap});

  final bool ready;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Semantics(
      button: true,
      label: l10n.dailyRewards,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: 0.62),
            border: Border.all(
              // Gold when there is something waiting, quiet when there is not.
              // A control that glows every day of the week glows on none of
              // them.
              color: ready
                  ? const Color(0xFFFFD976)
                  : Colors.white.withValues(alpha: 0.18),
              width: ready ? 2 : 1,
            ),
            boxShadow: ready
                ? [
                    BoxShadow(
                      color: const Color(0xFFFFD976).withValues(alpha: 0.35),
                      blurRadius: 16,
                      spreadRadius: -2,
                    ),
                  ]
                : null,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              const GiftCoinMark(size: 38),
              if (ready)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.lightError,
                      border: Border.all(color: Colors.black87, width: 1.6),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
