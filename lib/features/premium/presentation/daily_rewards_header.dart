import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/giftcoin.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'watch_ad_button.dart';

/// The top of the daily reward screen: what you have, and the two ways to get
/// more of it.
///
/// Its own file because it is the one part of this screen a test can pump on
/// its own. Everything here has to survive a 320-point phone holding a
/// nine-figure balance, and the only way to know that is to build it at every
/// width and look — which needs a widget that does not require a router, a
/// server, or the rest of the screen.

class DailyRewardsHeader extends StatelessWidget {
  const DailyRewardsHeader({
    super.key,
    required this.balance,
    required this.adsRemaining,
    required this.adAmount,
    required this.adResetsAt,
    required this.watchingAd,
    required this.captionReveal,
    required this.onWatchAd,
    required this.onDiagnose,
    required this.onBuyCoins,
  });

  final int balance;
  final int adsRemaining;
  final int adAmount;

  /// Null until the board has arrived; the ad button waits rather than
  /// counting down to a time nobody has been told yet.
  final DateTime? adResetsAt;

  final bool watchingAd;

  /// Drives the caption on the line below. Owned by the screen, because what
  /// makes it open and close — arriving, being tapped, running out — is known
  /// there and nowhere else.
  final Animation<double> captionReveal;

  final VoidCallback onWatchAd;
  final VoidCallback onDiagnose;

  /// A callback rather than a `context.push`, so the header can be built in a
  /// test without a router under it.
  final VoidCallback onBuyCoins;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onDark = Theme.of(context).brightness == Brightness.dark;
    final text = onDark ? Colors.white : Colors.black;

    final caption = adsRemaining <= 0
        ? l10n.watchAdCountdown(
            WatchAdCaption.countdown(
              (adResetsAt ?? DateTime.now()).difference(DateTime.now()),
            ),
          )
        : l10n.watchAdEarn(adAmount);

    return Padding(
      // Tight on the top and the right, because that is where the close
      // button lives and a close button belongs in the corner it is thrown
      // at. The left keeps the page margin for the balance.
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.md,
      ),
      child: Column(
        children: [
          Row(
            children: [
              // The balance sits where money sits in every app that has any:
              // top left, always visible, never explained.
              Flexible(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(8, 5, 12, 5),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    color: onDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.black.withValues(alpha: 0.05),
                  ),
                  child: GiftCoinBalance(amount: balance, color: text),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              // Beside the balance rather than at the bottom of the page: it
              // is the answer to the number next to it.
              _AddCoins(onTap: onBuyCoins),
              if (adResetsAt != null) ...[
                const SizedBox(width: AppSpacing.sm),
                // The other answer to the same number, and the free one. It
                // sits beside the shop because both are ways of arriving at
                // coins, and a person looking at a balance is looking at
                // exactly the place they are decided.
                WatchAdCircle(
                  busy: watchingAd,
                  exhausted: adsRemaining <= 0,
                  onTap: onWatchAd,
                  onLongPress: onDiagnose,
                  semanticLabel: caption,
                ),
              ],
              const Spacer(),
              // Room for the close button, which no longer lives in this row
              // at all: twice adjusted, twice "still not in the corner",
              // because a padded row can only approach a corner. It is now
              // pinned to the screen's own corner by the screen, and this gap
              // only keeps the ad circle from sliding underneath it.
              const SizedBox(width: 44),
            ],
          ),
          const SizedBox(height: 10),
          // The caption, on a line of its own and the width of the screen. It
          // keeps its height whether it is out or not, so nothing below it
          // moves when it opens.
          if (adResetsAt != null)
            WatchAdCaption(
              animation: captionReveal,
              text: caption,
              exhausted: adsRemaining <= 0,
            )
          else
            const SizedBox(height: WatchAdCaption.height),
          const SizedBox(height: 10),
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

/// The frosted close circle. Public because the screen pins it to the
/// corner itself — a padded row can only approach a corner, never reach it.
class GlassCloseButton extends StatelessWidget {
  const GlassCloseButton({super.key, required this.onTap, required this.label});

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
