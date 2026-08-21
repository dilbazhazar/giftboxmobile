import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../messages/data/message_policy_repository.dart';
import '../../messages/domain/message_policy.dart';

String messagePolicyLabel(AppLocalizations l10n, MessagePolicy policy) =>
    switch (policy) {
      MessagePolicy.everyone => l10n.messagePolicyEveryone,
      MessagePolicy.friendsOnly => l10n.messagePolicyFriends,
    };

String messagePolicyDetail(AppLocalizations l10n, MessagePolicy policy) =>
    switch (policy) {
      MessagePolicy.everyone => l10n.messagePolicyEveryoneDetail,
      MessagePolicy.friendsOnly => l10n.messagePolicyFriendsDetail,
    };

/// Who may reach the inbox directly.
///
/// Each option carries its consequence rather than just a label, because
/// "Friends only" alone does not say where everyone else's messages go.
Future<void> showMessagePolicyPicker(BuildContext context) {
  return showAppSheet<void>(
    context: context,
    title: AppLocalizations.of(context).messageRequestsSetting,
    child: Consumer(
      builder: (context, ref, _) {
        final l10n = AppLocalizations.of(context);
        final palette = context.palette;
        final current = ref.watch(messagePolicyProvider);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final policy in MessagePolicy.values)
              _PolicyRow(
                title: messagePolicyLabel(l10n, policy),
                detail: messagePolicyDetail(l10n, policy),
                icon: policy == MessagePolicy.everyone
                    ? Icons.public
                    : Icons.group_outlined,
                selected: current == policy,
                onTap: () async {
                  AppHaptics.selection();
                  try {
                    await ref.read(messagePolicyProvider.notifier).set(policy);
                  } catch (_) {
                    if (!context.mounted) return;
                    AppFeedback.error(context, l10n.errorGeneric);
                  }
                },
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                AppSpacing.lg,
              ),
              child: Text(
                l10n.messagePolicyExplainer,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _PolicyRow extends StatelessWidget {
  const _PolicyRow({
    required this.title,
    required this.detail,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String detail;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: selected
                    ? palette.primary.withValues(alpha: 0.12)
                    : palette.surface2,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(
                icon,
                size: 19,
                color: selected ? palette.primary : palette.mutedText,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? palette.primary : Colors.transparent,
                  border: Border.all(
                    color: selected ? palette.primary : palette.border,
                    width: 1.6,
                  ),
                ),
                child: selected
                    ? Icon(Icons.check, size: 14, color: palette.onPrimary)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
