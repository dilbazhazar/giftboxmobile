import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/giftcoin.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/premium_plan.dart';

/// What premium is, told as a comparison rather than as a list.
///
/// A list of good things reads as advertising. The same things beside what you
/// have today read as an answer to "what changes", which is the question
/// somebody standing on this screen is actually asking.
///
/// The free column is deliberately not empty dashes all the way down: two of
/// these five already work without paying, and pretending otherwise is the kind
/// of overreach a reader notices and stops trusting the rest of the page for.
class PremiumBenefits extends StatelessWidget {
  const PremiumBenefits({super.key, required this.reveal});

  /// 0–1. Rows arrive in sequence as this runs, so the eye is walked down the
  /// comparison instead of being handed all of it at once.
  final double reveal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final onDark = theme.brightness == Brightness.dark;

    final rows = <_BenefitRow>[
      _BenefitRow(
        icon: const Icon(Icons.public, size: 22),
        title: l10n.premiumBenefitRadius(PremiumBenefit.radiusKm),
        body: l10n.premiumBenefitRadiusBody,
        free: l10n.premiumValueFreeRadius,
        premium: l10n.premiumValuePremiumRadius(PremiumBenefit.radiusKm),
      ),
      _BenefitRow(
        // The same mark the badge itself uses, so the row and the thing it
        // describes are recognisably one thing.
        icon: const PremiumTick(size: 24),
        title: l10n.premiumBenefitBadge,
        body: l10n.premiumBenefitBadgeBody,
        free: l10n.premiumValueNone,
        premiumIsTick: true,
      ),
      _BenefitRow(
        icon: const Icon(Icons.all_inclusive, size: 22),
        title: l10n.premiumBenefitUnlimited,
        body: l10n.premiumBenefitUnlimitedBody,
        free: l10n.premiumValueLimited,
        premium: l10n.premiumValueUnlimited,
      ),
      _BenefitRow(
        icon: const GiftCoinMark(size: 24),
        title: l10n.premiumBenefitCoins,
        body: l10n.premiumBenefitCoinsBody,
        free: l10n.premiumValueSingle,
        premium: '${PremiumBenefit.rewardMultiplier}×',
      ),
      _BenefitRow(
        icon: const Icon(Icons.visibility_outlined, size: 22),
        title: l10n.premiumBenefitVisitors,
        body: l10n.premiumBenefitVisitorsBody,
        free: l10n.premiumValueNone,
        premiumIsTick: true,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl + 4),
        color: onDark
            ? Colors.white.withValues(alpha: 0.045)
            : Colors.white.withValues(alpha: 0.72),
        border: Border.all(
          color: onDark
              ? Colors.white.withValues(alpha: 0.09)
              : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        children: [
          _Header(onDark: onDark),
          for (var i = 0; i < rows.length; i++)
            _Staggered(
              // Each row waits a little longer than the one above it, and all
              // of them are done well inside the first second.
              t: _slice(reveal, i, rows.length),
              child: Column(
                children: [
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: onDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.black.withValues(alpha: 0.05),
                  ),
                  rows[i],
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// The slice of [reveal] belonging to row [i], stretched back to 0–1.
  ///
  /// Overlapping on purpose — each row starts before the one above finishes,
  /// which reads as a single movement rather than five.
  static double _slice(double reveal, int i, int count) {
    const overlap = 0.45;
    final step = (1 - overlap) / count;
    final start = i * step;
    final value = (reveal - start) / (step + overlap * step * count);
    return value.clamp(0.0, 1.0);
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onDark});

  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final muted = onDark
        ? Colors.white.withValues(alpha: 0.5)
        : Colors.black.withValues(alpha: 0.45);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          const Spacer(),
          SizedBox(
            width: _BenefitRow.columnWidth,
            child: Text(
              l10n.premiumFree,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
                color: muted,
              ),
            ),
          ),
          SizedBox(
            width: _BenefitRow.columnWidth,
            child: Text(
              l10n.premium,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: AppColors.premium,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.body,
    required this.free,
    this.premium,
    this.premiumIsTick = false,
  });

  static const columnWidth = 56.0;

  final Widget icon;
  final String title;
  final String body;
  final String free;
  final String? premium;
  final bool premiumIsTick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onDark = theme.brightness == Brightness.dark;
    final text = onDark ? Colors.white : Colors.black;
    final muted = text.withValues(alpha: 0.5);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // The icon carries the purple, not the whole row. Five purple rows
          // would leave nothing for the column that is meant to stand out.
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.premium.withValues(alpha: onDark ? 0.16 : 0.12),
            ),
            child: IconTheme.merge(
              data: const IconThemeData(color: AppColors.premium),
              child: icon,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(fontSize: 11.5, height: 1.3, color: muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(
            width: columnWidth,
            child: Text(
              free,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: muted,
              ),
            ),
          ),
          SizedBox(
            width: columnWidth,
            child: premiumIsTick
                ? const Icon(
                    Icons.check_circle,
                    size: 20,
                    color: AppColors.premium,
                  )
                : Text(
                    premium!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.premium,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Fade and lift, driven by a value rather than its own controller.
///
/// One controller runs the whole page; giving each row its own would mean five
/// tickers doing the same 400ms and no way to keep them in step.
class _Staggered extends StatelessWidget {
  const _Staggered({required this.t, required this.child});

  final double t;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final eased = Curves.easeOutCubic.transform(t);
    return Opacity(
      opacity: eased,
      child: Transform.translate(
        offset: Offset(0, (1 - eased) * 14),
        child: child,
      ),
    );
  }
}
