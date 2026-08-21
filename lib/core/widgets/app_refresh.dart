import 'package:flutter/material.dart';

import '../feedback/app_haptics.dart';
import '../feedback/app_sounds.dart';
import '../theme/app_colors.dart';

/// Pull-to-refresh in the app's colour.
///
/// Wrapped rather than used directly so every list refreshes the same way, and
/// so the one thing that is easy to get wrong is got right once: the child has
/// to stay scrollable when it is empty, or there is nothing to pull down on
/// and the gesture silently does nothing.
class AppRefresh extends StatelessWidget {
  const AppRefresh({super.key, required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return RefreshIndicator(
      color: palette.primary,
      backgroundColor: palette.surface,
      // The pull passes the point of no return here. Saying so in the hand is
      // what lets someone let go without watching the spinner.
      onRefresh: () {
        AppHaptics.impact();
        AppSounds.refresh();
        return onRefresh();
      },
      child: child,
    );
  }
}
