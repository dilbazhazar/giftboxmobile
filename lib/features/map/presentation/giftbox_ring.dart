import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/countdown.dart';
import '../../../core/widgets/app_circular_progress.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/gift_glyph.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../giftbox/domain/giftbox.dart';
import '../domain/marker_cluster.dart';

/// The opened group: its Giftboxes laid out in a circle around where they are.
///
/// Drawn over the map rather than on it, as widgets rather than as marker
/// bitmaps. That is what makes it a menu instead of a scattering of pins — it
/// can animate open, it can follow a finger, and each tile can show the
/// countdown and the distance of the thing behind it.
///
/// Two ways to choose, because two habits exist and both are right:
///
/// * Tap the group, then tap the one you want.
/// * Press the ring and drag around it; whatever the finger is aimed at is
///   lit, and letting go opens it.
///
/// It stays open until a tap lands somewhere else — including across a trip
/// into a Giftbox and back, which is when a menu that closed itself would be
/// most annoying.
class GiftboxRing extends StatefulWidget {
  const GiftboxRing({
    super.key,
    required this.cluster,
    required this.anchor,
    required this.onSelect,
    required this.onDismiss,
    required this.now,
  });

  final MapCluster cluster;

  /// Where the group sits on screen, in the overlay's own coordinates.
  final Offset anchor;

  final void Function(Giftbox giftbox) onSelect;
  final VoidCallback onDismiss;

  /// One clock drives every countdown on the map.
  final DateTime now;

  @override
  State<GiftboxRing> createState() => _GiftboxRingState();
}

class _GiftboxRingState extends State<GiftboxRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
    reverseDuration: const Duration(milliseconds: 180),
  )..forward();

  /// The member a dragging finger is pointing at.
  int? _aimed;
  int? _lastAimed;

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  /// Keeps the whole ring on screen when the group sits near an edge.
  Offset _centre(Size viewport, double radius) {
    final margin = radius + MarkerClusterer.ringTileSize / 2 + 12;
    return Offset(
      widget.anchor.dx.clamp(margin, math.max(margin, viewport.width - margin)),
      widget.anchor.dy.clamp(margin, math.max(margin, viewport.height - margin)),
    );
  }

  void _aimAt(Offset local, Offset centre, int count) {
    final next = MarkerClusterer.memberAt(local - centre, count);
    if (next == _aimed) return;
    // One tick per member crossed: the ring should feel like a dial.
    if (next != null && next != _lastAimed) AppHaptics.selection();
    setState(() {
      _aimed = next;
      _lastAimed = next;
    });
  }

  void _release() {
    final index = _aimed;
    setState(() => _aimed = null);
    if (index == null) return;
    widget.onSelect(widget.cluster.items[index]);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final items = widget.cluster.items;
    final radius = MarkerClusterer.ringRadius(items.length);
    final layout = MarkerClusterer.ringLayout(items.length);

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = Size(constraints.maxWidth, constraints.maxHeight);
        final centre = _centre(viewport, radius);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          // A tap anywhere but the ring puts it away. Nothing else on the map
          // is reachable while it is open, which is the point of a menu.
          onTapUp: (details) {
            final index = MarkerClusterer.memberAt(
              details.localPosition - centre,
              items.length,
            );
            final offRing =
                index == null ||
                ((details.localPosition - centre).distance - radius).abs() >
                    MarkerClusterer.ringTileSize;
            if (offRing) {
              widget.onDismiss();
              return;
            }
            widget.onSelect(items[index]);
          },
          onPanStart: (d) => _aimAt(d.localPosition, centre, items.length),
          onPanUpdate: (d) => _aimAt(d.localPosition, centre, items.length),
          onPanEnd: (_) => _release(),
          onPanCancel: () => setState(() => _aimed = null),
          child: AnimatedBuilder(
            animation: _open,
            builder: (context, _) {
              final t = Curves.easeOutCubic.transform(_open.value);

              return Stack(
                children: [
                  // A light scrim: enough to lift the ring off the map, not so
                  // much that you lose the street you are standing on.
                  Positioned.fill(
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: 0.28 * t),
                    ),
                  ),

                  // When the group sits near an edge the ring moves inward, so
                  // a hairline says where it really is.
                  if ((centre - widget.anchor).distance > 4)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _TetherPainter(
                            from: centre,
                            to: widget.anchor,
                            color: Colors.white.withValues(alpha: 0.5 * t),
                          ),
                        ),
                      ),
                    ),

                  Positioned(
                    left: centre.dx - radius,
                    top: centre.dy - radius,
                    width: radius * 2,
                    height: radius * 2,
                    child: IgnorePointer(
                      child: Transform.scale(
                        scale: 0.6 + 0.4 * t,
                        child: Opacity(
                          opacity: t,
                          child: CustomPaint(
                            painter: _RingPainter(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  for (var i = 0; i < items.length; i++)
                    _Tile(
                      giftbox: items[i],
                      now: widget.now,
                      palette: palette,
                      aimed: _aimed == i,
                      // Staggered, so the ring unfolds rather than appearing.
                      progress: Curves.easeOutBack.transform(
                        (t * (items.length + 3) - i).clamp(0, 1),
                      ),
                      centre: centre,
                      offset: layout[i],
                    ),

                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: SafeArea(
                      child: Opacity(
                        opacity: t,
                        child: _Hint(count: items.length),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.giftbox,
    required this.now,
    required this.palette,
    required this.aimed,
    required this.progress,
    required this.centre,
    required this.offset,
  });

  final Giftbox giftbox;
  final DateTime now;
  final AppPalette palette;
  final bool aimed;
  final double progress;
  final Offset centre;
  final Offset offset;

  @override
  Widget build(BuildContext context) {
    const size = MarkerClusterer.ringTileSize;
    final remaining = Countdown.progress(
      createdAt: giftbox.createdAt,
      expiresAt: giftbox.expiresAt,
      now: now,
    );
    final ringColor = CountdownPalette.forProgress(remaining);

    // Out of reach reads as dimmed rather than hidden: knowing something is
    // there and too far is the nudge to walk.
    final reachable = giftbox.canOpen;
    final scale = (aimed ? 1.18 : 1.0) * progress.clamp(0.0, 1.0);
    final position = centre + offset * progress.clamp(0.0, 1.0);

    return Positioned(
      left: position.dx - size / 2,
      top: position.dy - size / 2,
      width: size,
      height: size + 18,
      child: IgnorePointer(
        child: Transform.scale(
          scale: scale,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: palette.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: aimed ? palette.primary : ringColor,
                    width: aimed ? 3 : 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: aimed ? 0.35 : 0.2),
                      blurRadius: aimed ? 16 : 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Opacity(
                  opacity: reachable ? 1 : 0.55,
                  child: const Center(child: GiftGlyph(size: size * 0.46)),
                ),
              ),
              const SizedBox(height: 3),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  child: Text(
                    Formatters.distance(giftbox.distanceMeters),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.62),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              l10n.giftboxRingHint(count),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                height: 1.3,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => oldDelegate.color != color;
}

class _TetherPainter extends CustomPainter {
  const _TetherPainter({
    required this.from,
    required this.to,
    required this.color,
  });

  final Offset from;
  final Offset to;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      from,
      to,
      Paint()
        ..strokeWidth = 1.5
        ..color = color,
    );
    canvas.drawCircle(to, 4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TetherPainter oldDelegate) =>
      oldDelegate.from != from || oldDelegate.to != to;
}
