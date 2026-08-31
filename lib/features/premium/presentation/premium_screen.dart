import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/config/legal_links.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/premium_controller.dart';
import '../data/store_service.dart';
import '../domain/premium_plan.dart';
import 'premium_benefits.dart';
import 'premium_celebration.dart';
import 'premium_plan_cards.dart';
import 'premium_wordmark.dart';

/// The offer, full screen.
///
/// Full screen rather than a sheet because it is asking for money, and a sheet
/// is a thing you dismiss by looking away. Everything else about it is arranged
/// so that dismissing is easy anyway: the close is where a thumb reaches, the
/// page scrolls, and nothing is hidden behind a countdown.
class PremiumScreen extends ConsumerStatefulWidget {
  const PremiumScreen({super.key});

  @override
  ConsumerState<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends ConsumerState<PremiumScreen>
    with TickerProviderStateMixin {
  /// Runs the arrival: the header, then the comparison rows, then the plans.
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  /// Runs forever, very slowly, behind everything. The backdrop is what stops
  /// a page of cards reading as a settings screen.
  late final AnimationController _aurora = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  )..repeat();

  @override
  void dispose() {
    _entrance.dispose();
    _aurora.dispose();
    super.dispose();
  }

  Future<void> _buy() async {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(premiumControllerProvider.notifier);
    AppHaptics.impact();
    try {
      final bought = await controller.purchase();
      if (bought) AppHaptics.success();
    } on AppException catch (e) {
      if (!mounted) return;
      // Closing the sheet never lands here — that is a quiet null. This is
      // the payment going wrong, and "nothing was charged" is the sentence
      // that matters most in it.
      AppFeedback.error(
        context,
        e.code == AppErrorCodes.purchaseOwnedElsewhere
            ? l10n.purchaseOwnedElsewhere
            : l10n.purchaseFailed,
        description: e.code == AppErrorCodes.purchaseOwnedElsewhere
            ? l10n.purchaseOwnedElsewhereBody
            : l10n.purchaseFailedBody,
      );
    } catch (_) {
      if (!mounted) return;
      AppFeedback.error(
        context,
        l10n.purchaseFailed,
        description: l10n.purchaseFailedBody,
      );
    }
  }

