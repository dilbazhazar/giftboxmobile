import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../premium/data/premium_controller.dart';
import '../../premium/presentation/premium_gate.dart';
import '../../premium/presentation/locked_face.dart';
import '../../../core/location/location_service.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/countdown.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_image.dart';
import '../../media/domain/media.dart';
import '../../../core/widgets/app_media_viewer.dart';
import '../../../core/widgets/gift_glyph.dart';
import '../../../core/widgets/responsive.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../friends/data/friendship_repository.dart';
import '../../friends/domain/friend_models.dart';
import '../data/giftbox_repository.dart';
import '../domain/giftbox.dart';
import '../../moderation/data/report_repository.dart';
import '../../moderation/presentation/report_sheet.dart';
import '../../friends/presentation/friends_screen.dart' show openChatWith;

/// Opening is a server decision. This provider performs the authoritative
/// `POST /giftboxes/{id}/open` call; an out-of-range or expired box surfaces
/// as an [AppException] and the UI renders the locked state.
final giftboxOpenProvider = FutureProvider.autoDispose.family<Giftbox, String>((
  ref,
  id,
) async {
  // Watched, not read: buying Premium on this very screen widens the reach
  // from 1 km to 30, and the refusal already cached here would otherwise
  // keep saying "too far" to somebody who has just paid to be close enough.
  // The screen had to be closed and reopened for the entitlement to count,
  // which reads as a purchase that did not work.
  ref.watch(accessRadiusProvider);

  final location = await ref.watch(currentLocationProvider.future);
  final giftbox = await ref
      .watch(giftboxRepositoryProvider)
      .open(id, latitude: location.latitude, longitude: location.longitude);

  // A Giftbox is found once. The server stops returning it the moment it has
  // been opened, so the map has to be re-read — otherwise it keeps a pin for
  // somewhere the user has already been, and any Giftbox underneath that pin
  // stays unreachable.
  if (!giftbox.isMine) ref.invalidate(nearbyGiftboxesProvider);

  return giftbox;
});

/// Metadata visible even when the box cannot be opened (distance, creator).
final giftboxSummaryProvider = FutureProvider.autoDispose
    .family<Giftbox, String>(
      (ref, id) => ref.watch(giftboxRepositoryProvider).byId(id),
    );

/// Media-first, edge to edge. The photo is centred at its own aspect ratio and
/// a blurred copy of it fills whatever is left, so there is never a slab of
/// empty black under the content.
class GiftboxDetailScreen extends ConsumerWidget {
  const GiftboxDetailScreen({super.key, required this.giftboxId});

  final String giftboxId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opened = ref.watch(giftboxOpenProvider(giftboxId));

    return Scaffold(
      backgroundColor: Colors.black,
      body: opened.when(
        loading: () => const _LoadingGiftbox(),
        data: (giftbox) => _OpenedGiftbox(giftbox: giftbox),
        error: (error, __) {
          final code = error is AppException ? error.code : null;
          return _LockedGiftbox(
            giftboxId: giftboxId,
            expired: code == AppErrorCodes.giftboxExpired,
          );
        },
      ),
    );
  }
}

class _LoadingGiftbox extends StatelessWidget {
  const _LoadingGiftbox();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox.square(
        dimension: 28,
        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54),
      ),
    );
  }
}

class _OpenedGiftbox extends ConsumerStatefulWidget {
  const _OpenedGiftbox({required this.giftbox});

  final Giftbox giftbox;

  @override
  ConsumerState<_OpenedGiftbox> createState() => _OpenedGiftboxState();
}

