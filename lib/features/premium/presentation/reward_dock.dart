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
/// The countdown lives beside the button rather than above it, and it is not
/// there most of the time: it slides out once a minute, sits for a moment, and
/// retracts into the icon it came from. A label that is always out is a label
/// that stops being read after a day; one that appears, says its piece and
/// leaves keeps catching the eye without permanently occupying the map.
///
/// Bottom left, below the Google attribution rather than across it — the map
/// reserves that corner and covering it is not ours to do.
class RewardDock extends ConsumerStatefulWidget {
  const RewardDock({super.key});

  @override
  ConsumerState<RewardDock> createState() => _RewardDockState();
}

class _RewardDockState extends ConsumerState<RewardDock>
    with SingleTickerProviderStateMixin {
  /// How long the label stays out once it has arrived.
  static const _dwell = Duration(seconds: 4);

  /// How often it comes back. Matched to the countdown's own resolution:
  /// showing it more often than the number changes would be showing the same
  /// thing twice.
  static const _every = Duration(minutes: 1);

  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    reverseDuration: const Duration(milliseconds: 320),
  );

  Timer? _cycle;
  Timer? _retract;
  Timer? _tick;

  @override
  void initState() {
    super.initState();

    // Once a minute, so the number on the label is never stale by more than
    // the gap between two showings.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });

    // Shown once shortly after the map settles, so the first thing somebody
    // sees is what the button is for rather than an unexplained coin.
    Timer(const Duration(milliseconds: 900), _show);
    _cycle = Timer.periodic(_every, (_) => _show());
  }

  @override
  void dispose() {
    _cycle?.cancel();
    _retract?.cancel();
    _tick?.cancel();
    _reveal.dispose();
    super.dispose();
  }

  void _show() {
    if (!mounted) return;
    // Nothing to count down to once the reward is waiting; the ring says that
    // on its own and a label would be arguing with it.
    final rewards = ref.read(dailyRewardsProvider).valueOrNull;
    if (rewards == null || rewards.hasClaim) return;

    _reveal.forward();
    _retract?.cancel();
    _retract = Timer(_dwell, () {
      if (mounted) _reveal.reverse();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rewards = ref.watch(dailyRewardsProvider).valueOrNull;
    final ready = rewards?.hasClaim ?? false;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Button(
          ready: ready,
          onTap: () {
            AppHaptics.selection();
            context.push(AppRoutes.dailyRewards);
          },
        ),
        if (rewards != null && !ready)
          _SlidingLabel(
            animation: _reveal,
            text: '${l10n.dailyRewardsNextShort} ${_clock(rewards.resetsAt)}',
          ),
      ],
    );
  }

  static String _clock(DateTime until) {
    final left = until.difference(DateTime.now());
    if (left.isNegative) return '';
    final hours = left.inHours;
    final minutes = left.inMinutes % 60;
    return hours > 0 ? '${hours}s ${minutes}dk' : '${minutes}dk';
  }
}

/// The label, revealed sideways out of the button.
///
/// Width rather than opacity: fading a pill in and out leaves a rectangle of
/// nothing sitting on the map between showings, and the map is the content.
class _SlidingLabel extends StatelessWidget {
  const _SlidingLabel({required this.animation, required this.text});

  final Animation<double> animation;
  final String text;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) {
        if (curved.value == 0) return const SizedBox.shrink();
        return ClipRect(
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: curved.value,
            child: Opacity(
              // Lags the width slightly, so the words arrive after there is
              // room for them rather than being squeezed out of the button.
              opacity: Curves.easeIn.transform(curved.value),
              child: child,
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            color: Colors.black.withValues(alpha: 0.68),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.schedule, size: 12, color: Colors.white70),
              const SizedBox(width: 5),
              Text(
                text,
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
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
              // Lit when there is something waiting, quiet when there is not.
              // A control that glows every day of the week glows on none of
              // them.
              color: ready
                  ? AppColors.premium
                  : Colors.white.withValues(alpha: 0.18),
              width: ready ? 2 : 1,
            ),
            boxShadow: ready
                ? [
                    BoxShadow(
                      color: AppColors.premium.withValues(alpha: 0.45),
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
