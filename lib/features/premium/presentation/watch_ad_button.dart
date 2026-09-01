import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../l10n/gen/app_localizations.dart';

/// The button that trades a minute of somebody's attention for GiftCoins.
///
/// It opens to the right the first time the screen is seen, says what it is,
/// and closes again — a round icon on its own would be a button nobody presses
/// because nobody knows what it does, and a permanent banner would be an
/// advertisement for advertisements.
///
/// When the day's five are gone it stays open, because then it has something
/// to say that is worth the space: how long until there are five more. That is
/// the one state where the label is not a sales pitch but an answer.
class WatchAdButton extends StatefulWidget {
  const WatchAdButton({
    super.key,
    required this.amount,
    required this.remaining,
    required this.resetsAt,
    required this.busy,
    required this.onTap,
  });

  /// What one ad pays. From the server, never assumed here.
  final int amount;

  /// How many are left today. Zero switches the button to the countdown.
  final int remaining;

  /// When the day turns, in Turkey, expressed as a local instant.
  final DateTime resetsAt;

  final bool busy;
  final VoidCallback onTap;

  @override
  State<WatchAdButton> createState() => _WatchAdButtonState();
}

class _WatchAdButtonState extends State<WatchAdButton> {
  /// How long the introduction stays open.
  ///
  /// Long enough to read eight words at a glance, short enough that it is
  /// gone before it becomes furniture.
  static const _intro = Duration(milliseconds: 3600);

  bool _open = true;
  Timer? _close;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _scheduleClose();
    // Only while the countdown is on screen, and only then. A timer running
    // every second behind a collapsed button is a second of battery an hour
    // for nothing.
    if (widget.remaining <= 0) _startTicking();
  }

  @override
  void didUpdateWidget(WatchAdButton old) {
    super.didUpdateWidget(old);

    // The last one just finished: stay open from here on, and start counting.
    if (widget.remaining <= 0 && old.remaining > 0) {
      _close?.cancel();
      _startTicking();
      setState(() => _open = true);
    }

    // Midnight arrived while the screen was open.
    if (widget.remaining > 0 && old.remaining <= 0) {
      _tick?.cancel();
      _tick = null;
      _scheduleClose();
    }
  }

  void _scheduleClose() {
    if (widget.remaining <= 0) return;
    _close?.cancel();
    _close = Timer(_intro, () {
      if (mounted) setState(() => _open = false);
    });
  }

  void _startTicking() {
    _tick?.cancel();
    // Seconds, because the label counts in them. Anything slower shows a
    // clock that visibly skips.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _close?.cancel();
    _tick?.cancel();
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
      child: Material(
        color: exhausted
            ? AppColors.premium.withValues(alpha: 0.35)
            : AppColors.premium,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          // Tapping while the day is spent reopens the label rather than
          // doing nothing: the answer to "why can I not press this" is the
          // thing the button is already holding.
          onTap: exhausted || widget.busy
              ? () => setState(() => _open = true)
              : () {
                  _close?.cancel();
                  setState(() => _open = false);
                  widget.onTap();
                },
          child: AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            // From the left edge, so it unrolls to the right out of the
            // circle rather than growing in both directions.
            alignment: Alignment.centerLeft,
            child: SizedBox(
              height: 30,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 30,
                    child: Center(
                      child: widget.busy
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
                  if (_open || exhausted)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          // The countdown changes every second; without a
                          // fixed digit width the whole label twitches.
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
