import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../l10n/gen/app_localizations.dart';

/// The way out of a locked list.
///
/// One widget rather than a banner written twice, because it appears in two
/// places that must make the same promise: the profile visitors and the people
/// who opened a Giftbox are the same purchase, and a reader who is told two
/// different things about it learns not to trust either.
class PremiumGate extends StatelessWidget {
  const PremiumGate({super.key, required this.label, this.dense = false});

  /// What is behind the wall, in the reader's own words.
  final String label;

  /// Sits inside a list rather than under one.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final onDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 0 : AppSpacing.page,
        vertical: dense ? AppSpacing.sm : AppSpacing.lg,
      ),
      child: Material(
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
                  Icons.lock_outline,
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
                const SizedBox(width: AppSpacing.sm),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 13,
                  color: AppColors.premium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What to say when a free account runs into one of its limits.
///
/// Shared rather than written into each screen, because the same three limits
/// are hit from the friends list, the inbox and a chat, and a reader who is
/// told "you are out of requests" in one place and something else in another
/// has to work out whether they are the same thing.
class LimitNotice {
  const LimitNotice._();

  static const friendRequestsDaily = 'FRIEND_REQUEST_DAILY_LIMIT';
  static const conversationsDaily = 'CONVERSATION_DAILY_LIMIT';
  static const conversationsFull = 'CONVERSATIONS_FULL';
  static const recipientFull = 'RECIPIENT_CONVERSATIONS_FULL';

  static const codes = {
    friendRequestsDaily,
    conversationsDaily,
    conversationsFull,
    recipientFull,
  };

  /// Whether this code is one of the free-plan limits.
  static bool handles(String code) => codes.contains(code);

  /// Shows the sheet for [code]. Returns false if it is not a limit at all,
  /// so the caller can fall back to its own error handling.
  static bool show(BuildContext context, String code) {
    if (!handles(code)) return false;

    final l10n = AppLocalizations.of(context);

    final (title, body, offersPremium) = switch (code) {
      friendRequestsDaily => (
        l10n.limitFriendRequests,
        l10n.limitFriendRequestsBody(10),
        true,
      ),
      conversationsDaily => (
        l10n.limitConversationsDaily,
        l10n.limitConversationsDailyBody(5),
        true,
      ),
      conversationsFull => (
        l10n.limitConversationsFull,
        l10n.limitConversationsFullBody(3),
        true,
      ),
      // Not the reader's limit and not something premium fixes for them —
      // offering an upgrade here would be selling a solution to somebody
      // else's problem.
      _ => (l10n.limitRecipientFull, l10n.limitRecipientFullBody, false),
    };

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => _LimitSheet(
        title: title,
        body: body,
        offersPremium: offersPremium,
      ),
    );
    return true;
  }
}

class _LimitSheet extends StatelessWidget {
  const _LimitSheet({
    required this.title,
    required this.body,
    required this.offersPremium,
  });

  final String title;
  final String body;
  final bool offersPremium;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              body,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.textTheme.bodySmall?.color,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (offersPremium) ...[
              FilledButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push(AppRoutes.premium);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.premium,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                ),
                child: Text(l10n.goPremium),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.later),
              ),
            ] else
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                child: Text(l10n.premiumClose),
              ),
          ],
        ),
      ),
    );
  }
}