  Future<void> _restore() async {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(premiumControllerProvider.notifier);
    try {
      final found = await controller.restore();
      if (!mounted || found) return;
      AppFeedback.info(context, l10n.premiumRestoreNone);
    } on AppException catch (e) {
      if (!mounted) return;
      // "Nothing to restore" would be the wrong sentence here: something was
      // found, and the server declined to hand it over because it belongs to
      // a different account. Saying so is the only way somebody can act on it.
      AppFeedback.error(
        context,
        e.code == AppErrorCodes.purchaseOwnedElsewhere
            ? l10n.purchaseOwnedElsewhere
            : l10n.purchaseFailed,
        description: e.code == AppErrorCodes.purchaseOwnedElsewhere
            ? l10n.purchaseOwnedElsewhereBody
            : l10n.purchaseFailedBody,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(premiumControllerProvider);
    final owned = ref.watch(isPremiumProvider);

    // What the store quotes and what this account already holds. Both are
    // nullable and both nulls mean "carry on with the fallback": prices fall
    // back to the constants, and an unknown current plan simply marks no card.
    final prices = ref.watch(storePricesProvider).valueOrNull;
    final currentPlan = owned
        ? PremiumPlan.byProductId(
            ref.watch(subscriptionStatusProvider).valueOrNull?.productId ?? '',
          )
        : null;

    // A subscriber's buy button sells the *change*, not the subscription.
    // Selecting the plan already owned leaves nothing to sell, and a button
    // that would only ever fail is disabled with its reason as the label.
    final state0 = ref.watch(premiumControllerProvider);
    final samePlan = owned && currentPlan == state0.plan;
    final canBuy = !owned || (currentPlan != null && !samePlan);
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
              child: AnimatedBuilder(
                animation: _entrance,
                builder: (context, _) {
                  final t = _entrance.value;
                  final header = Curves.easeOutCubic.transform(
                    (t / 0.35).clamp(0.0, 1.0),
                  );
                  final table = ((t - 0.2) / 0.6).clamp(0.0, 1.0);
                  final plans = Curves.easeOutCubic.transform(
                    ((t - 0.55) / 0.45).clamp(0.0, 1.0),
                  );

                  return CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: _Header(
                          reveal: header,
                          owned: owned,
                          onClose: () => context.pop(),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.sm,
                          AppSpacing.page,
                          0,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: PremiumBenefits(reveal: table),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.xl,
                          AppSpacing.page,
                          AppSpacing.xxxl,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Opacity(
                            opacity: plans,
                            child: Transform.translate(
                              offset: Offset(0, (1 - plans) * 18),
                              child: Column(
                                children: [
                                  PremiumPlanCards(
                                    selected: state.plan,
                                    enabled: !state.busy,
                                    prices: prices,
                                    currentPlan: currentPlan,
                                    onSelect: ref
                                        .read(
                                          premiumControllerProvider.notifier,
                                        )
                                        .select,
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                  _BuyButton(
                                    label: samePlan
                                        ? l10n.premiumYourPlan
                                        : owned
                                        ? l10n.premiumSwitchPlan
                                        : l10n.premiumCta,
                                    busy: state.busy,
                                    // Buying a different product in the same
                                    // subscription group is Apple's own
                                    // upgrade/downgrade flow — proration,
                                    // effective dates and refunds are theirs,
                                    // the sheet explains all of it, and the
                                    // renewal notification lands on the same
                                    // originalTransactionId we already track.
                                    onPressed: canBuy ? _buy : null,
                                  ),
                                  if (owned) ...[
                                    const SizedBox(height: AppSpacing.sm),
                                    // A subscriber landing back on the
                                    // paywall is looking for the controls,
                                    // not the pitch. This is the way to them.
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        onPressed: () => context.push(
                                          AppRoutes.manageSubscription,
                                        ),
                                        icon: const Icon(
                                          Icons.settings_outlined,
                                          size: 17,
                                        ),
                                        label: Text(l10n.manageSubscription),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.white,
                                          side: const BorderSide(
                                            color: AppColors.premium,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 13,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              AppRadius.pill,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: AppSpacing.md),
                                  _RenewNote(text: l10n.premiumRenewNote),
                                  const SizedBox(height: AppSpacing.lg),
                                  _LegalRow(onRestore: _restore),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            if (state.justPurchased)
              Positioned.fill(
                child: PremiumCelebration(
                  onDone: () {
                    ref
                        .read(premiumControllerProvider.notifier)
                        .celebrationShown();
                  },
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
    required this.reveal,
    required this.owned,
    required this.onClose,
  });

  final double reveal;
  final bool owned;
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
        AppSpacing.lg,
      ),
      child: Column(
        children: [
          // The close is on its own row above the title rather than floating
          // over it: a × on top of a wordmark makes the wordmark look like an
          // error message.
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _CloseButton(onPressed: onClose, label: l10n.premiumClose),
            ],
          ),
          Opacity(
            opacity: reveal,
            child: Transform.translate(
              offset: Offset(0, (1 - reveal) * 20),
              child: Column(
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) => PremiumWordmark(
                      // Scales with the page. On a small phone the wordmark
                      // shrinks rather than the margins collapsing.
                      fontSize: (constraints.maxWidth * 0.115).clamp(
                        28.0,
                        46.0,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.premiumTagline,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                      color: text,
                    ),
                  ),
                  if (owned) ...[
                    const SizedBox(height: AppSpacing.md),
                    _ActiveChip(label: l10n.premiumActive),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed, required this.label});

  final VoidCallback onPressed;
  final String label;

  @override
  Widget build(BuildContext context) {
    final onDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      button: true,
      label: label,
      child: ClipOval(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Material(
            color: onDark
                ? Colors.white.withValues(alpha: 0.09)
                : Colors.black.withValues(alpha: 0.05),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: () {
                AppHaptics.tap();
                onPressed();
              },
              customBorder: const CircleBorder(),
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
        ),
      ),
    );
  }
}

class _ActiveChip extends StatelessWidget {
  const _ActiveChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: AppColors.premium.withValues(alpha: 0.16),
        border: Border.all(color: AppColors.premium.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const PremiumTick(size: 17),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.premium,
            ),
          ),
        ],
      ),
    );
  }
}

class _BuyButton extends StatelessWidget {
  const _BuyButton({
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
                    AppColors.premium.withValues(alpha: 0.4),
                    AppColors.premiumDeep.withValues(alpha: 0.4),
                  ],
          ),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: AppColors.premium.withValues(alpha: 0.35),
                    blurRadius: 24,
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
                        letterSpacing: -0.1,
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

class _RenewNote extends StatelessWidget {
  const _RenewNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final onDark = Theme.of(context).brightness == Brightness.dark;
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 11,
        height: 1.4,
        color: (onDark ? Colors.white : Colors.black).withValues(alpha: 0.52),
      ),
    );
  }
}

/// What both stores require to be reachable from the paywall itself.
///
/// Not buried in settings: Apple rejects a subscription screen that does not
/// carry its terms, its privacy policy and a way to restore, and it rejects it
/// after review rather than at upload.
class _LegalRow extends StatelessWidget {
  const _LegalRow({required this.onRestore});

  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onDark = Theme.of(context).brightness == Brightness.dark;
    final colour = (onDark ? Colors.white : Colors.black).withValues(
      alpha: 0.55,
    );

    Widget link(String label, VoidCallback onTap) => TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: colour,
        ),
      ),
    );

    Widget dot() =>
        Text('·', style: TextStyle(color: colour.withValues(alpha: 0.5)));

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // Live documents at dropgiftbox.com, in the reader's language. The
        // same URLs go into App Store Connect's metadata, so the paywall and
        // the store listing can never point at different terms.
        link(
          l10n.premiumTerms,
          () => LegalLinks.open(
            LegalLinks.terms(Localizations.localeOf(context)),
          ),
        ),
        dot(),
        link(
          l10n.premiumPrivacy,
          () => LegalLinks.open(
            LegalLinks.privacy(Localizations.localeOf(context)),
          ),
        ),
        dot(),
        link(l10n.premiumRestore, onRestore),
      ],
    );
  }
}

