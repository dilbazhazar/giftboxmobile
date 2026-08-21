import 'package:flutter/material.dart';

import '../../../core/feedback/app_haptics.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Grouped settings section with a quiet header, the way both platforms
/// present preferences.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xxl,
            AppSpacing.page,
            AppSpacing.sm,
          ),
          child: Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: palette.mutedText,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: palette.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(height: 1, indent: 56, color: palette.border),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A settings row: icon, title, optional trailing preview, chevron.
class SettingsTile extends StatelessWidget {
  const SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.leadingWidget,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  /// Sits immediately before the chevron — the current value at a glance.
  final Widget? trailing;

  final VoidCallback? onTap;
  final bool destructive;
  final Widget? leadingWidget;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = destructive ? palette.error : palette.text;

    return InkWell(
      onTap: onTap == null
          ? null
          : () {
              AppHaptics.tap();
              onTap!();
            },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            leadingWidget ??
                Icon(
                  icon,
                  size: 21,
                  color: destructive ? palette.error : palette.mutedText,
                ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: color),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              trailing!,
            ],
            if (onTap != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Icon(Icons.chevron_right, size: 20, color: palette.mutedText),
            ],
          ],
        ),
      ),
    );
  }
}

/// Single-choice row used inside the theme and language pickers.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return InkWell(
      // Picking one of a set of options — the lightest pattern there is.
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            AnimatedContainer(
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
          ],
        ),
      ),
    );
  }
}

/// Miniature of what a theme looks like, so the current choice reads without
/// having to open the picker.
class ThemePreview extends StatelessWidget {
  const ThemePreview({super.key, required this.mode, this.size = 30});

  final ThemeMode mode;
  final double size;

  static const _lightBg = Color(0xFFF8F8F6);
  static const _lightAccent = Color(0xFF8F2C2C);
  static const _darkBg = Color(0xFF171719);
  static const _darkAccent = Color(0xFFFF5757);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: switch (mode) {
        ThemeMode.light => _Half(background: _lightBg, accent: _lightAccent),
        ThemeMode.dark => _Half(background: _darkBg, accent: _darkAccent),
        // Follows the device: show both halves.
        ThemeMode.system => Row(
          children: const [
            Expanded(
              child: _Half(background: _lightBg, accent: _lightAccent),
            ),
            Expanded(
              child: _Half(background: _darkBg, accent: _darkAccent),
            ),
          ],
        ),
      },
    );
  }
}

class _Half extends StatelessWidget {
  const _Half({required this.background, required this.accent});

  final Color background;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: background,
      child: Center(
        child: Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

/// Circular flag badge for the language rows.
class LanguageBadge extends StatelessWidget {
  const LanguageBadge({super.key, required this.flag, this.size = 30});

  /// A flag emoji, or `null` for "follow the device".
  final String? flag;

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.surface2,
        border: Border.all(color: palette.border),
      ),
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      child: flag == null
          ? Icon(Icons.language, size: size * 0.55, color: palette.mutedText)
          : Text(flag!, style: TextStyle(fontSize: size * 0.62)),
    );
  }
}
