import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The GiftCoin mark.
///
/// Painted rather than shipped, for the same reason the Giftbox mark is: it
/// appears at a dozen sizes — a benefit row, a balance chip, a reward toast —
/// and a raster asset would have to be exported at every one of them and would
/// still be soft on the size nobody exported.
///
/// A coin, edge-on lighting, with the ribbon cross of a wrapped box struck into
/// its face. It reads as currency at 16px and as a gift at 64.
class GiftCoinGlyph extends StatelessWidget {
  const GiftCoinGlyph({super.key, this.size = 24, this.colors = GiftCoinColors.gold});

  final double size;
  final GiftCoinColors colors;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _GiftCoinPainter(colors)),
  );
}

@immutable
class GiftCoinColors {
  const GiftCoinColors({
    required this.rim,
    required this.faceLight,
    required this.faceDark,
    required this.mark,
  });

  final Color rim;
  final Color faceLight;
  final Color faceDark;
  final Color mark;

  static const gold = GiftCoinColors(
    rim: Color(0xFFB8791C),
    faceLight: Color(0xFFFFD976),
    faceDark: Color(0xFFE8A426),
    mark: Color(0xFF8A5510),
  );

  /// For a balance that has run out, or a coin shown as unavailable.
  static const spent = GiftCoinColors(
    rim: Color(0xFF6F6F75),
    faceLight: Color(0xFFBFBFC6),
    faceDark: Color(0xFF8E8E96),
    mark: Color(0xFF5A5A60),
  );
}

class _GiftCoinPainter extends CustomPainter {
  const _GiftCoinPainter(this.colors);

  final GiftCoinColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = side / 2;

    // The rim, as a ring rather than a disc behind the face: a solid disc
    // shows through the face's antialiasing as a dark halo at small sizes.
    canvas.drawCircle(centre, radius, Paint()..color = colors.rim);

    final face = radius * 0.86;
    canvas.drawCircle(
      centre,
      face,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.faceLight, colors.faceDark],
        ).createShader(
          Rect.fromCircle(center: centre, radius: face),
        ),
    );

    // The ribbon. Struck into the face, so it is drawn as bands of the darker
    // mark colour rather than raised highlights — an engraved coin survives
    // being shrunk; an embossed one turns to mush.
    final band = side * 0.13;
    final reach = face * 0.82;
    final ribbon = Paint()
      ..color = colors.mark
      ..strokeWidth = band
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(centre.dx, centre.dy - reach),
      Offset(centre.dx, centre.dy + reach),
      ribbon,
    );
    canvas.drawLine(
      Offset(centre.dx - reach, centre.dy),
      Offset(centre.dx + reach, centre.dy),
      ribbon,
    );

    // The bow's knot, which is what stops the cross reading as a plus sign.
    canvas.drawCircle(
      centre,
      band * 0.9,
      Paint()..color = colors.faceLight,
    );

    // A single specular arc along the upper left. One highlight, not a sheen:
    // it is what makes the disc read as metal.
    canvas.drawArc(
      Rect.fromCircle(center: centre, radius: face * 0.72),
      math.pi * 1.05,
      math.pi * 0.45,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.06
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_GiftCoinPainter oldDelegate) =>
      oldDelegate.colors != colors;
}
