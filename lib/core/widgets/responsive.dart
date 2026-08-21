import 'package:flutter/material.dart';

/// Layout breakpoints, following the Material window size classes.
///
/// The app is portrait-only, so these are really about tablets and foldables:
/// a phone layout stretched across a 10-inch screen looks broken, not roomy.
abstract final class Breakpoints {
  /// Phones.
  static const double compact = 600;

  /// Small tablets and large foldables.
  static const double medium = 840;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compact;

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= medium;
}

/// Caps content width and centres it, so forms and lists keep a comfortable
/// measure on tablets instead of spanning the full display.
class PageWidth extends StatelessWidget {
  const PageWidth({
    super.key,
    required this.child,
    this.maxWidth = defaultMaxWidth,
    this.alignment = Alignment.topCenter,
  });

  /// Roughly the width of a large phone — the layouts were designed for it.
  static const double defaultMaxWidth = 520;

  /// Media and cards can breathe a little wider than forms.
  static const double wideMaxWidth = 640;

  final Widget child;
  final double maxWidth;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Portrait media (1080x1920) sized so it fits the viewport instead of
/// pushing everything else off-screen on a tall or wide display.
class PortraitMediaFrame extends StatelessWidget {
  const PortraitMediaFrame({
    super.key,
    required this.child,
    this.heightFactor = 0.58,
    this.maxWidth = 420,
  });

  final Widget child;

  /// Share of the viewport height the media may occupy.
  final double heightFactor;

  final double maxWidth;

  static const double aspectRatio = 1080 / 1920;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    // Whichever constraint bites first: the width cap or the height budget.
    final widthFromHeight = size.height * heightFactor * aspectRatio;
    final width = [
      size.width,
      maxWidth,
      widthFromHeight,
    ].reduce((a, b) => a < b ? a : b);

    return Center(
      child: SizedBox(
        width: width,
        child: AspectRatio(aspectRatio: aspectRatio, child: child),
      ),
    );
  }
}
