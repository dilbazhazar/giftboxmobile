import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_media_viewer.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../media/domain/media.dart';
import 'avatar_actions.dart';

/// Hero tag for a profile photo, so the avatar and its full-screen view are
/// the same object moving rather than two pictures cross-fading.
///
/// Scoped by [owner] because two screens can hold the same person's avatar,
/// and Flutter refuses duplicate tags in one transition.
String avatarHeroPrefix(String owner) => 'avatar-$owner';

/// Opens a profile photo full screen.
///
/// Everyone's photo can be enlarged; only your own carries the edit action.
/// When you have no photo yet there is nothing to enlarge, so tapping your own
/// empty avatar goes straight to choosing one instead of opening a black
/// screen — the intent behind the tap is not ambiguous.
Future<void> showAvatarViewer(
  BuildContext context, {
  required Media? media,
  required String heroPrefix,
  bool isMine = false,
  WidgetRef? ref,
}) async {
  assert(
    !isMine || ref != null,
    'Editing your own photo needs a ref to write it back through.',
  );
  final l10n = AppLocalizations.of(context);

  if (media == null) {
    if (isMine && ref != null) await showAvatarActions(context, ref);
    return;
  }

  await showAppMediaViewer(
    context,
    sources: [media],
    heroPrefix: heroPrefix,
    closeLabel: l10n.closeViewer,
    action: isMine && ref != null
        ? AppMediaAction(
            icon: Icons.edit_outlined,
            label: l10n.edit,
            onPressed: (viewerContext) async {
              final before = media.id;
              await showAvatarActions(viewerContext, ref);
              if (!viewerContext.mounted) return;

              // The viewer is holding the photo it was opened with. Once that
              // photo has been replaced or removed, it is showing something
              // that no longer exists, so it steps aside for the profile.
              final now = ref.read(currentUserProvider)?.avatar;
              if (now?.id != before) Navigator.of(viewerContext).pop();
            },
          )
        : null,
  );
}
