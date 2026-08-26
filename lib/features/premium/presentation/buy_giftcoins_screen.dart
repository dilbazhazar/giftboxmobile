import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/config/legal_links.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/giftcoin.dart';
import '../../../core/widgets/tracing_border.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/store_service.dart';
import '../data/visitors_repository.dart';
import '../domain/coin_pack.dart';

/// The shop.
///
/// Four bags and a balance, and the balance is at the top because it is the
/// question somebody arrives with. Everything below it is one decision made
/// once — these are consumables, not a subscription, and the page says so in
/// words rather than leaving it to be inferred from the absence of the word
/// "monthly".
class BuyGiftCoinsScreen extends ConsumerStatefulWidget {
  const BuyGiftCoinsScreen({super.key});

  @override
  ConsumerState<BuyGiftCoinsScreen> createState() => _BuyGiftCoinsScreenState();
}

class _BuyGiftCoinsScreenState extends ConsumerState<BuyGiftCoinsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _aurora = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 22),
  )..repeat();

  CoinPack? _busy;

  @override
  void initState() {
    super.initState();
    // Arrived to spend, so the balance is asked for rather than remembered.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.invalidate(dailyRewardsProvider);
    });
  }

  @override
  void dispose() {
    _aurora.dispose();
    super.dispose();
  }

  Future<void> _buy(CoinPack pack) async {
    if (_busy != null) return;
    AppHaptics.impact();
    setState(() => _busy = pack);
    final l10n = AppLocalizations.of(context);

    // Where no store can exist — the desktop, a bare emulator — the shop
    // stays closed rather than pretending. The coins are credited on the
    // server, never here, because a client that can add to its own balance
    // is a client that will.
    final hasStore = await ref
        .read(storeAvailableProvider.future)
        .catchError((_) => false);
    if (!hasStore) {
      if (!mounted) return;
      setState(() => _busy = null);
      AppFeedback.info(
        context,
        l10n.purchaseSoon,
        description: l10n.purchaseSoonBody,
      );
      return;
    }

    try {
      final outcome = await ref
          .read(storeServiceProvider)
          .buy(pack.productId, consumable: true);
      if (!mounted) return;
      setState(() => _busy = null);

      // Null is the sheet being closed. Zero credited on success is a
      // transaction the ledger had already paid — routine after a restore.
      if (outcome != null && outcome.coinsCredited > 0) {
        AppHaptics.success();
        AppFeedback.success(context, l10n.coinsCredited(outcome.coinsCredited));
      }
      ref.invalidate(dailyRewardsProvider);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = null);
      AppFeedback.error(
        context,
        l10n.purchaseFailed,
        description: l10n.purchaseFailedBody,
      );
    }
  }

  Future<void> _restore() async {
    AppHaptics.tap();
    final l10n = AppLocalizations.of(context);

    final hasStore = await ref
        .read(storeAvailableProvider.future)
        .catchError((_) => false);
    if (!hasStore) {
      if (!mounted) return;
      AppFeedback.info(context, l10n.purchaseSoon);
      return;
    }

    final found = await ref.read(storeServiceProvider).restore();
    if (!mounted) return;
    ref.invalidate(dailyRewardsProvider);
    AppFeedback.info(
      context,
      found > 0 ? l10n.restoreDone : l10n.restoreNothing,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onDark = Theme.of(context).brightness == Brightness.dark;
    final balance = ref.watch(dailyRewardsProvider).valueOrNull?.balance ?? 0;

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
                    painter: _GoldGlow(phase: _aurora.value, onDark: onDark),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  _Header(balance: balance, onClose: () => context.pop()),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.page,
                        0,
                        AppSpacing.page,
                        AppSpacing.xxxl,
                      ),
                      children: [
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          crossAxisSpacing: AppSpacing.md,
                          mainAxisSpacing: AppSpacing.md,
                          childAspectRatio: 0.82,
                          children: [
                            for (final pack in CoinPack.values)
                              _PackTile(
                                pack: pack,
                                busy: _busy == pack,
                                enabled: _busy == null,
                                onTap: () => _buy(pack),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        _Note(text: l10n.giftCoinProductNote),
                        const SizedBox(height: AppSpacing.lg),
                        _LegalRow(onRestore: _restore),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.balance, required this.onClose});

  final int balance;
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
          Row(
            children: [
              const Spacer(),
              _GlassClose(onTap: onClose, label: l10n.premiumClose),
            ],
          ),
          // The balance, big, with its mark beside it. This is what somebody
          // came to change, so it is the largest thing on the page.
          GiftCoinBalance(amount: balance, size: 42, fontSize: 34, color: text),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.buyGiftCoinsSubtitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: text.withValues(alpha: 0.55)),
          ),
        ],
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

