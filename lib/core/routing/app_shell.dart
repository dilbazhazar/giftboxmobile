import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../feedback/app_haptics.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../features/premium/data/store_service.dart';
import '../../features/premium/data/visitors_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_routes.dart';
import '../widgets/unread_badge.dart';
import '../../features/messages/data/chat_repository.dart';
import 'dart:io';

import '../config/app_config.dart';
import '../../features/discover/data/discover_repository.dart';
import '../../features/giftbox/data/giftbox_repository.dart';
import '../../features/auth/presentation/auth_controller.dart';

/// Bottom navigation with a prominent centre "drop a Giftbox" action.
/// The centre slot is not a branch — it pushes the creation flow above the
/// shell so the map keeps its state underneath.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    // Wakes the store listener with the app rather than with the first
    // paywall. An interrupted purchase — the app killed between Apple's sheet
    // and our server, an ask-to-buy approved overnight — arrives on the
    // purchase stream at launch, and a listener that only exists once
    // somebody opens a shop screen would leave that transaction undelivered
    // until they happened to.
    if (AppConfig.useLiveGiftboxes && (Platform.isIOS || Platform.isAndroid)) {
      ref.watch(storeServiceProvider);
    }

    return Scaffold(
      body: shell,
      extendBody: true,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: palette.surface,
          border: Border(top: BorderSide(color: palette.border)),
          boxShadow: [
            BoxShadow(
              color: palette.shadow,
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              children: [
                _NavItem(
                  icon: Icons.map_outlined,
                  activeIcon: Icons.map,
                  label: l10n.navMap,
                  selected: shell.currentIndex == 0,
                  onTap: () => _goBranch(context, ref, 0),
                ),
                _NavItem(
                  icon: Icons.search,
                  activeIcon: Icons.search,
                  label: l10n.navDiscover,
                  selected: shell.currentIndex == 1,
                  onTap: () => _goBranch(context, ref, 1),
                ),
                _CreateButton(
                  onTap: () => context.push(AppRoutes.createGiftbox),
                ),
                _NavItem(
                  icon: Icons.chat_bubble_outline,
                  activeIcon: Icons.chat_bubble,
                  label: l10n.navMessages,
                  selected: shell.currentIndex == 2,
                  badgeCount: ref.watch(totalUnreadProvider),
                  onTap: () => _goBranch(context, ref, 2),
                ),
                _NavItem(
                  icon: Icons.person_outline,
                  activeIcon: Icons.person,
                  label: l10n.navProfile,
                  selected: shell.currentIndex == 3,
                  onTap: () => _goBranch(context, ref, 3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Switches tab and refreshes what the tab shows.
  ///
  /// The tabs live in an IndexedStack, so a screen's initState runs exactly
  /// once — switching back to a tab shows whatever it held when you left.
  /// Entry is the moment the user expects fresh data, so the shell, which is
  /// the one place that knows a tab was entered, triggers the re-read. The
  /// map is deliberately left out: it refreshes itself on its own timer.
  void _goBranch(BuildContext context, WidgetRef ref, int index) {
    shell.goBranch(index, initialLocation: index == shell.currentIndex);

    switch (index) {
      case 1:
        // Discover deals from the far side of the map now, not from the near
        // one. Re-dealt on entry so the cards are not whatever was left over
        // from a session two days ago — the deck excludes anything already
        // paid for, so a stale one is a list of Giftboxes that no longer
        // exist.
        ref.invalidate(discoverDeckProvider);
      case 2:
        ref.read(conversationsProvider.notifier).refresh();
      case 3:
        ref.read(authControllerProvider.notifier).refreshUser();
        // The profile reads its own Giftboxes now; the map's answer no longer
        // contains them.
        ref.invalidate(myGiftboxesProvider);
        // And who has been round since. This is the number the tab is opened
        // to check, and it lives in an IndexedStack — without this it is
        // whatever it was when the app started.
        ref.invalidate(profileVisitorsProvider);
    }
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Shown over the icon. Zero draws nothing at all.
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected ? palette.primary : palette.mutedText;

    return Expanded(
      child: InkWell(
        // Changing tab is moving through a set, not committing to anything,
        // so it gets the lightest of the patterns.
        onTap: () {
          AppHaptics.selection();
          onTap();
        },
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // The badge sits on the icon and is allowed to overflow it, so a
            // three-character count does not push the label off centre.
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(selected ? activeIcon : icon, size: 22, color: color),
                if (badgeCount > 0)
                  Positioned(
                    right: -9,
                    top: -6,
                    child: UnreadBadge(count: badgeCount, size: 16),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateButton extends StatelessWidget {
  const _CreateButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Expanded(
      child: Center(
        child: Semantics(
          button: true,
          label: AppLocalizations.of(context).createGiftboxTitle,
          child: Material(
            color: palette.primary,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                AppHaptics.impact();
                onTap();
              },
              child: SizedBox(
                width: 46,
                height: 46,
                child: Icon(Icons.add, color: palette.onPrimary, size: 26),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
