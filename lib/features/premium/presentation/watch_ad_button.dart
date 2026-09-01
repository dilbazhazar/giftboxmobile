import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/sliding_label.dart';
import '../../../l10n/gen/app_localizations.dart';

/// The button that trades a minute of somebody's attention for GiftCoins.
///
/// A round button with a caption that unrolls out of it — the same pair the
/// map already uses for the daily countdown, drawn by the same widget so the
/// two cannot drift apart. It says what it is when the screen opens, then
/// retracts: a round icon on its own is a button nobody presses because nobody
/// knows what it does, and a permanent banner is an advertisement for
/// advertisements.
///
/// When the day's five are gone the caption stays out, because then it has
/// something worth the space: how long until there are five more. That is the
/// one state where it is an answer rather than a pitch.
class WatchAdButton extends StatefulWidget {
  const WatchAdButton({
    super.key,
    required this.amount,
    required this.remaining,
    required this.resetsAt,
    required this.busy,
    required this.onTap,
    required this.onDiagnose,
  });

  /// What one ad pays. From the server, never assumed here.
  final int amount;

  /// How many are left today. Zero switches the caption to the countdown.
  final int remaining;

  /// When the day turns, in Turkey, expressed as a local instant.
  final DateTime resetsAt;

  final bool busy;
  final VoidCallback onTap;

  /// Held rather than tapped. Not a feature anybody finds by accident, and
  /// the only way to see what the ad stack did on a device with no debugger.
  final VoidCallback onDiagnose;

  @override
  State<WatchAdButton> createState() => _WatchAdButtonState();
}

class _WatchAdButtonState extends State<WatchAdButton>
    with SingleTickerProviderStateMixin {
  /// How long the introduction stays out.
  ///
  /// Long enough to read six words at a glance, short enough that it is gone
  /// before it becomes furniture.
  static const _dwell = Duration(milliseconds: 3600);

  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    reverseDuration: const Duration(milliseconds: 320),
  );

  Timer? _retract;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _reveal.forward();

    if (widget.remaining <= 0) {
      _startTicking();
    } else {
      _scheduleRetract();
    }
  }

  @override
  void didUpdateWidget(WatchAdButton old) {
    super.didUpdateWidget(old);

    // The last one just finished: stay out from here on, and start counting.
    if (widget.remaining <= 0 && old.remaining > 0) {
      _retract?.cancel();
      _startTicking();
      _reveal.forward();
    }

    // Midnight arrived while the screen was open.
    if (widget.remaining > 0 && old.remaining <= 0) {
      _tick?.cancel();
      _tick = null;
      _scheduleRetract();
    }
  }

  void _scheduleRetract() {
    _retract?.cancel();
    _retract = Timer(_dwell, () {
      if (mounted) _reveal.reverse();
    });
  }

  void _startTicking() {
    _tick?.cancel();
    // Seconds, because the caption counts in them. Anything slower shows a
    // clock that visibly skips.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _retract?.cancel();
    _tick?.cancel();
    _reveal.dispose();
    super.dispose();
  }

  /// `06:04:38` — hours, minutes, seconds, never negative.
  static String countdown(Duration left) {
    final clamped = left.isNegative ? Duration.zero : left;
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(clamped.inHours)}:'
        '${two(clamped.inMinutes % 60)}:'
        '${two(clamped.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final exhausted = widget.remaining <= 0;

    final label = exhausted
        ? l10n.watchAdCountdown(
            countdown(widget.resetsAt.difference(DateTime.now())),
          )
        : l10n.watchAdEarn(widget.amount);

    return Semantics(
      button: true,
      label: label,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Circle(
            busy: widget.busy,
            exhausted: exhausted,
            onLongPress: widget.onDiagnose,
            // Tapping while the day is spent brings the caption back rather
            // than doing nothing: the answer to "why can I not press this" is
            // the thing the button is already holding.
            onTap: exhausted || widget.busy
                ? _reveal.forward
                : () {
                    _retract?.cancel();
                    _reveal.reverse();
                    widget.onTap();
                  },
          ),
          Flexible(
            child: SlidingLabel(
              animation: _reveal,
              // Only when it is counting. Beside a play button, a second play
              // icon would be saying the same thing twice.
              icon: exhausted ? Icons.schedule : null,
              text: label,
            ),
          ),
        ],
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({
    required this.busy,
    required this.exhausted,
    required this.onTap,
    required this.onLongPress,
  });

  final bool busy;
  final bool exhausted;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) => Material(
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
  );
}
