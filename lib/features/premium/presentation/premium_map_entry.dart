import 'package:flutter/material.dart';

import '../../../core/feedback/app_haptics.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'premium_wordmark.dart';

/// The way in, sitting between the map's controls.
///
/// Two lines: the wordmark, and underneath it the promise in the reader's own
/// language and the page's own colour. The wordmark is the brand purple on both
/// themes; the line below is not, because it is a sentence and a sentence has
/// to be legible before it is decorative.
///
/// It breathes — slowly, and only while it has not been used. A control that
/// pulses forever is a control that gets ignored, and then resented.
class PremiumMapEntry extends StatefulWidget {
  const PremiumMapEntry({
    super.key,
    required this.onTap,
    required this.isPremium,
  });

  final VoidCallback onTap;

  /// Already subscribed. The invitation stops asking and becomes a label.
  final bool isPremium;

  @override
  State<PremiumMapEntry> createState() => _PremiumMapEntryState();
}

class _PremiumMapEntryState extends State<PremiumMapEntry>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );

  @override
  void initState() {
    super.initState();
    if (!widget.isPremium) _breath.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(PremiumMapEntry old) {
    super.didUpdateWidget(old);
    if (widget.isPremium && _breath.isAnimating) {
      _breath.stop();
      _breath.value = 0;
    } else if (!widget.isPremium && !_breath.isAnimating) {
      _breath.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      button: true,
      label: '${l10n.premium} — ${l10n.premiumTagline}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppHaptics.selection();
          widget.onTap();
        },
        // Room to hit, without a box drawn around it. The map is busy enough.
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Between the two pairs of buttons, whatever the screen is. The
              // wordmark scales with the space rather than wrapping, because a
              // logo that breaks across two lines is not a logo.
              final width = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : 160.0;
              final fontSize = (width * 0.115).clamp(11.0, 17.0);

              return AnimatedBuilder(
                animation: _breath,
                builder: (context, child) => Transform.scale(
                  scale: 1 + _breath.value * 0.035,
                  child: child,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PremiumWordmark(fontSize: fontSize),
                    // The line under it completes a sentence — "PREMIUM ile
                    // şehrin hakimi ol" — so once somebody has premium there
                    // is no sentence left to finish. The wordmark stands on
                    // its own as a label rather than an invitation.
                    if (!widget.isPremium) ...[
                    const SizedBox(height: 3),
                    Text(
                      l10n.premiumTagline,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: (fontSize * 0.66).clamp(9.0, 12.0),
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.1,
                        height: 1,
                        // Black on light, white on dark — the map underneath
                        // is either, and this line has to survive both.
                        color: onDark ? Colors.white : Colors.black,
                        shadows: [
                          Shadow(
                            color: (onDark ? Colors.black : Colors.white)
                                .withValues(alpha: 0.7),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The colour the entry uses when it is no longer selling anything.
const premiumOwnedColour = AppColors.premiumGlow;