class _OpenedGiftboxState extends ConsumerState<_OpenedGiftbox> {
  final _pageController = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openViewer(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    AppHaptics.selection();
    showAppMediaViewer(
      context,
      sources: widget.giftbox.media,
      heroPrefix: 'giftbox-${widget.giftbox.id}',
      initialIndex: _index,
      closeLabel: l10n.closeViewer,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final giftbox = widget.giftbox;
    final media = giftbox.media;

    // The open screen is read directly, so its clock ticks faster than the
    // map's — still nowhere near per-second.
    final now = ref.watch(detailTickProvider).valueOrNull ?? DateTime.now();

    return Stack(
      fit: StackFit.expand,
      children: [
        // Blurred backdrop: fills the frame so the photo never floats on a
        // black void, and stays dark enough for white chrome to read.
        _Backdrop(source: media.isEmpty ? null : media[_index]),

        SafeArea(
          child: Column(
            children: [
              _TopChrome(giftbox: giftbox, index: _index, total: media.length),
              Expanded(
                child: PageWidth(
                  maxWidth: PageWidth.wideMaxWidth,
                  alignment: Alignment.center,
                  child: PageView.builder(
                    controller: _pageController,
                    physics: media.length > 1
                        ? const PageScrollPhysics()
                        : const NeverScrollableScrollPhysics(),
                    onPageChanged: (i) => setState(() => _index = i),
                    itemCount: media.isEmpty ? 1 : media.length,
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: media.isEmpty
                          ? const Center(child: GiftGlyph(size: 72))
                          : Semantics(
                              button: true,
                              label: l10n.openFullScreen,
                              child: GestureDetector(
                                onTap: () => _openViewer(context),
                                child: Hero(
                                  tag: 'giftbox-${giftbox.id}-$i',
                                  child: AppImage(
                                    media: media[i],
                                    // Uncropped: the whole photo, as sent.
                                    fit: BoxFit.contain,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.lg,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              if (media.length > 1) ...[
                const SizedBox(height: AppSpacing.md),
                _PageDots(count: media.length, index: _index),
              ],
              const SizedBox(height: AppSpacing.md),
              PageWidth(
                maxWidth: PageWidth.wideMaxWidth,
                alignment: Alignment.bottomCenter,
                child: _InfoPanel(giftbox: giftbox, now: now),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.source});

  final Media? source;

  @override
  Widget build(BuildContext context) {
    if (source == null) {
      return const ColoredBox(color: Color(0xFF0D0D0F));
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: 38, sigmaY: 38),
          child: AppImage(
            media: source,
            fit: BoxFit.cover,
            variant: MediaVariant.giftboxThumbnail,
          ),
        ),
        const ColoredBox(color: Color(0xB3000000)),
      ],
    );
  }
}

class _TopChrome extends ConsumerWidget {
  const _TopChrome({
    required this.giftbox,
    required this.index,
    required this.total,
  });

  final Giftbox giftbox;
  final int index;
  final int total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          _GlassButton(
            icon: Icons.arrow_back,
            label: l10n.closeViewer,
            onTap: () => context.pop(),
          ),
          const Spacer(),
          // Reporting needs the content to have been seen, so the flag only
          // exists on an opened box — and never on your own.
          if (!giftbox.isMine)
            _GlassButton(
              icon: Icons.flag,
              label: l10n.report,
              tint: context.palette.error,
              onTap: () => _report(context, ref, giftbox),
            ),
        ],
      ),
    );
  }

  Future<void> _report(
    BuildContext context,
    WidgetRef ref,
    Giftbox giftbox,
  ) async {
    final l10n = AppLocalizations.of(context);

    final filed = await showReportSheet(
      context,
      ref,
      target: ReportTarget.giftbox,
      targetId: giftbox.id,
      title: l10n.reportGiftboxTitle,
    );
    if (!filed || !context.mounted) return;

    // The server stops showing it to whoever reported it, so the map has to
    // be re-read; leaving the detail screen open on content the user has just
    // flagged would be the one outcome they did not want.
    ref.invalidate(nearbyGiftboxesProvider);
    if (context.mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.tint,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: Material(
          color: Colors.black.withValues(alpha: 0.4),
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(icon, color: tint ?? Colors.white, size: 21),
            ),
          ),
        ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            height: 6,
            width: i == index ? 18 : 6,
            decoration: BoxDecoration(
              color: i == index ? Colors.white : Colors.white38,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
      ],
    );
  }
}

/// Creator, message, remaining time and the two things you can do about it.
class _InfoPanel extends ConsumerWidget {
  const _InfoPanel({required this.giftbox, required this.now});

  final Giftbox giftbox;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context);
    final progress = Countdown.progress(
      createdAt: giftbox.createdAt,
      expiresAt: giftbox.expiresAt,
      now: now,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Tapping the creator opens their profile; there is no separate
              // "view profile" button competing for space.
              Expanded(
                child: Semantics(
                  button: true,
                  label: l10n.viewProfile,
                  child: GestureDetector(
                    // The creator's own profile, not the tab that belongs to you —
                    // pushing a shell branch from here landed on a grey screen.
                    onTap: () =>
                        context.push(AppRoutes.person(giftbox.creator.id)),
                    child: Row(
                      children: [
                        UserAvatar(
                          media: giftbox.creator.avatar,
                          fallbackLabel: giftbox.creator.username,
                          size: 40,
                          isPremium: giftbox.isPremiumCreator,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // The name, and no badge beside it. The avatar
                              // already wears the star; a second mark on the
                              // same person in the same row is the app saying
                              // the same thing twice and trusting neither.
                              Text(
                                giftbox.isMine
                                    ? l10n.yourGiftbox
                                    : (giftbox.creator.displayName
                                                  ?.trim()
                                                  .isNotEmpty ??
                                              false
                                          ? giftbox.creator.displayName!
                                          : giftbox.creator.username),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              // The handle under the name, quiet: it is what
                              // somebody checks to be sure, not what they read
                              // to recognise. The time it was dropped rides on
                              // the same line rather than taking a third.
                              Text(
                                '@${giftbox.creator.username} · '
                                '${l10n.droppedAgo(Formatters.ago(giftbox.createdAt, locale))}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(color: palette.mutedText),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // No Spacer. The countdown is a fixed width and the name is
              // however long somebody's name is, so the name is what gives:
              // with a Spacer between them the chip was pushed off the right
              // edge and "23 sa 37 dk kaldı" arrived as "23 sa 37 dk kald".
              const SizedBox(width: AppSpacing.sm),
              _RemainingChip(progress: progress, giftbox: giftbox, now: now),
            ],
          ),

          if (giftbox.caption != null && giftbox.caption!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              giftbox.caption!,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],

          if (giftbox.isMine) ...[
            const SizedBox(height: AppSpacing.lg),
            _ViewerSummary(giftbox: giftbox),
          ] else ...[
            const SizedBox(height: AppSpacing.xl),
            _Actions(giftbox: giftbox),
          ],
        ],
      ),
    );
  }
}

class _RemainingChip extends StatelessWidget {
  const _RemainingChip({
    required this.progress,
    required this.giftbox,
    required this.now,
  });

  final double progress;
  final Giftbox giftbox;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final locale = Localizations.localeOf(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: palette.surface2,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GiftboxCountdownMark(progress: progress, size: 18),
          const SizedBox(width: 7),
          Text(
            // Human units, never a raw hh:mm:ss counter.
            l10n.timeLeft(
              Formatters.remaining(giftbox.expiresAt.difference(now), locale),
            ),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: palette.text,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewerSummary extends StatelessWidget {
  const _ViewerSummary({required this.giftbox});

  final Giftbox giftbox;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    if (giftbox.viewers.isEmpty) {
      return Text(
        l10n.noViewsYet,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
      );
    }

    // The count is the owner's either way. Only the faces are behind the wall,
    // and tapping goes to the screen that says so rather than doing nothing.
    return InkWell(
      onTap: () => context.push(AppRoutes.giftboxViewers(giftbox.id)),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(Icons.visibility_outlined, size: 17, color: palette.text),
            const SizedBox(width: AppSpacing.sm),
            Text(
              l10n.viewCount(giftbox.viewCount),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const Spacer(),
            if (giftbox.viewersLocked)
              LockedFaceRow(
                shown: giftbox.viewers.length.clamp(0, 3),
                hidden: (giftbox.viewCount - 3).clamp(0, 99),
                size: 26,
              )
            else
              SizedBox(
                height: 26,
                width: 26 + (giftbox.viewers.length - 1).clamp(0, 3) * 18,
                child: Stack(
                  children: [
                    for (var i = 0; i < giftbox.viewers.length.clamp(0, 4); i++)
                      Positioned(
                        left: i * 18,
                        child: UserAvatar(
                          media: giftbox.viewers[i].avatar,
                          fallbackLabel: giftbox.viewers[i].username,
                          size: 26,
                          borderColor: palette.background,
                          borderWidth: 2,
                          isPremium: giftbox.viewers[i].isPremium,
                          // These overlap each other. A badge at 26px would
                          // land under the next face and read as a smudge.
                          showPremiumTick: false,
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(width: AppSpacing.sm),
            Icon(Icons.arrow_forward_ios, size: 13, color: palette.mutedText),
          ],
        ),
      ),
    );
  }
}

/// Message and friendship, with the friendship button reflecting the real
/// relationship state rather than a single "add" affordance.
class _Actions extends ConsumerWidget {
  const _Actions({required this.giftbox});

  final Giftbox giftbox;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    // Seeded from what the server said for *this* open: the relationship
    // rides on every Giftbox response, so the button starts from today's
    // truth, not from whatever a previous screen cached.
    final key = (userId: giftbox.creator.id, seed: giftbox.creator.state);
    final friendship = ref.watch(friendshipProvider(key));

    final (icon, label, enabled) = switch (friendship.state) {
      FriendshipState.none => (Icons.person_add_alt_1, l10n.addFriend, true),
      // A pending request reads as time passing, not as "add again".
      FriendshipState.pendingOutgoing => (
        Icons.hourglass_top_rounded,
        l10n.requestPending,
        false,
      ),
      FriendshipState.pendingIncoming => (
        Icons.mark_email_unread_outlined,
        l10n.accept,
        true,
      ),
      FriendshipState.friends => (
        Icons.people_alt_rounded,
        l10n.alreadyFriends,
        false,
      ),
      FriendshipState.blocked => (Icons.block, l10n.blocked, false),
    };

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            // The thread with this person, opened on demand. It used to push a
            // fixture id left over from the mock data, which landed on a
            // conversation that does not exist — no name, no photo, and every
            // send refused.
            onPressed: () => openChatWith(context, ref, giftbox.creator.id),
            icon: const Icon(Icons.chat_bubble_outline, size: 19),
            label: Text(l10n.sendMessage),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              foregroundColor: palette.text,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: enabled && !friendship.isBusy
                ? () => _sendRequest(context, ref, key)
                : null,
            icon: friendship.isBusy
                ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: palette.onPrimary,
                    ),
                  )
                : Icon(icon, size: 19),
            label: Text(label),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _sendRequest(
    BuildContext context,
    WidgetRef ref,
    ({String userId, FriendshipState seed}) key,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(friendshipProvider(key).notifier).sendRequest(key.userId);
      if (!context.mounted) return;
      AppFeedback.success(context, l10n.friendRequestSent);
    } on AppException catch (e) {
      if (!context.mounted) return;
      // A limit is not a failure to retry. Telling somebody to try again when
      // they are out of requests is telling them to fail again.
      if (LimitNotice.show(context, e.code)) return;
      AppFeedback.error(
        context,
        l10n.friendRequestFailed,
        description: l10n.friendRequestRetry,
      );
    } catch (_) {
      if (!context.mounted) return;
      // The optimistic state has already rolled back; say why.
      AppFeedback.error(
        context,
        l10n.friendRequestFailed,
        description: l10n.friendRequestRetry,
      );
    }
  }
}

class _LockedGiftbox extends ConsumerWidget {
  const _LockedGiftbox({required this.giftboxId, required this.expired});

  final String giftboxId;
  final bool expired;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final summary = ref.watch(giftboxSummaryProvider(giftboxId)).valueOrNull;
    final radius = ref.watch(accessRadiusProvider);

    return ColoredBox(
      color: palette.background,
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: l10n.closeViewer,
                  onPressed: () => context.pop(),
                ),
              ),
            ),
            Expanded(
              child: PageWidth(
                alignment: Alignment.center,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: palette.surface2,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: GiftGlyph(
                            size: 60,
                            colors: GiftGlyphColors.muted,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      Text(
                        expired ? l10n.giftboxDetail : l10n.outOfRange,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.accessAreaInfo,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                      if (summary != null && !expired) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          '${Formatters.distance(summary.distanceMeters)} / '
                          '${Formatters.distance(radius)}',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(color: palette.primary),
                        ),
                      ],
                      // The map only ever shows what a subscription could
                      // open, so a locked pin is always within premium's
                      // reach. Offered to anybody who has not already paid —
                      // for them the answer is to walk, and selling them what
                      // they own would read as a bug.
                      if (summary != null &&
                          !expired &&
                          !ref.watch(isPremiumProvider) &&
                          summary.distanceMeters <= AccessRadius.premium) ...[
                        const SizedBox(height: AppSpacing.xl),
                        PremiumGate(
                          label: l10n.unlockWithPremium(
                            Formatters.distance(AccessRadius.premium),
                          ),
                          dense: true,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xxl),
                      OutlinedButton.icon(
                        onPressed: () =>
                            ref.invalidate(giftboxOpenProvider(giftboxId)),
                        icon: const Icon(Icons.refresh, size: 18),
                        label: Text(l10n.retry),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
