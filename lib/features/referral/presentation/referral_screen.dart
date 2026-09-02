import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/config/legal_links.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/giftcoin.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/referral_repository.dart';

/// Bring a friend, and both of you are paid.
///
/// The shape is the one every Turkish user already knows from delivery apps:
/// a warm cluster at the top, one large number, a progress card with five
/// slots, and the code at the bottom under a share button. Familiar on
/// purpose — the screen's job is to be understood in two seconds, and a
/// layout people have seen before is understood before it is read.
///
/// Every number on it comes from the server. The amounts are a campaign knob
/// turned with an UPDATE in the database; nothing here would survive being a
/// constant.
class ReferralScreen extends ConsumerWidget {
  const ReferralScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(referralMineProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.referralTitle)),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(referralMineProvider),
            child: Text(l10n.retry),
          ),
        ),
        data: (mine) => _Body(mine: mine),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.mine});

  final ReferralMine mine;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.lg,
        AppSpacing.page,
        AppSpacing.xxxl,
      ),
      children: [
        const _Cluster(),
        const SizedBox(height: AppSpacing.xl),

        // The headline is arithmetic, not copy: reward × uses, computed from
        // the same numbers the server will actually pay.
        Text(
          l10n.referralHeadline(mine.config.referrerTotal),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: TextButton(
            onPressed: () => _explain(context),
            child: Text(
              l10n.referralHow,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        _Progress(mine: mine),
        const SizedBox(height: AppSpacing.xl),

        // The same notice the registration screen carries, because this page
        // is the other end of the same campaign.
        _LegalLine(),
        const SizedBox(height: AppSpacing.xxl),

        FilledButton(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            backgroundColor: AppColors.premium,
          ),
          onPressed: () => _share(context, l10n),
          child: Text(
            l10n.referralShare,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // The code itself, tappable, with the copy that proves it happened.
        Center(
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: () async {
              AppHaptics.tap();
              await Clipboard.setData(ClipboardData(text: mine.code));
              if (context.mounted) {
                AppFeedback.success(context, l10n.referralCopied);
              }
            },
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    mine.code,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                      color: AppColors.premium,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(Icons.copy_rounded, size: 18, color: palette.mutedText),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _share(BuildContext context, AppLocalizations l10n) {
    AppHaptics.selection();
    // The invite link is the same one the QR encodes: a page that hands off
    // to the app or offers the download, so the message works whatever the
    // reader has installed.
    SharePlus.instance.share(
      ShareParams(
        text: l10n.referralShareText(
          mine.config.inviteeReward,
          mine.code,
          'https://dropgiftbox.com/u/${mine.code}',
        ),
      ),
    );
  }

  void _explain(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.referralHow,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final (index, step) in [
              l10n.referralStepShare,
              l10n.referralStepEnter(mine.config.inviteeReward),
              l10n.referralStepEarn(
                mine.config.referrerReward,
                mine.config.maxUses,
              ),
            ].indexed) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: AppColors.premium.withValues(alpha: 0.15),
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.premium,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      step,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ],
        ),
      ),
    );
  }
}

/// The warm pile of circles at the top.
///
/// The delivery apps put stock faces here. Ours holds the logo and two coin
/// marks instead: the faces would either be strangers pretending to be
/// friends or licensing questions pretending to be decoration, and the brand
/// mark says "GiftBox invites you" more honestly than either.
class _Cluster extends StatelessWidget {
  const _Cluster();

  @override
  Widget build(BuildContext context) {
    final onDark = Theme.of(context).brightness == Brightness.dark;

    Widget circle(double size, Color tint, Widget child) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tint,
        border: Border.all(
          color: onDark ? Colors.white12 : Colors.white,
          width: 3,
        ),
      ),
      child: Center(child: child),
    );

    return SizedBox(
      height: 110,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 0,
            right: 90,
            child: Center(
              child: circle(
                72,
                AppColors.premium.withValues(alpha: onDark ? 0.18 : 0.10),
                const GiftCoinMark(size: 34),
              ),
            ),
          ),
          Positioned(
            left: 90,
            right: 0,
            child: Center(
              child: circle(
                72,
                AppColors.premium.withValues(alpha: onDark ? 0.18 : 0.10),
                const GiftCoinMark(size: 34),
              ),
            ),
          ),
          circle(
            100,
            AppColors.premium.withValues(alpha: onDark ? 0.30 : 0.16),
            // The gift, which is the brand: there is no logo asset in the
            // bundle beyond the launcher icon, and a launcher icon stretched
            // into a page is how apps look unfinished.
            const Icon(
              Icons.card_giftcard_rounded,
              size: 48,
              color: AppColors.premium,
            ),
          ),
        ],
      ),
    );
  }
}

/// "2 kişi katıldı, 3 hakkın kaldı" and the five slots.
///
/// The slots fill with the real faces of the people who came — which is
/// better than the template this borrows from, where they fill with grey
/// icons. Somebody you brought is somebody you know; show them.
class _Progress extends StatelessWidget {
  const _Progress({required this.mine});

  final ReferralMine mine;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: palette.surface2,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.card_giftcard_rounded,
                  size: 20, color: AppColors.premium),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: l10n.referralUsed(mine.used)),
                      const TextSpan(text: ', '),
                      TextSpan(
                        text: l10n.referralRemaining(mine.remaining),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var slot = 0; slot < mine.config.maxUses; slot++)
                if (slot < mine.invitees.length)
                  UserAvatar(
                    media: mine.invitees[slot].avatar,
                    fallbackLabel: mine.invitees[slot].displayName,
                    size: 44,
                  )
                else
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.surface,
                    ),
                    child: Icon(
                      Icons.person_rounded,
                      size: 22,
                      color: palette.mutedText.withValues(alpha: 0.4),
                    ),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The two documents the campaign stands on, tappable inside the sentence.
class _LegalLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context);

    TextSpan link(String text, Uri uri) => TextSpan(
      text: text,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        decoration: TextDecoration.underline,
      ),
      recognizer: (TapGestureRecognizer()..onTap = () => LegalLinks.open(uri)),
    );

    return Text.rich(
      TextSpan(
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: palette.mutedText),
        children: [
          link(l10n.kvkkNotice, LegalLinks.kvkk(locale)),
          TextSpan(text: ' ${l10n.referralLegalJoin} '),
          link(l10n.termsOfUse, LegalLinks.terms(locale)),
          TextSpan(text: ' ${l10n.referralLegalTail}'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
