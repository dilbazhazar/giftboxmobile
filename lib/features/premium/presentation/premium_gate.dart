import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/visitors_repository.dart';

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

  static const codes = {friendRequestsDaily, conversationsDaily};

  /// Whether this code is one of the free-plan limits.
  static bool handles(String code) => codes.contains(code);

  /// Shows the sheet for [code]. Returns false if it is not a limit at all,
  /// so the caller can fall back to its own error handling.
  static bool show(BuildContext context, String code) {
    if (!handles(code)) return false;

    final l10n = AppLocalizations.of(context);

    final (title, body) = switch (code) {
      friendRequestsDaily => (
        l10n.limitFriendRequests,
        l10n.limitFriendRequestsBody(10),
      ),
      _ => (
        l10n.limitConversationsDaily,
        l10n.limitConversationsDailyBody(5),
      ),
    };

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => _LimitSheet(title: title, body: body),
    );
    return true;
  }
}

/// What a limit looks like when you hit it.
///
/// The countdown is the part that matters. "You are out" invites the reader to
/// wonder whether it is minutes or days, and a reader who cannot tell assumes
/// the worst; "renews in 4h 12m" is a thing they can decide about. It is read
/// from the server rather than worked out here, because midnight belongs to a
/// time zone the reader may not be in.
class _LimitSheet extends ConsumerStatefulWidget {
  const _LimitSheet({required this.title, required this.body});

  final String title;
  final String body;

  @override
  ConsumerState<_LimitSheet> createState() => _LimitSheetState();
}

class _LimitSheetState extends ConsumerState<_LimitSheet> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Once a minute is enough for a countdown measured in hours, and it keeps
    // the last minute from sitting on "1m" while it expires.
    _tick = Timer.periodic(
      const Duration(seconds: 30),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final allowance = ref.watch(allowanceProvider).valueOrNull;
    final title = widget.title;
    final body = widget.body;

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
            if (allowance != null && !allowance.isPremium) ...[
              const SizedBox(height: AppSpacing.md),
              _Countdown(until: allowance.resetsAt),
            ],
            const SizedBox(height: AppSpacing.xl),
            ...[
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
            ],
          ],
        ),
      ),
    );
  }
}

/// How long until the allowance comes back, in the reader's own units.
class _Countdown extends StatelessWidget {
  const _Countdown({required this.until});

  final DateTime until;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final left = until.difference(DateTime.now());

    // Already past, and the app has not noticed yet. Saying "0m" would be
    // wrong in the direction that makes somebody stop waiting.
    if (left.isNegative) return const SizedBox.shrink();

    final hours = left.inHours;
    final minutes = left.inMinutes % 60;
    final duration = hours > 0 ? '${hours}s ${minutes}dk' : '${minutes}dk';

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.schedule, size: 15, color: palette.mutedText),
        const SizedBox(width: 6),
        Text(
          l10n.limitResetsIn(duration),
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: palette.mutedText,
          ),
        ),
      ],
    );
  }
}