/// The light behind the page.
///
/// Three slow blobs, drifting out of phase, blurred past the point of being
/// shapes. It is doing the work a stock photo would do on a web page: giving
/// the eye somewhere to rest that is not a card.
class _AuroraPainter extends CustomPainter {
  const _AuroraPainter({required this.phase, required this.onDark});

  final double phase;
  final bool onDark;

  @override
  void paint(Canvas canvas, Size size) {
    final blobs = [
      (
        colour: AppColors.premium,
        radius: size.width * 0.75,
        centre: Offset(size.width * 0.2, size.height * 0.06),
        drift: 0.0,
      ),
      (
        colour: AppColors.premiumDeep,
        radius: size.width * 0.62,
        centre: Offset(size.width * 0.92, size.height * 0.3),
        drift: 0.33,
      ),
      (
        colour: AppColors.premiumGlow,
        radius: size.width * 0.55,
        centre: Offset(size.width * 0.1, size.height * 0.72),
        drift: 0.66,
      ),
    ];

    for (final blob in blobs) {
      final angle = (phase + blob.drift) * math.pi * 2;
      final wander = Offset(
        math.cos(angle) * size.width * 0.06,
        math.sin(angle * 1.3) * size.height * 0.035,
      );

      canvas.drawCircle(
        blob.centre + wander,
        blob.radius,
        Paint()
          ..shader = ui.Gradient.radial(blob.centre + wander, blob.radius, [
            blob.colour.withValues(alpha: onDark ? 0.28 : 0.22),
            blob.colour.withValues(alpha: 0),
          ]),
      );
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter old) =>
      old.phase != phase || old.onDark != onDark;
}
