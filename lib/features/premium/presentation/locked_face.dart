import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Somebody whose name you have not paid for.
///
/// Not a blurred photograph. The server never sent one — the identity is
/// withheld at the source, so there is nothing here to reverse and nothing in
/// the response for anybody to read. What is drawn instead is a shape that
/// reads as a person at a glance and resolves into nothing when you look:
/// enough to make the row feel occupied, which is what the count already says
/// truthfully.
///
/// The variation comes from [seed] so that two hidden rows do not look like
/// the same person twice.
class LockedFace extends StatelessWidget {
  const LockedFace({super.key, required this.size, this.seed = 0});

  final double size;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: ImageFiltered(
          // Applied to a drawing rather than a picture. It is the look of a
          // blur without any of the risk of one.
          imageFilter: ui.ImageFilter.blur(
            sigmaX: size * 0.11,
            sigmaY: size * 0.11,
          ),
          child: CustomPaint(painter: _LockedFacePainter(seed: seed)),
        ),
      ),
    );
  }
}

class _LockedFacePainter extends CustomPainter {
  const _LockedFacePainter({required this.seed});

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(seed);
    final side = size.shortestSide;

    // A muted wash rather than a colour anybody could match against a real
    // avatar, drifting a little per seed so rows are not identical.
    final hue = 250.0 + random.nextDouble() * 60;
    final base = HSLColor.fromAHSL(1, hue % 360, 0.22, 0.42).toColor();

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            base,
            HSLColor.fromAHSL(1, (hue + 30) % 360, 0.25, 0.3).toColor(),
          ],
        ).createShader(Offset.zero & size),
    );

    // Head and shoulders. Recognisable as a person and useless as a likeness.
    final skin = Paint()..color = Colors.white.withValues(alpha: 0.3);
    canvas.drawCircle(
      Offset(size.width / 2, size.height * 0.36),
      side * 0.19,
      skin,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 0.92),
        width: side * 0.66,
        height: side * 0.58,
      ),
      skin,
    );
  }

  @override
  bool shouldRepaint(_LockedFacePainter old) => old.seed != seed;
}

/// The row of blurred faces plus "+N", used wherever a count is public and the
/// names behind it are not.
class LockedFaceRow extends StatelessWidget {
  const LockedFaceRow({
    super.key,
    required this.shown,
    required this.hidden,
    this.size = 34,
  });

  /// How many blurred faces to draw.
  final int shown;

  /// How many more there are that are not drawn at all.
  final int hidden;

  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onDark = theme.brightness == Brightness.dark;
    final overlap = size * 0.68;

    return SizedBox(
      height: size,
      width: shown == 0
          ? 0
          : size + (shown - 1) * overlap + (hidden > 0 ? overlap : 0),
      child: Stack(
        children: [
          for (var i = 0; i < shown; i++)
            Positioned(
              left: i * overlap,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.scaffoldBackgroundColor,
                    width: 2,
                  ),
                ),
                child: LockedFace(size: size - 4, seed: i * 37 + 5),
              ),
            ),
          if (hidden > 0)
            Positioned(
              left: shown * overlap,
              child: Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.premium.withValues(alpha: onDark ? 0.2 : 0.14),
                  border: Border.all(
                    color: theme.scaffoldBackgroundColor,
                    width: 2,
                  ),
                ),
                child: Text(
                  '+$hidden',
                  style: TextStyle(
                    fontSize: size * 0.32,
                    fontWeight: FontWeight.w700,
                    color: AppColors.premium,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
