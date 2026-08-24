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
    // Free to take the height its list needs. Without it the sheet is capped
    // at half the screen and the reasons at the end of the list are simply
    // not reachable — which is how two of them arrived and were never seen.
    isScrollControlled: true,
    child: const _ReasonList(),
  );
  if (reason == null || !context.mounted) return false;

  final l10n = AppLocalizations.of(context);
  try {
    await ref
        .read(reportRepositoryProvider)
        .submit(target: target, targetId: targetId, reason: reason);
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
      (
        ReportReason.nudity,
        l10n.reportReasonNudity,
        Icons.visibility_off_outlined,
      ),
      (
        ReportReason.harassment,
        l10n.reportReasonHarassment,
        Icons.report_outlined,
      ),
      (ReportReason.hate, l10n.reportReasonHate, Icons.gavel_outlined),
      (
        ReportReason.violence,
        l10n.reportReasonViolence,
        Icons.warning_amber_outlined,
      ),
      (
        ReportReason.selfHarm,
        l10n.reportReasonSelfHarm,
        Icons.favorite_outline,
      ),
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

    return ConstrainedBox(
      // Tall enough for the whole list on most phones, and never so tall that
      // the sheet stops reading as a sheet: what is behind it is the thing
      // being reported, and covering that entirely takes away the context
      // somebody is deciding from.
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.62,
      ),
      child: Column(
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
          // Scrollable, and bounded above by the sheet. The list outgrew one
          // screen the day two reasons were added to it, and a Column that does
          // not fit does not fail loudly — it stops at the bottom edge, and the
          // reasons at the end quietly cease to exist. Reporting something is
          // the last thing that should silently half-work.
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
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
              ),
            ),
          ),
        ],
      ),
    );
  }
}
