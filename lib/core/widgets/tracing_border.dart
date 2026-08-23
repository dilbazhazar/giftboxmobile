import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// A border that is being drawn, forever.
///
/// The profile ring is a circle somebody has already finished; this is the same
/// gesture caught mid-stroke and never allowed to end. A static outline says
/// "this one is different"; one that keeps drawing itself says the same thing
/// without shouting, and the eye comes back to it every few seconds without
/// being asked to.
///
/// [label] sits on the line rather than beside it. It is drawn after the
/// border, so its own background is what cuts the stroke — no arithmetic about
/// where the gap should fall, and it stays correct in a language whose word for
/// "popular" is a different length.
class TracingBorder extends StatefulWidget {
  const TracingBorder({
    super.key,
    required this.child,
    required this.colour,
    this.label,
    this.radius = AppRadius.xl,
    this.width = 2.4,
    this.period = const Duration(milliseconds: 2600),
  });

  final Widget child;
  final Color colour;
  final String? label;
  final double radius;
  final double width;

  /// One lap. Slow enough to read as deliberate rather than as a progress bar.
  final Duration period;

  @override
  State<TracingBorder> createState() => _TracingBorderState();
}

class _TracingBorderState extends State<TracingBorder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) => CustomPaint(
              foregroundPainter: _TracePainter(
                progress: _controller.value,
                colour: widget.colour,
                radius: widget.radius,
                width: widget.width,
              ),
              child: child,
            ),
            child: widget.child,
          ),
          if (widget.label != null)
            Positioned(
              top: -9,
              left: 0,
              right: 0,
              child: Center(
                child: _Label(text: widget.label!, colour: widget.colour),
              ),
            ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.text, required this.colour});

  final String text;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        color: colour,
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _TracePainter extends CustomPainter {
  const _TracePainter({
    required this.progress,
    required this.colour,
    required this.radius,
    required this.width,
  });

  final double progress;
  final Color colour;
  final double radius;
  final double width;

  /// How much of the perimeter the bright stroke covers.
  static const _tail = 0.3;

  /// How many segments the fade is built from. Enough to look continuous,
  /// few enough that this is not fourteen draw calls a frame for nothing.
  static const _steps = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      width / 2,
      width / 2,
      size.width - width,
      size.height - width,
    );
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final total = metric.length;

    // The line the pen travels along, so the tile still has a shape at the
    // moment the bright part is on the far side of it.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = colour.withValues(alpha: 0.2),
    );

    final head = progress * total;
    final tail = total * _tail;

    for (var i = 0; i < _steps; i++) {
      final t = i / _steps;
      final from = head - tail * (t + 1 / _steps);
      final to = head - tail * t;

      // Two segments when the stroke straddles the start of the path, because
      // extractPath will not wrap for you and a single call would silently
      // draw the long way round instead.
      for (final (a, b) in _segments(from, to, total)) {
        canvas.drawPath(
          metric.extractPath(a, b),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..strokeCap = StrokeCap.round
            ..color = colour.withValues(alpha: (1 - t) * 0.95),
        );
      }
    }
  }

  /// One span, or two when it crosses the seam.
  static List<(double, double)> _segments(
    double from,
    double to,
    double total,
  ) {
    final start = _wrap(from, total);
    final end = _wrap(to, total);
    if (start <= end) return [(start, end)];
    return [(start, total), (0, end)];
  }

  static double _wrap(double value, double total) {
    final wrapped = value % total;
    return wrapped < 0 ? wrapped + total : wrapped;
  }

  @override
  bool shouldRepaint(_TracePainter old) =>
      old.progress != progress ||
      old.colour != colour ||
      old.width != width ||
      old.radius != radius;
}
