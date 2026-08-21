import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/visitors_repository.dart';

/// The footprint, with how many people have followed it.
///
/// The number is on the icon rather than inside the screen because it is the
/// reason to open the screen. Free accounts see a question mark instead — not
/// a zero, which would be a lie, and not the real figure, which is the thing
/// being sold. A question mark is honest about both.
class VisitorsButton extends ConsumerWidget {
  const VisitorsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final visitors = ref.watch(profileVisitorsProvider).valueOrNull;

    // Nothing at all until the first person looks. A badge that says "?" over
    // an empty list is a tease with nothing behind it.
    final hasAny = (visitors?.uniqueVisitors ?? 0) > 0;
    final locked = visitors?.locked ?? true;

    return Semantics(
      button: true,
      label: l10n.visitors,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          IconButton(
            icon: Icon(Icons.hiking_outlined, size: 26, color: palette.text),
            tooltip: l10n.visitors,
            onPressed: () => context.push(AppRoutes.visitors),
          ),
          if (hasAny)
            Positioned(
              right: 2,
              top: 2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  // The app's own colour, not the premium purple: the badge is
                  // about the reader's profile, and only the number inside it
                  // is about what they have paid for.
                  color: palette.primary,
                  border: Border.all(color: palette.background, width: 1.5),
                ),
                child: Text(
                  locked ? '?' : '${visitors!.uniqueVisitors}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: palette.onPrimary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The colour a locked badge borrows when it needs to say "paid".
const visitorsLockedAccent = AppColors.premium;
