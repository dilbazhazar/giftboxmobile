import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/premium_plan.dart';
import 'premium_wordmark.dart';

/// The moment after paying.
///
/// Somebody has just handed over money for something with nothing to show for it:
/// no download, no delivery, nothing arrives. What they get instead is this —
/// an acknowledgement that the app noticed. Skipping it and closing the sheet
/// is the difference between a purchase that feels completed and one that
/// leaves the buyer checking whether it went through.
///
/// It is short. Two seconds of celebration is a reward; five is a toll.
class PremiumCelebration extends StatefulWidget {
  const PremiumCelebration({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<PremiumCelebration> createState() => _PremiumCelebrationState();
}

class _PremiumCelebrationState extends State<PremiumCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..forward();

  late final List<_Spark> _sparks = _Spark.scatter(48);

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onDone();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;

        // Three overlapping movements: the veil closing, the burst going out,
        // the words arriving. They are phases of one gesture, so they are read
        // off one clock rather than three.
        final veil = Curves.easeOut.transform((t / 0.18).clamp(0.0, 1.0));
        final burst = Curves.easeOutCubic.transform(
          ((t - 0.05) / 0.75).clamp(0.0, 1.0),
        );
        final words = Curves.easeOutBack.transform(
          ((t - 0.22) / 0.4).clamp(0.0, 1.0),
        );
        final fade = t > 0.88 ? 1 - ((t - 0.88) / 0.12) : 1.0;

        return IgnorePointer(
          child: Opacity(
            opacity: fade.clamp(0.0, 1.0),
            // Insists on the whole screen rather than trusting whoever
            // placed it to have said so. A burst that shrink-wraps its own
            // words is a burst in a box.
            child: Container(
              constraints: const BoxConstraints.expand(),
              color: (onDark ? Colors.black : Colors.white).withValues(
                alpha: 0.88 * veil,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _BurstPainter(progress: burst, sparks: _sparks),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxxl,
                    ),
                    child: Transform.scale(
                      scale: 0.85 + 0.15 * words.clamp(0.0, 1.2),
                      child: Opacity(
                        opacity: words.clamp(0.0, 1.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PremiumWordmark(fontSize: 34),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              l10n.premiumWelcome,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                height: 1.2,
                                color: onDark ? Colors.white : Colors.black,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              l10n.premiumWelcomeBody(
                                PremiumBenefit.radiusKm,
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.35,
                                color: (onDark ? Colors.white : Colors.black)
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One piece of the burst.
///
/// Fixed at construction rather than rolled per frame: a spark that picks a new
/// angle sixty times a second is not a spark, it is static.
class _Spark {
  const _Spark({
    required this.angle,
    required this.reach,
    required this.size,
    required this.delay,
    required this.colour,
    required this.spin,
  });

  final double angle;
  final double reach;
  final double size;
  final double delay;
  final Color colour;
  final double spin;

  static List<_Spark> scatter(int count) {
    // Seeded, so a rebuild does not reshuffle the burst mid-flight.
    final random = math.Random(7);
    const palette = [
      AppColors.premium,
      AppColors.premiumGlow,
      AppColors.premiumDeep,
      AppColors.premiumGlow,
    ];

    return List.generate(count, (i) {
      // Spread evenly and then jittered, rather than purely random: pure
      // randomness clumps, and a clumped burst reads as a mistake.
      final base = (i / count) * math.pi * 2;
      return _Spark(
        angle: base + (random.nextDouble() - 0.5) * 0.5,
        reach: 0.45 + random.nextDouble() * 0.55,
        size: 3.0 + random.nextDouble() * 5,
        delay: random.nextDouble() * 0.18,
        colour: palette[random.nextInt(palette.length)],
        spin: (random.nextDouble() - 0.5) * 6,
      );
    });
  }
}

class _BurstPainter extends CustomPainter {
  const _BurstPainter({required this.progress, required this.sparks});

  final double progress;
  final List<_Spark> sparks;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final span = size.shortestSide * 0.62;

    for (final spark in sparks) {
      final t = ((progress - spark.delay) / (1 - spark.delay)).clamp(0.0, 1.0);
      if (t <= 0) continue;

      // Out fast, then coasting — the shape of something thrown.
      final eased = Curves.easeOutQuart.transform(t);
      final distance = span * spark.reach * eased;

      // Gravity, so the pieces fall away instead of hanging in a ring.
      final drop = span * 0.28 * t * t;

      final position =
          centre +
          Offset(
            math.cos(spark.angle) * distance,
            math.sin(spark.angle) * distance + drop,
          );

      final paint = Paint()
        ..color = spark.colour.withValues(alpha: (1 - t).clamp(0.0, 1.0));

      canvas.save();
      canvas.translate(position.dx, position.dy);
      canvas.rotate(spark.spin * t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: spark.size,
            height: spark.size * 1.8,
          ),
          Radius.circular(spark.size * 0.35),
        ),
        paint,
      );
      canvas.restore();
    }

    // The flash the pieces came out of.
    final flash = (1 - progress * 2.4).clamp(0.0, 1.0);
    if (flash > 0) {
      canvas.drawCircle(
        centre,
        span * 0.5 * progress * 2.2,
        Paint()
          ..color = AppColors.premiumGlow.withValues(alpha: flash * 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.progress != progress;
}
