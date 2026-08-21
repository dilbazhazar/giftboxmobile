import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Colour ramp for a remaining-time ring.
///
/// Green while there is time, warming as it runs out. Deliberately no pulsing
/// or flashing — an alarm that never stops is just noise, and this ring sits
/// on screen for hours.
abstract final class CountdownPalette {
  static const Color healthy = Color(0xFF34C77B);
  static const Color warning = Color(0xFFE0A02E);
  static const Color critical = Color(0xFFE2553D);

  static Color forProgress(double progress) {
    if (progress > 0.5) return healthy;
    if (progress > 0.25) {
      // Blend across the 25–50% band so the change reads as gradual.
      return Color.lerp(warning, healthy, (progress - 0.25) / 0.25)!;
    }
    return Color.lerp(critical, warning, (progress / 0.25).clamp(0, 1))!;
  }
}

/// Ring that wraps content — an avatar, an icon — and shows how much of a
/// Giftbox's life is left.
class AppCircularProgress extends StatelessWidget {
  const AppCircularProgress({
    super.key,
    required this.progress,
    required this.size,
    this.child,
    this.strokeWidth,
    this.trackOpacity = 0.18,
    this.color,
  });

  /// 1.0 = full lifetime remaining, 0.0 = expired.
  final double progress;

  final double size;
  final Widget? child;
  final double? strokeWidth;
  final double trackOpacity;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final ringColor = color ?? CountdownPalette.forProgress(progress);
    // Scales with the mark, floored so it never disappears on small markers.
    final stroke = strokeWidth ?? (size * 0.055).clamp(2.0, 3.5);

    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _RingPainter(
              progress: progress,
              color: ringColor,
              trackColor: ringColor.withValues(alpha: trackOpacity),
              strokeWidth: stroke,
              background: palette.surface,
            ),
          ),
          if (child != null)
            SizedBox.square(
              dimension: size - stroke * 2 - size * 0.09,
              child: ClipOval(child: child),
            ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
    required this.background,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.width - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = trackColor,
    );

    if (progress <= 0) return;

    canvas.drawArc(
      rect,
      // Starts at twelve o'clock and empties clockwise, the way a clock reads.
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}
