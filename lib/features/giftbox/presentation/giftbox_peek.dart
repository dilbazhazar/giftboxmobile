import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_image.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/giftbox_repository.dart';
import '../domain/giftbox.dart';

/// Press and hold one of your own Giftboxes to look at it, and to take it
/// back.
///
/// Deleting lives here rather than on the Giftbox screen because of where the
/// question gets asked. Opening one of your own is a thing you do to read it;
/// deciding to withdraw it is a thing you do while looking at the grid,
/// choosing between them. A hold is also the right amount of deliberateness
/// for a destructive action reachable from a grid — hard to do by accident,
/// no extra chrome on every tile for the ninety-nine per cent of taps that
/// only want to open it.
///
/// The endpoint has existed since the beginning and nothing had ever called
/// it, so a photograph dropped at somebody's exact location could not be
/// withdrawn by anybody, including them.
Future<void> showGiftboxPeek(
  BuildContext context,
  WidgetRef ref,
  Giftbox giftbox,
) {
  AppHaptics.impact();

  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (_, __, ___) => _Peek(giftbox: giftbox, ref: ref),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );
      // Grows from slightly small rather than sliding in: the sheet is a
      // closer look at something already on screen, and a thing being
      // examined should appear to come forward.
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _Peek extends StatelessWidget {
  const _Peek({required this.giftbox, required this.ref});

  final Giftbox giftbox;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context);
    final cover = giftbox.media.isEmpty ? null : giftbox.media.first;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              child: ColoredBox(
                color: palette.surface,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // The photograph at the shape it was taken at, capped so
                    // a tall one cannot push the caption off a small screen.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * 0.55,
                      ),
                      child: AspectRatio(
                        aspectRatio: 1080 / 1920,
                        child: AppImage(media: cover, fit: BoxFit.cover),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.visibility_outlined,
                                size: 15,
                                color: palette.mutedText,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                l10n.viewCount(giftbox.viewCount),
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(color: palette.mutedText),
                              ),
                              const Spacer(),
                              Text(
                                Formatters.shortAgo(giftbox.createdAt, locale),
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(color: palette.mutedText),
                              ),
                            ],
                          ),
                          if (giftbox.caption?.isNotEmpty ?? false) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              giftbox.caption!,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            // The one action, under the thing it acts on.
            _DeleteButton(giftbox: giftbox, ref: ref),
          ],
        ),
      ),
    );
  }
}

class _DeleteButton extends StatefulWidget {
  const _DeleteButton({required this.giftbox, required this.ref});

  final Giftbox giftbox;
  final WidgetRef ref;

  @override
  State<_DeleteButton> createState() => _DeleteButtonState();
}

class _DeleteButtonState extends State<_DeleteButton> {
  bool _busy = false;

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);

    final confirmed = await showAppConfirm(
      context: context,
      icon: Icons.delete_outline,
      title: l10n.deleteGiftboxTitle,
      message: l10n.deleteGiftboxBody,
      confirmLabel: l10n.delete,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    try {
      await widget.ref
          .read(giftboxRepositoryProvider)
          .remove(widget.giftbox.id);

      // Both lists it could be in: the profile grid it was deleted from, and
      // the map, where a pin for something that no longer exists is worse
      // than a slow refresh.
      widget.ref.invalidate(myGiftboxesProvider);
      widget.ref.invalidate(nearbyGiftboxesProvider);
      await widget.ref.read(authControllerProvider.notifier).refreshUser();

      if (!mounted) return;
      Navigator.of(context).pop();
      AppFeedback.success(context, l10n.giftboxDeleted);
    } on AppException catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppFeedback.error(context, l10n.errorGeneric);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      AppFeedback.error(context, l10n.errorGeneric);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: _busy ? null : _delete,
        icon: _busy
            ? const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.delete_outline, size: 19),
        label: Text(l10n.delete),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.lightError,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
        ),
      ),
    );
  }
}
