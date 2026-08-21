import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// The Giftbox mark, painted rather than shipped as a raster asset so it stays
/// crisp at every marker size and can be tinted per icon variant.
///
/// Premium artwork supplied by the product owner will be served from
/// `/api/v1/icons/giftbox` and rendered instead of this default.
class GiftGlyph extends StatelessWidget {
  const GiftGlyph({
    super.key,
    this.size = 28,
    this.colors = GiftGlyphColors.classic,
  });

  final double size;
  final GiftGlyphColors colors;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: GiftGlyphPainter(colors)),
    );
  }
}

@immutable
class GiftGlyphColors {
  const GiftGlyphColors({
    required this.boxTop,
    required this.boxBottom,
    required this.lid,
    required this.ribbon,
  });

  final Color boxTop;
  final Color boxBottom;
  final Color lid;
  final Color ribbon;

  static const classic = GiftGlyphColors(
    boxTop: Color(0xFFD93A3A),
    boxBottom: Color(0xFF9B1F1F),
    lid: Color(0xFFE94E4E),
    ribbon: Color(0xFFF6E9E4),
  );

  /// Used for boxes outside the access radius.
  static const muted = GiftGlyphColors(
    boxTop: Color(0xFF8A8A90),
    boxBottom: Color(0xFF64646A),
    lid: Color(0xFF9B9BA1),
    ribbon: Color(0xFFE8E8EA),
  );
}

class GiftGlyphPainter extends CustomPainter {
  const GiftGlyphPainter(this.colors);

  final GiftGlyphColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final dx = (size.width - s) / 2;
    final dy = (size.height - s) / 2;
    canvas.translate(dx, dy);

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.10, s * 0.40, s * 0.80, s * 0.52),
      Radius.circular(s * 0.09),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(s * 0.5, s * 0.40),
          Offset(s * 0.5, s * 0.92),
          [colors.boxTop, colors.boxBottom],
        ),
    );

    // Lid.
    final lidRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.04, s * 0.30, s * 0.92, s * 0.17),
      Radius.circular(s * 0.055),
    );
    canvas.drawRRect(lidRect, Paint()..color = colors.lid);

    // Vertical ribbon running through lid and body.
    final ribbon = Paint()..color = colors.ribbon;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.42, s * 0.30, s * 0.16, s * 0.62),
        Radius.circular(s * 0.02),
      ),
      ribbon,
    );

    // Bow: two loops meeting at the knot.
    final loopPaint = Paint()
      ..color = colors.ribbon
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.085
      ..strokeCap = StrokeCap.round;

    final left = Path()
      ..moveTo(s * 0.50, s * 0.31)
      ..cubicTo(s * 0.34, s * 0.30, s * 0.20, s * 0.20, s * 0.30, s * 0.11)
      ..cubicTo(s * 0.39, s * 0.05, s * 0.47, s * 0.20, s * 0.50, s * 0.31);
    final right = Path()
      ..moveTo(s * 0.50, s * 0.31)
      ..cubicTo(s * 0.66, s * 0.30, s * 0.80, s * 0.20, s * 0.70, s * 0.11)
      ..cubicTo(s * 0.61, s * 0.05, s * 0.53, s * 0.20, s * 0.50, s * 0.31);
    canvas.drawPath(left, loopPaint);
    canvas.drawPath(right, loopPaint);
  }

  @override
  bool shouldRepaint(GiftGlyphPainter oldDelegate) =>
      oldDelegate.colors != colors;
}
