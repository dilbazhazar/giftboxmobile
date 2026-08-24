import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/report_repository.dart';

/// Asks why, then files the report.
///
/// A reason picker rather than a yes/no confirmation: the reason is the only
/// part of a report that makes it actionable, and asking for it costs the
/// reporter one tap. Returns true once the report is on the server, so the
/// caller can take the content off the screen.
Future<bool> showReportSheet(
  BuildContext context,
  WidgetRef ref, {
  required ReportTarget target,
  required String targetId,
  required String title,
}) async {
  final reason = await showAppSheet<ReportReason>(
    context: context,
    title: title,
    child: const _ReasonList(),
  );
  if (reason == null || !context.mounted) return false;

  final l10n = AppLocalizations.of(context);
  try {
    await ref.read(reportRepositoryProvider).submit(
      target: target,
      targetId: targetId,
      reason: reason,
    );
    if (!context.mounted) return true;
    AppFeedback.success(
      context,
      l10n.reportSent,
      description: l10n.reportSentBody,
    );
    return true;
  } on AppException catch (e) {
    if (!context.mounted) return false;
    // Reporting your own content is the one refusal worth naming; everything
    // else is a network problem the user can only retry.
    AppFeedback.error(
      context,
      e.code == 'REPORT_SELF' ? l10n.reportSelf : l10n.errorGeneric,
    );
    return false;
  } catch (_) {
    if (!context.mounted) return false;
    AppFeedback.error(context, l10n.errorGeneric);
    return false;
  }
}

class _ReasonList extends StatelessWidget {
  const _ReasonList();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    // Ordered by how often each is the real answer, so the common case is at
    // the top and nobody scrolls to report harassment.
    final reasons = <(ReportReason, String, IconData)>[
      (ReportReason.spam, l10n.reportReasonSpam, Icons.block_outlined),
      (ReportReason.nudity, l10n.reportReasonNudity, Icons.visibility_off_outlined),
      (ReportReason.harassment, l10n.reportReasonHarassment, Icons.report_outlined),
      (ReportReason.hate, l10n.reportReasonHate, Icons.gavel_outlined),
      (ReportReason.violence, l10n.reportReasonViolence, Icons.warning_amber_outlined),
      (ReportReason.selfHarm, l10n.reportReasonSelfHarm, Icons.favorite_outline),
      (ReportReason.illegal, l10n.reportReasonIllegal, Icons.policy_outlined),
      (
        ReportReason.misleadingGender,
        l10n.reportReasonMisleadingGender,
        Icons.wrong_location_outlined,
      ),
      (
        ReportReason.copyright,
        l10n.reportReasonCopyright,
        Icons.copyright_outlined,
      ),
      (ReportReason.other, l10n.reportReasonOther, Icons.more_horiz),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.md,
          ),
          child: Text(
            l10n.reportReasonPrompt,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
          ),
        ),
        for (final (reason, label, icon) in reasons)
          InkWell(
            onTap: () => Navigator.pop(context, reason),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Icon(icon, size: 20, color: palette.mutedText),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
