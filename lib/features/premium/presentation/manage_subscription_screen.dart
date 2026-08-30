import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/responsive.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/premium_controller.dart';
import '../data/store_service.dart';
import '../domain/premium_plan.dart';

/// Where a subscriber sees what they have and reaches the controls for it.
///
/// The screen shows and the store manages, and the split is not laziness —
/// it is the rule. Apple ties the subscription to the Apple ID, not to the
/// Giftbox account: cancelling, changing plan and fixing a card all happen in
/// a sheet only Apple can draw. An in-app "cancel" button would be a button
/// we cannot honour. So this screen answers the questions — which plan, until
/// when, renewing or not — and the one button hands over to the page that can
/// act. TestFlight included: sandbox subscriptions appear here like real
/// ones, labelled so a tester knows which world they are in.
class ManageSubscriptionScreen extends ConsumerWidget {
  const ManageSubscriptionScreen({super.key});

  /// The store's own manage-subscriptions page, per platform.
  ///
  /// Apple's URL serves production and sandbox alike — the device's signed-in
  /// store account decides what it shows. Play's is a different address
  /// entirely, and pointing an Android user at Apple's would be sending them
  /// somewhere they cannot cancel: a working cancellation path is something
  /// both stores require, not a nicety.
  static Uri get _manageUri => Platform.isAndroid
      ? Uri.parse('https://play.google.com/store/account/subscriptions')
      : Uri.parse('https://apps.apple.com/account/subscriptions');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final status = ref.watch(subscriptionStatusProvider);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: Text(l10n.manageSubscriptionTitle),
        titleTextStyle: Theme.of(context).textTheme.titleLarge,
      ),
      body: PageWidth(
        child: RefreshIndicator(
          color: palette.primary,
          onRefresh: () async {
            ref.invalidate(subscriptionStatusProvider);
            await ref.read(subscriptionStatusProvider.future);
          },
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.page),
            children: [
              status.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, __) => _Error(
                  onRetry: () => ref.invalidate(subscriptionStatusProvider),
                ),
                data: (sub) => sub.productId == null
                    ? const _None()
                    : _Current(status: sub),
              ),

              const SizedBox(height: AppSpacing.xl),

              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    AppHaptics.selection();
                    launchUrl(_manageUri, mode: LaunchMode.externalApplication);
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: Text(l10n.subscriptionManageInStore),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.premium,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Why the button leaves the app, said before anybody wonders.
              // A manage screen that silently bounces people to a browser
              // reads as broken; one that says Apple holds the contract reads
              // as what it is.
              Text(
                l10n.subscriptionManageNote,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: palette.mutedText,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: AppSpacing.xl),

              Center(
                child: TextButton(
                  onPressed: () async {
                    AppHaptics.tap();
                    final messenger = l10n;
                    final found = await ref
                        .read(premiumControllerProvider.notifier)
                        .restore();
                    if (!context.mounted) return;
                    ref.invalidate(subscriptionStatusProvider);
                    AppFeedback.info(
                      context,
                      found ? messenger.restoreDone : messenger.restoreNothing,
                    );
                  },
                  child: Text(
                    l10n.restorePurchases,
                    style: TextStyle(color: palette.mutedText),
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

/// The subscription, as a card.
class _Current extends StatelessWidget {
  const _Current({required this.status});

  final SubscriptionStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    final plan = PremiumPlan.byProductId(status.productId!);
    final planName = switch (plan) {
      PremiumPlan.weekly => l10n.subscriptionPlanWeekly,
      PremiumPlan.yearly => l10n.subscriptionPlanYearly,
      _ => l10n.subscriptionPlanMonthly,
    };

    final locale = Localizations.localeOf(context).toString();
    final date = status.expiresAt == null
        ? null
        : DateFormat.yMMMMd(locale).format(status.expiresAt!.toLocal());

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        color: palette.surface,
        border: Border.all(
          color: status.isPremium ? AppColors.premium : palette.border,
          width: status.isPremium ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.premium.withValues(alpha: 0.12),
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: AppColors.premium,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  planName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          if (date != null)
            _Line(
              icon: Icons.event_repeat_rounded,
              // The same date is a promise or a deadline depending on
              // whether the renewal is coming. Saying which is the whole
              // reason the line exists.
              text: status.autoRenews
                  ? l10n.subscriptionRenews(date)
                  : l10n.subscriptionEnds(date),
            ),
          _Line(
            icon: status.autoRenews
                ? Icons.autorenew_rounded
                : Icons.pause_circle_outline_rounded,
            text: status.autoRenews
                ? l10n.subscriptionAutoRenewOn
                : l10n.subscriptionAutoRenewOff,
          ),
          if (status.environment == 'Sandbox')
            _Line(icon: Icons.science_outlined, text: l10n.subscriptionSandbox),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, size: 17, color: palette.mutedText),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13.5, color: palette.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _None extends StatelessWidget {
  const _None();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        color: palette.surface,
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          Icon(
            Icons.workspace_premium_outlined,
            size: 40,
            color: palette.mutedText,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.subscriptionNone,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.subscriptionNoneBody,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: palette.mutedText),
          ),
        ],
      ),
    );
  }
}

class _Error extends StatelessWidget {
  const _Error({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          Text(l10n.errorGeneric, style: TextStyle(color: palette.mutedText)),
          TextButton(onPressed: onRetry, child: Text(l10n.retry)),
        ],
      ),
    );
  }
}
