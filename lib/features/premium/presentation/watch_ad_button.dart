import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/sliding_label.dart';

/// The round button that trades a minute of somebody's attention for coins.
///
/// Only the circle. What it means is written on [WatchAdCaption], which lives
/// on its own line underneath — because a caption sharing the row with a
/// balance, a shop button and a close button had, on a 393-point phone,
/// about ninety points to say a sentence in, and said "Reklam İzle · 1…".
/// There is no wording short enough to survive a nine-figure balance on a
/// 320-point screen, so the row stopped being where it lives.
class WatchAdCircle extends StatelessWidget {
  const WatchAdCircle({
    super.key,
    required this.busy,
    required this.exhausted,
    required this.onTap,
    required this.onLongPress,
    required this.semanticLabel,
  });

  final bool busy;

  /// The day's five are gone; the caption is counting down to the next lot.
  final bool exhausted;

  final VoidCallback onTap;

  /// Held rather than tapped. Not a gesture anybody finds by accident, and the
  /// only way to see what the ad stack did on a device with no debugger.
  final VoidCallback onLongPress;

  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semanticLabel,
    child: Material(
      color: exhausted
          ? AppColors.premium.withValues(alpha: 0.35)
          : AppColors.premium,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: SizedBox(
          width: 30,
          height: 30,
          child: Center(
            child: busy
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    exhausted
                        ? Icons.hourglass_bottom_rounded
                        : Icons.slideshow_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
          ),
        ),
      ),
    ),
  );
}

/// What the button is for, on a line of its own.
///
/// The same pill the map uses for the daily countdown, unrolling to the right
/// from the left edge. On its own line it has the whole width of the screen,
/// so the sentence can be a sentence — on the narrowest phone we support and
/// in both languages — instead of whatever fits between two buttons.
///
/// The line keeps its height whether the caption is out or not, so the title
/// underneath does not jump every time it opens and closes.
class WatchAdCaption extends StatelessWidget {
  const WatchAdCaption({
    super.key,
    required this.animation,
    required this.text,
    required this.exhausted,
  });

  final Animation<double> animation;
  final String text;

  /// Adds the clock. Only while counting: beside a play button, a second play
  /// icon would be saying the same thing twice.
  final bool exhausted;

  /// The band the caption occupies, out or not.
  static const height = 26.0;

  /// `06:04:38` — hours, minutes, seconds, never negative.
  ///
  /// A clock that reads -00:00:01 is a clock somebody screenshots.
  static String countdown(Duration left) {
    final clamped = left.isNegative ? Duration.zero : left;
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(clamped.inHours)}:'
        '${two(clamped.inMinutes % 60)}:'
        '${two(clamped.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Align(
      alignment: Alignment.centerLeft,
      child: SlidingLabel(
        animation: animation,
        icon: exhausted ? Icons.schedule : null,
        // Flush with the page margin: there is no button to its left here.
        gap: 0,
        text: text,
      ),
    ),
  );
}