class _PackTile extends ConsumerWidget {
  const _PackTile({
    required this.pack,
    required this.busy,
    required this.enabled,
    required this.onTap,
  });

  final CoinPack pack;
  final bool busy;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onDark = Theme.of(context).brightness == Brightness.dark;
    final text = onDark ? Colors.white : Colors.black;

    final money = NumberFormat.currency(
      locale: Localizations.localeOf(context).toString(),
      symbol: '₺',
      decimalDigits: 2,
    );

    // The store's own localised string when there is a store: only it knows
    // the buyer's region, currency and tax. The constant underneath is the
    // fallback for the desktop and the emulator.
    final storePrice = ref
        .watch(storePricesProvider)
        .valueOrNull?[pack.productId];

    final tile = Material(
      color: onDark
          ? Colors.white.withValues(alpha: 0.05)
          : Colors.white.withValues(alpha: 0.8),
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: onDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.06),
            ),
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Image.asset(pack.asset, fit: BoxFit.contain),
                    if (pack.hasValueBadge)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: _ValueBadge(percent: pack.valuePercent),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                formatGiftCoins(context, pack.coins),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: text,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              // The price is the button. A tile with a separate "buy" under it
              // makes the reader choose twice.
              Container(
                width: double.infinity,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  gradient: const LinearGradient(
                    colors: [AppColors.premium, AppColors.premiumDeep],
                  ),
                ),
                child: busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : Text(
                        storePrice?.display ?? money.format(pack.price),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!pack.isPopular) return tile;

    // Drawn rather than outlined. A static frame says "this one is different";
    // one still being drawn says the same thing and keeps saying it, so the
    // eye comes back to it without being asked.
    //
    // In the app's own colour rather than the page's — on a purple page the
    // recommendation has to be something other than more purple.
    return TracingBorder(
      colour: context.palette.primary,
      label: AppLocalizations.of(context).popular,
      child: tile,
    );
  }
}

class _ValueBadge extends StatelessWidget {
  const _ValueBadge({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final onDark = Theme.of(context).brightness == Brightness.dark;
    final green = onDark ? AppColors.darkSuccess : AppColors.lightSuccess;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: green.withValues(alpha: onDark ? 0.25 : 0.16),
      ),
      child: Text(
        '+%$percent',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: green,
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final onDark = Theme.of(context).brightness == Brightness.dark;
    final colour = (onDark ? Colors.white : Colors.black).withValues(
      alpha: 0.5,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, size: 15, color: colour),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 11.5, height: 1.4, color: colour),
          ),
        ),
      ],
    );
  }
}

/// What both stores require to be reachable from a page that takes money.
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

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        link(
          l10n.premiumTerms,
          () => LegalLinks.open(
            LegalLinks.terms(Localizations.localeOf(context)),
          ),
        ),
        Text('·', style: TextStyle(color: colour.withValues(alpha: 0.5))),
        link(
          l10n.premiumPrivacy,
          () => LegalLinks.open(
            LegalLinks.privacy(Localizations.localeOf(context)),
          ),
        ),
        Text('·', style: TextStyle(color: colour.withValues(alpha: 0.5))),
        link(l10n.restorePurchases, onRestore),
      ],
    );
  }
}

/// The same light the run and the subscription stand in. Coins, the run and
/// premium are one economy, and giving the shop its own colour made it read as
/// a different product.
class _GoldGlow extends CustomPainter {
  const _GoldGlow({required this.phase, required this.onDark});

  final double phase;
  final bool onDark;

  @override
  void paint(Canvas canvas, Size size) {
    const blobs = [
      (AppColors.premium, 0.15, 0.08, 0.0),
      (AppColors.premiumGlow, 0.9, 0.35, 0.45),
      (AppColors.premiumDeep, 0.35, 0.85, 0.75),
    ];

    for (final (colour, x, y, drift) in blobs) {
      final angle = (phase + drift) * math.pi * 2;
      final centre = Offset(
        size.width * x + math.cos(angle) * size.width * 0.05,
        size.height * y + math.sin(angle * 1.3) * size.height * 0.03,
      );
      final radius = size.width * 0.7;

      canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              colour.withValues(alpha: onDark ? 0.2 : 0.16),
              colour.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: centre, radius: radius)),
      );
    }
  }

  @override
  bool shouldRepaint(_GoldGlow old) =>
      old.phase != phase || old.onDark != onDark;
}
