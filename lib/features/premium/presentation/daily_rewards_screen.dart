import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/widgets/giftcoin.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/visitors_repository.dart';
import '../domain/daily_reward.dart';

/// Seven days, and what each one is worth.
///
/// The run is the product: a board where six of the seven tiles are worth less
/// than the last one, and missing a day sends you back to the first. Drawing it
/// as a list of numbers would hide that; drawing it as a board makes the shape
/// of the week visible at a glance, which is the only reason somebody comes
/// back on the fourth day.
///
/// Nothing here decides what anything is worth. The board, the streak and the
/// amounts all arrive from the server, and the claim button sends no number.
class DailyRewardsScreen extends ConsumerStatefulWidget {
  const DailyRewardsScreen({super.key});

  @override
  ConsumerState<DailyRewardsScreen> createState() => _DailyRewardsScreenState();
}

class _DailyRewardsScreenState extends ConsumerState<DailyRewardsScreen>
    with TickerProviderStateMixin {
  late final AnimationController _aurora = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  )..repeat();

  Timer? _tick;
  bool _busy = false;
  DailyRewardClaim? _celebrating;

  @override
  void initState() {
    super.initState();
    // The countdown is measured in hours; once a minute is plenty and stops
    // the last minute sitting on "1dk" after it has gone.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    // Opened to check, so it asks rather than showing what it had.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.invalidate(dailyRewardsProvider);
    });
  }

  @override
  void dispose() {
    _aurora.dispose();
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _claim() async {
    if (_busy) return;
    setState(() => _busy = true);
    AppHaptics.impact();

    try {
      final claim = await ref.read(visitorsRepositoryProvider).claim();
      ref.invalidate(dailyRewardsProvider);
      if (!mounted) return;
      AppHaptics.success();
      setState(() {
        _busy = false;
        _celebrating = claim;
      });
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ref.invalidate(dailyRewardsProvider);
      final l10n = AppLocalizations.of(context);
      AppFeedback.error(
        context,
        e.code == 'REWARD_ALREADY_CLAIMED'
            ? l10n.dailyRewardsClaimed
            : l10n.errorGeneric,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppFeedback.error(context, AppLocalizations.of(context).errorGeneric);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(dailyRewardsProvider);
    final onDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: onDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: onDark
            ? const Color(0xFF0A0710)
            : const Color(0xFFFBF7FD),
        body: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _aurora,
                  builder: (context, _) => CustomPaint(
                    painter: _AuroraPainter(
                      phase: _aurora.value,
                      onDark: onDark,
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  _Header(
                    balance: async.valueOrNull?.balance ?? 0,
                    streak: async.valueOrNull?.streak ?? 1,
                    onClose: () => context.pop(),
                  ),
                  Expanded(
                    child: async.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (_, __) => Center(
                        child: TextButton(
                          onPressed: () =>
                              ref.invalidate(dailyRewardsProvider),
                          child: Text(l10n.retry),
                        ),
                      ),
                      data: (rewards) => _Board(
                        rewards: rewards,
                        busy: _busy,
                        onClaim: _claim,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_celebrating != null)
              Positioned.fill(
                child: _Celebration(
                  claim: _celebrating!,
                  onDone: () => setState(() => _celebrating = null),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.balance,
    required this.streak,
    required this.onClose,
  });

  final int balance;
  final int streak;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onDark = Theme.of(context).brightness == Brightness.dark;
    final text = onDark ? Colors.white : Colors.black;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Column(
        children: [
          Row(
            children: [
              // The balance sits where money sits in every app that has any:
              // top left, always visible, never explained.
              Container(
                padding: const EdgeInsets.fromLTRB(8, 5, 12, 5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  color: onDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.05),
                ),
                child: GiftCoinBalance(amount: balance, color: text),
              ),
              const SizedBox(width: AppSpacing.sm),
              // Beside the balance rather than at the bottom of the page: it
              // is the answer to the number next to it.
              _AddCoins(onTap: () => context.push(AppRoutes.buyGiftCoins)),
              const Spacer(),
              // Where in the run today is, centred and at the very top. It was
              // under the board, which is the one place somebody checking
              // their streak would not look.
              _StreakChip(streak: streak),
              const Spacer(),
              _GlassClose(onTap: onClose, label: l10n.premiumClose),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.dailyRewards,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.dailyRewardsSubtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.35,
              color: text.withValues(alpha: 0.55),
            ),
          ),
        ],
      ),
    );
  }
}

/// Which day of the run today is.
class _StreakChip extends StatelessWidget {
  const _StreakChip({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final onDark = Theme.of(context).brightness == Brightness.dark;
    final text = onDark ? Colors.white : Colors.black;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: AppColors.premium.withValues(alpha: onDark ? 0.16 : 0.11),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.local_fire_department,
            size: 14,
            color: AppColors.premium,
          ),
          const SizedBox(width: 4),
          Text(
            '$streak/7',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: text,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddCoins extends StatelessWidget {
  const _AddCoins({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l10n.buyGiftCoins,
      child: Material(
        color: AppColors.premium,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const SizedBox(
            width: 30,
            height: 30,
            child: Icon(Icons.add, size: 19, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _GlassClose extends StatelessWidget {
  const _GlassClose({required this.onTap, required this.label});

  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final onDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: onDark
            ? Colors.white.withValues(alpha: 0.09)
            : Colors.black.withValues(alpha: 0.05),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              Icons.close,
              size: 20,
              color: (onDark ? Colors.white : Colors.black).withValues(
                alpha: 0.8,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({
    required this.rewards,
    required this.busy,
    required this.onClaim,
  });

  final DailyRewards rewards;
  final bool busy;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = rewards.days.where((d) => d.day == rewards.streak).firstOrNull;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.xxxl,
      ),
      children: [
        // The offer, at the top. It was under the board, which on a phone
        // meant it did not exist.
        if (!rewards.isPremium) ...[
          _PremiumOffer(label: l10n.dailyRewardsPremiumLocked),
          const SizedBox(height: AppSpacing.lg),
        ],
        // Six across the top, the seventh across the bottom. The last day is
        // worth more than the first six together, and a grid that gave it the
        // same square would be hiding the only reason to finish.
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          crossAxisSpacing: AppSpacing.sm,
          mainAxisSpacing: AppSpacing.sm,
          // Sized from the content, not the other way round: at 0.72 the
          // tiles came up ~17 points short on a 390-point phone and the
          // premium amounts were cut off at the bottom edge — reported from
          // a device, invisible in the golden sizes we happened to try.
          childAspectRatio: 0.58,
          children: [
            for (final day in rewards.days.take(6))
              _DayTile(day: day, isPremium: rewards.isPremium),
          ],
        ),
        if (rewards.days.length >= 7) ...[
          const SizedBox(height: AppSpacing.sm),
          _FinalDay(day: rewards.days[6], isPremium: rewards.isPremium),
        ],

        const SizedBox(height: AppSpacing.xl),

        if (rewards.claimedToday)
          _Waiting(until: rewards.resetsAt)
        else
          _ClaimButton(
            label: l10n.dailyRewardsClaim(today?.freeAmount ?? 0),
            busy: busy,
            onPressed: rewards.hasClaim ? onClaim : null,
          ),

      ],
    );
  }
}

/// One day, with the free slot above and the premium slot below it.
///
/// Two rows rather than one number, because the second row is the offer: a
/// person on the free plan sees, on every tile, exactly what they are not
/// taking. Greyed out rather than hidden — a locked thing you can see is an
/// argument, and a hidden one is nothing at all.
class _DayTile extends StatelessWidget {
  const _DayTile({required this.day, required this.isPremium});

  final DailyRewardDay day;
  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onDark = Theme.of(context).brightness == Brightness.dark;
    final text = onDark ? Colors.white : Colors.black;

    final live = day.claimable;
    final done = day.claimed;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        color: done
            ? (onDark
                  ? Colors.white.withValues(alpha: 0.03)
                  : Colors.black.withValues(alpha: 0.03))
            : (onDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.white.withValues(alpha: 0.75)),
        border: Border.all(
          color: live
              ? AppColors.premium
              : (onDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06)),
          width: live ? 2 : 1,
        ),
        boxShadow: live
            ? [
                BoxShadow(
                  color: AppColors.premium.withValues(alpha: 0.25),
                  blurRadius: 16,
                  spreadRadius: -4,
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.dailyRewardsDay(day.day),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: live ? AppColors.premium : text.withValues(alpha: 0.5),
              ),
            ),

            // The free slot.
            _Slot(
              amount: day.freeAmount,
              enabled: true,
              faded: done,
            ),

            Container(
              height: 1,
              margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              color: text.withValues(alpha: 0.08),
            ),

            // The premium slot, dead unless it has been bought.
            _Slot(
              amount: day.premiumAmount,
              enabled: isPremium,
              faded: done,
              premium: true,
            ),

            if (done)
              const Icon(
                Icons.check_circle,
                size: 15,
                color: AppColors.premium,
              )
            else
              const SizedBox(height: 15),
          ],
        ),
      ),
    );
  }
}

/// The seventh day, wide, with the two slots beside each other.
///
/// Stacked the way the other six are, this tile ran out of height and the two
/// halves ended up on top of one another. Across is the right answer anyway:
/// the last day is worth more than the first six together, and a shape nobody
/// else on the board has is how a board says so.
class _FinalDay extends StatelessWidget {
  const _FinalDay({required this.day, required this.isPremium});

  final DailyRewardDay day;
  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onDark = Theme.of(context).brightness == Brightness.dark;
    final text = onDark ? Colors.white : Colors.black;

    final live = day.claimable;
    final done = day.claimed;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        color: done
            ? (onDark
                  ? Colors.white.withValues(alpha: 0.03)
                  : Colors.black.withValues(alpha: 0.03))
            : (onDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : Colors.white.withValues(alpha: 0.75)),
        border: Border.all(
          color: live
              ? AppColors.premium
              : (onDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06)),
          width: live ? 2 : 1,
        ),
        boxShadow: live
            ? [
                BoxShadow(
                  color: AppColors.premium.withValues(alpha: 0.25),
                  blurRadius: 16,
                  spreadRadius: -4,
                ),
              ]
            : null,
      ),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                l10n.dailyRewardsDay(day.day),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: live
                      ? AppColors.premium
                      : text.withValues(alpha: 0.5),
                ),
              ),
              if (done) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.check_circle,
                  size: 14,
                  color: AppColors.premium,
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _Slot(
                    amount: day.freeAmount,
                    enabled: true,
                    faded: done,
                    big: true,
                  ),
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: text.withValues(alpha: 0.08),
                ),
                Expanded(
                  child: _Slot(
                    amount: day.premiumAmount,
                    enabled: isPremium,
                    faded: done,
                    premium: true,
                    big: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.amount,
    required this.enabled,
    required this.faded,
    this.premium = false,
    this.big = false,
  });

  final int amount;
  final bool enabled;
  final bool faded;
  final bool premium;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final onDark = Theme.of(context).brightness == Brightness.dark;
    final text = onDark ? Colors.white : Colors.black;
    final alpha = !enabled ? 0.28 : (faded ? 0.45 : 1.0);

    return Opacity(
      opacity: alpha,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              // Greyed rather than a second drawing: one mark, dimmed when
              // it is not for you, is easier to recognise than two.
              Opacity(
                opacity: enabled ? 1 : 0.55,
                child: GiftCoinMark(size: big ? 52 : 34),
              ),
              if (premium && !enabled)
                const Icon(Icons.lock, size: 12, color: Colors.white),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '$amount',
            style: TextStyle(
              fontSize: big ? 18 : 13.5,
              fontWeight: FontWeight.w700,
              color: premium ? AppColors.premium : text,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClaimButton extends StatelessWidget {
  const _ClaimButton({
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;

    return SizedBox(
      width: double.infinity,
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          gradient: LinearGradient(
            colors: enabled
                ? const [AppColors.premium, AppColors.premiumDeep]
                : [
                    AppColors.premium.withValues(alpha: 0.35),
                    AppColors.premiumDeep.withValues(alpha: 0.35),
                  ],
          ),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: AppColors.premium.withValues(alpha: 0.35),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                    spreadRadius: -6,
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : Text(
                      label,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Today is taken. What is left is the wait, so the wait is what is shown.
class _Waiting extends StatelessWidget {
  const _Waiting({required this.until});

  final DateTime until;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onDark = Theme.of(context).brightness == Brightness.dark;
    final text = onDark ? Colors.white : Colors.black;

    final left = until.difference(DateTime.now());
    final hours = left.inHours;
    final minutes = left.inMinutes % 60;
    final duration = left.isNegative
        ? '0dk'
        : (hours > 0 ? '${hours}s ${minutes}dk' : '${minutes}dk');

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: onDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.black.withValues(alpha: 0.04),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.check_circle,
                size: 17,
                color: AppColors.premium,
              ),
              const SizedBox(width: 7),
              Text(
                l10n.dailyRewardsClaimed,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: text,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            l10n.dailyRewardsNext(duration),
            style: TextStyle(
              fontSize: 12,
              color: text.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumOffer extends StatelessWidget {
  const _PremiumOffer({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final onDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: AppColors.premium.withValues(alpha: onDark ? 0.13 : 0.09),
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: () => context.push(AppRoutes.premium),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: AppColors.premium.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.lock_open_outlined,
                size: 18,
                color: AppColors.premium,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: AppColors.premium,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                size: 13,
                color: AppColors.premium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The coins arriving.
///
/// Short, and it says the number. A reward nobody saw land is a reward that
/// did not happen as far as the person is concerned.
class _Celebration extends StatefulWidget {
  const _Celebration({required this.claim, required this.onDone});

  final DailyRewardClaim claim;
  final VoidCallback onDone;

  @override
  State<_Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<_Celebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..forward();

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onDone();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final veil = Curves.easeOut.transform((t / 0.15).clamp(0.0, 1.0));
        final rise = Curves.easeOutBack.transform(
          ((t - 0.08) / 0.4).clamp(0.0, 1.0),
        );
        final fade = t > 0.85 ? 1 - ((t - 0.85) / 0.15) : 1.0;

        return IgnorePointer(
          child: Opacity(
            opacity: fade.clamp(0.0, 1.0),
            child: Container(
              constraints: const BoxConstraints.expand(),
              color: (onDark ? Colors.black : Colors.white).withValues(
                alpha: 0.85 * veil,
              ),
              child: Center(
                child: Transform.scale(
                  scale: 0.8 + 0.2 * rise.clamp(0.0, 1.2),
                  child: Opacity(
                    opacity: rise.clamp(0.0, 1.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.rotate(
                          angle: math.sin(t * math.pi * 3) * 0.12,
                          child: const GiftCoinMark(size: 96),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          l10n.dailyRewardsGot(widget.claim.total),
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: onDark ? Colors.white : Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The same light the premium screen stands in, so the two read as one place.
class _AuroraPainter extends CustomPainter {
  const _AuroraPainter({required this.phase, required this.onDark});

  final double phase;
  final bool onDark;

  @override
  void paint(Canvas canvas, Size size) {
    final blobs = [
      (AppColors.premium, 0.2, 0.05, 0.0),
      (AppColors.premiumGlow, 0.9, 0.42, 0.4),
      (AppColors.premiumDeep, 0.1, 0.8, 0.7),
    ];

    for (final (colour, x, y, drift) in blobs) {
      final angle = (phase + drift) * math.pi * 2;
      final centre = Offset(
        size.width * x + math.cos(angle) * size.width * 0.06,
        size.height * y + math.sin(angle * 1.2) * size.height * 0.03,
      );
      final radius = size.width * 0.68;

      canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              colour.withValues(alpha: onDark ? 0.22 : 0.18),
              colour.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: centre, radius: radius)),
      );
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter old) =>
      old.phase != phase || old.onDark != onDark;
}
