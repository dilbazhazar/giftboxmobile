import 'package:flutter/material.dart';

import '../feedback/app_haptics.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'responsive.dart';

/// Presentation primitives for modals.
///
/// Everything modal goes through these so the app has one modal identity
/// instead of Flutter's defaults scattered across features. The routing
/// mechanics are still Flutter's — only the composition and motion are ours.

/// Bottom sheet with the app's container, grabber and motion.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required Widget child,
  String? title,
  bool isScrollControlled = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: Colors.transparent,
    // The container below draws its own grabber. Material would add a second
    // one above it, outside the card, which reads as two sheets.
    showDragHandle: false,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    elevation: 0,
    builder: (context) => _SheetContainer(title: title, child: child),
  );
}

class _SheetContainer extends StatelessWidget {
  const _SheetContainer({required this.child, this.title});

  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return PageWidth(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: palette.border),
            boxShadow: [
              BoxShadow(
                color: palette.shadow,
                blurRadius: 32,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: AppSpacing.md),
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                if (title != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(title!, style: Theme.of(context).textTheme.titleMedium),
                ],
                const SizedBox(height: AppSpacing.md),
                Flexible(child: child),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

@immutable
class AppSheetAction {
  const AppSheetAction({
    required this.label,
    required this.icon,
    required this.value,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final String value;
  final bool destructive;
}

/// Compact contextual menu — the long-press and "more" menus.
Future<String?> showAppActionSheet({
  required BuildContext context,
  required List<AppSheetAction> actions,
  String? title,
  String? cancelLabel,
}) {
  return showAppSheet<String>(
    context: context,
    title: title,
    child: _ActionList(actions: actions, cancelLabel: cancelLabel),
  );
}

class _ActionList extends StatelessWidget {
  const _ActionList({required this.actions, this.cancelLabel});

  final List<AppSheetAction> actions;
  final String? cancelLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final action in actions)
          InkWell(
            onTap: () {
              // Destructive choices land heavier. The weight of the answer
              // should match the weight of the question.
              action.destructive ? AppHaptics.impact() : AppHaptics.tap();
              Navigator.pop(context, action.value);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.lg,
              ),
              child: Row(
                children: [
                  Icon(
                    action.icon,
                    size: 21,
                    color: action.destructive ? palette.error : palette.text,
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Text(
                      action.label,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: action.destructive
                            ? palette.error
                            : palette.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (cancelLabel != null) ...[
          Divider(height: 1, color: palette.border),
          InkWell(
            onTap: () {
              AppHaptics.tap();
              Navigator.pop(context);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text(
                cancelLabel!,
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(color: palette.mutedText),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Confirmation with the app's own presentation rather than `AlertDialog`.
///
/// Returns `true` only when the user takes the action.
Future<bool> showAppConfirm({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  IconData icon = Icons.help_outline,
  bool destructive = false,
  String? note,

  /// Replaces the icon circle at the top — for the one or two dialogs whose
  /// face is an illustration rather than a glyph. When given, [icon] is
  /// ignored.
  Widget? header,
}) async {
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: cancelLabel,
    barrierColor: Colors.black.withValues(alpha: 0.5),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, _, __) => _ConfirmCard(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      icon: icon,
      destructive: destructive,
      note: note,
      header: header,
    ),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
  return result ?? false;
}

class _ConfirmCard extends StatelessWidget {
  const _ConfirmCard({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.icon,
    required this.destructive,
    this.note,
    this.header,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final IconData icon;
  final bool destructive;
  final String? note;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = destructive ? palette.error : palette.primary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Material(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: palette.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  header ??
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: accent, size: 24),
                      ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: palette.mutedText),
                  ),
                  if (note != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      note!,
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xxl),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        destructive
                            ? AppHaptics.impact()
                            : AppHaptics.tap();
                        Navigator.pop(context, true);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: Text(confirmLabel),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () {
                        AppHaptics.tap();
                        Navigator.pop(context, false);
                      },
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: palette.mutedText,
                      ),
                      child: Text(cancelLabel),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
