import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/feedback/app_haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/store_service.dart';
import '../domain/premium_plan.dart';

/// The three periods, as rows rather than columns.
///
/// Three cards side by side is the familiar shape, and it is the wrong one on a
/// phone: the yearly plan's saving is the argument, and side by side there is
/// no room to make it. Rows leave space for the weekly rate under each name,
/// which is the only way three prices in three different units can be compared
/// at a glance.
class PremiumPlanCards extends StatelessWidget {
  const PremiumPlanCards({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.enabled,
    this.prices,
    this.currentPlan,
  });

  final PremiumPlan selected;
  final ValueChanged<PremiumPlan> onSelect;
  final bool enabled;

  /// The store's quotes, when there is a store to quote. Null falls back to
  /// the constants in [PremiumPlan] — the desktop, an emulator, a store
  /// mid-hiccup. Once these exist they win outright, because only the store
  /// knows the buyer's region, currency and tax.
  final Map<String, StorePrice>? prices;

  /// The plan this account is already on, so its card can say so instead of
  /// offering to sell it again.
  final PremiumPlan? currentPlan;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final plan in PremiumPlan.values) ...[
          _PlanRow(
            plan: plan,
            selected: plan == selected,
            enabled: enabled,
            price: prices?[plan.productId],
            weeklyPrice: prices?[PremiumPlan.baseline.productId],
            isCurrent: plan == currentPlan,
            onTap: () {
              AppHaptics.selection();
              onSelect(plan);
            },
          ),
          if (plan != PremiumPlan.values.last)
            const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({
    required this.plan,
    required this.selected,
    required this.enabled,
    required this.onTap,
    required this.price,
    required this.weeklyPrice,
    required this.isCurrent,
  });

  final PremiumPlan plan;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  final StorePrice? price;
  final StorePrice? weeklyPrice;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final onDark = theme.brightness == Brightness.dark;
    final text = onDark ? Colors.white : Colors.black;

    final money = NumberFormat.currency(
      locale: Localizations.localeOf(context).toString(),
      symbol: '₺',
      decimalDigits: 2,
    );

    // Everything priced prefers the store's word. The headline price is the
    // store's own localised string, verbatim; the per-week figure and the
    // saving are arithmetic the store cannot do, so they are recomputed from
    // its raw numbers — a saving computed from our constants against the
    // store's prices would be comparing two different worlds.
    final headline = price?.display ?? money.format(plan.price);

    final perWeekRaw = price != null ? price!.raw / plan.weeks : null;
    final perWeek = perWeekRaw != null
        ? NumberFormat.simpleCurrency(
            locale: Localizations.localeOf(context).toString(),
            decimalDigits: 2,
          ).format(perWeekRaw)
        : money.format(plan.pricePerWeek);

    final savingPercent =
        price != null && weeklyPrice != null && plan != PremiumPlan.baseline
        ? ((1 - price!.raw / (weeklyPrice!.raw * plan.weeks)) * 100).round()
        : plan.savingPercent;

    final name = switch (plan) {
      PremiumPlan.weekly => l10n.premiumPlanWeekly,
      PremiumPlan.monthly => l10n.premiumPlanMonthly,
      PremiumPlan.yearly => l10n.premiumPlanYearly,
    };

    return Semantics(
      selected: selected,
      button: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          color: selected
              ? AppColors.premium.withValues(alpha: onDark ? 0.13 : 0.09)
              : (onDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.white.withValues(alpha: 0.7)),
          border: Border.all(
            // The frame is the whole answer to "which one am I buying". It is
            // two pixels rather than one so it survives being looked at on a
            // bright screen outdoors.
            color: selected
                ? AppColors.premium
                : (onDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.07)),
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.premium.withValues(alpha: 0.22),
                    blurRadius: 18,
                    spreadRadius: -4,
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  _Radio(selected: selected),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: text,
                                ),
                              ),
                            ),
                            // "Yours" beats "popular": a card cannot
                            // honestly advertise itself to its own owner.
                            if (isCurrent) ...[
                              const SizedBox(width: AppSpacing.sm),
                              _Ribbon(label: l10n.premiumCurrentPlan),
                            ] else if (plan == PremiumPlan.popular) ...[
                              const SizedBox(width: AppSpacing.sm),
                              _Ribbon(label: l10n.premiumPopular),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          l10n.premiumPerWeek(perWeek),
                          style: TextStyle(
                            fontSize: 12,
                            color: text.withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        headline,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: selected ? AppColors.premium : text,
                        ),
                      ),
                      if (savingPercent > 0) ...[
                        const SizedBox(height: 3),
                        _SavingChip(percent: savingPercent),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final onDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? AppColors.premium : Colors.transparent,
        border: Border.all(
          color: selected
              ? AppColors.premium
              : (onDark
                    ? Colors.white.withValues(alpha: 0.28)
                    : Colors.black.withValues(alpha: 0.22)),
          width: 2,
        ),
      ),
      child: selected
          ? const Icon(Icons.check, size: 14, color: Colors.white)
          : null,
    );
  }
}

class _Ribbon extends StatelessWidget {
  const _Ribbon({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        gradient: const LinearGradient(
          colors: [AppColors.premium, AppColors.premiumDeep],
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _SavingChip extends StatelessWidget {
  const _SavingChip({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onDark = Theme.of(context).brightness == Brightness.dark;

    // Green, not purple. The saving is a different claim from the brand and
    // wants to be read as one — money back rather than more features.
    final green = onDark
        ? AppColors.darkSuccess
        : AppColors.lightSuccess;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: green.withValues(alpha: onDark ? 0.2 : 0.14),
      ),
      child: Text(
        l10n.premiumSave(percent),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: green,
        ),
      ),
    );
  }
}
