import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The glow under a crowded pin.
///
/// Ten Giftboxes in one spot is the one thing on the map worth walking to
/// without knowing what is in it, and a number cannot say that — "5+" reads as
/// a quantity, a flame reads as somewhere to go.
///
/// Drawn over the map as a widget rather than baked into the marker bitmap:
/// animating a marker means re-uploading its image to the platform every
/// frame, which is expensive for every pin on screen and not something a
/// decoration should cost. As a soft halo it can also lag the map by a frame
/// during a pan without anyone being able to tell, which a crisp pin could not.
class HotspotFlame extends StatefulWidget {
  const HotspotFlame({super.key, required this.size, this.seed = 0});

  final double size;

  /// Keeps two flames on screen from flickering in lockstep.
  final int seed;

  @override
  State<HotspotFlame> createState() => _HotspotFlameState();
}

class _HotspotFlameState extends State<HotspotFlame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    // Slow enough to read as a flame rather than a strobe.
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _FlamePainter(
              phase: _controller.value + widget.seed * 0.37,
            ),
          ),
        ),
      ),
    );
  }
}

class _FlamePainter extends CustomPainter {
  const _FlamePainter({required this.phase});

  final double phase;

  static const _ember = Color(0xFFFF6A00);
  static const _core = Color(0xFFFFC24B);

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height * 0.62);
    final unit = size.width;

    // A breathing halo. This is most of the effect: it is what makes the spot
    // warm from across the map, before any shape is legible.
    final breath = 0.5 + 0.5 * math.sin(phase * 2 * math.pi);
    final haloRadius = unit * (0.40 + 0.06 * breath);

    canvas.drawCircle(
      centre,
      haloRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _ember.withValues(alpha: 0.34 + 0.12 * breath),
            _ember.withValues(alpha: 0.10),
            _ember.withValues(alpha: 0),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: centre, radius: haloRadius)),
    );

    // Three tongues at different speeds. Even multiples would beat in time
    // with each other and stop looking like fire.
    for (var i = 0; i < 3; i++) {
      final speed = [1.0, 1.37, 0.81][i];
      final lean = [0.0, -0.16, 0.16][i];
      final t = (phase * speed + i * 0.31) % 1.0;

      // Each tongue rises, narrows and fades over its own cycle.
      final rise = Curves.easeOut.transform(t);
      final height = unit * (0.30 + 0.22 * rise) * (i == 0 ? 1.0 : 0.72);
      final width = unit * (0.20 - 0.07 * rise) * (i == 0 ? 1.0 : 0.8);
      final fade = (1 - rise) * (i == 0 ? 0.85 : 0.6);
      if (fade <= 0.02) continue;

      final base = centre.translate(unit * lean * 0.5, -unit * 0.02);
      final tip = base.translate(unit * lean * 0.35 - unit * 0.02, -height);

      final path = Path()
        ..moveTo(base.dx - width / 2, base.dy)
        ..quadraticBezierTo(
          base.dx - width * 0.62,
          base.dy - height * 0.55,
          tip.dx,
          tip.dy,
        )
        ..quadraticBezierTo(
          base.dx + width * 0.62,
          base.dy - height * 0.55,
          base.dx + width / 2,
          base.dy,
        )
        ..close();

      canvas.drawPath(
        path,
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  _ember.withValues(alpha: fade),
                  _core.withValues(alpha: fade * 0.9),
                  _core.withValues(alpha: 0),
                ],
                stops: const [0, 0.5, 1],
              ).createShader(
                Rect.fromLTRB(base.dx - width, tip.dy, base.dx + width, base.dy),
              )
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.014),
      );
    }
  }

  @override
  bool shouldRepaint(_FlamePainter oldDelegate) => oldDelegate.phase != phase;
}
