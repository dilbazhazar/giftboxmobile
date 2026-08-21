import 'package:flutter/material.dart';

/// The flame over a crowded pin.
///
/// Ten Giftboxes in one spot is the one thing on the map worth walking to
/// without knowing what is in it, and a number cannot say that — "5+" reads as
/// a quantity, a flame reads as somewhere to go.
///
/// Drawn over the map as a widget rather than baked into the marker bitmap:
/// animating a marker means re-uploading its image to the platform every
/// frame, which is expensive for every pin on screen and not something a
/// decoration should cost. As a soft glow it can also lag the map by a frame
/// during a pan without anyone being able to tell, which a crisp pin could not.
class HotspotFlame extends StatelessWidget {
  const HotspotFlame({super.key, required this.size, this.seed = 0});

  final double size;

  /// Keeps two flames on screen from looking like the same object twice.
  final int seed;

  @override
  Widget build(BuildContext context) {
    // The artwork is one file, so every flame on screen runs the same loop in
    // step. Mirroring every other one costs nothing and is enough to stop two
    // neighbours reading as a copy-paste.
    final mirrored = seed.isOdd;

    return IgnorePointer(
      child: SizedBox.square(
        dimension: size,
        child: Transform.scale(
          scaleX: mirrored ? -1 : 1,
          child: Image.asset(
            'assets/brand/fire.gif',
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            // Decoded once at the size it is drawn. The source is 256 square
            // and this is drawn near 108, so without this every flame would
            // hold four times the pixels it can show.
            cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
            gaplessPlayback: true,
          ),
        ),
      ),
    );
  }
}
