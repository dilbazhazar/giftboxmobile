import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/giftcoin.dart';

/// The deduction, falling away from the balance it came out of.
///
/// It exists because the balance is a number that changes while nobody is
/// looking at it. Somebody swiping through a feed is watching the photograph,
/// not the corner of the screen, and a figure that quietly goes from 300 to
/// 285 between two glances is the kind of thing people notice a day later and
/// do not believe.
///
/// So the amount is spelled out, once, in motion, directly underneath the
/// number it left. Downward and fading, because that is the direction of a
/// thing being spent — the same animation rising would read as an award.
///
/// Only ever shown for money that actually moved: the caller passes the amount
/// the server said it charged, which is zero on a re-open, and zero is not
/// animated.
class CoinBurst extends StatefulWidget {
  const CoinBurst({super.key, required this.amount, required this.onDone});

  /// Positive, in coins. The minus sign is added here.
  final int amount;

  final VoidCallback onDone;

  @override
  State<CoinBurst> createState() => _CoinBurstState();
}

class _CoinBurstState extends State<CoinBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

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
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;
          return Transform.translate(
            // Starts where the balance sits and drops a little over a finger's
            // width. Far enough to be a movement, short enough that the eye
            // does not have to follow it off the card.
            offset: Offset(0, Curves.easeOutCubic.transform(t) * 46),
            child: Opacity(
              // Holds full strength for the first third, then goes. Fading
              // from the first frame would make the number unreadable exactly
              // while it is worth reading.
              opacity: t < 0.35 ? 1 : (1 - (t - 0.35) / 0.65).clamp(0.0, 1.0),
              child: child,
            ),
          );
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '-${widget.amount}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.premium,
                shadows: [
                  Shadow(color: Colors.black54, blurRadius: 6),
                ],
              ),
            ),
            const SizedBox(width: 3),
            const GiftCoinMark(size: 17),
          ],
        ),
      ),
    );
  }
}
