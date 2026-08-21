import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../media/domain/media.dart';
import '../domain/post.dart';

/// One Post, drawn the way a photo post is drawn everywhere.
///
/// The layout is deliberately the familiar one — author top-left, photo in a
/// fixed frame, actions bottom-left, caption under them. People already know
/// how to read it, and inventing a different arrangement would cost that for
/// nothing.
///
/// Liking happens two ways and they are not the same gesture. The button
/// toggles: tapping a filled heart takes the like back. A double tap on the
/// photo only ever adds one — double-tapping something you already like is
/// enthusiasm, not a retraction — and it plays the same animation either way,
/// so the gesture always feels like it landed.
class PostCard extends StatefulWidget {
  const PostCard({
    super.key,
    required this.post,
    required this.onLikeChanged,
    required this.onAuthorTap,
    required this.onMenu,
  });

  final Post post;

  /// Called with the state the user asked for, never with a toggle.
  final void Function(bool liked) onLikeChanged;

  final VoidCallback onAuthorTap;
  final VoidCallback onMenu;

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> with TickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );

  int _page = 0;

  @override
  void dispose() {
    _burst.dispose();
    _pop.dispose();
    super.dispose();
  }

  void _doubleTap() {
    // The burst plays whether or not the like is new: a gesture that
    // sometimes does nothing visible reads as a gesture that did not register.
    _burst.forward(from: 0);
    if (widget.post.likedByMe) return;

    _pop.forward(from: 0);
    AppHaptics.impact();
    widget.onLikeChanged(true);
  }

  void _tapHeart() {
    final liked = !widget.post.likedByMe;
    if (liked) _pop.forward(from: 0);
    AppHaptics.selection();
    widget.onLikeChanged(liked);
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Header(
          post: post,
          onAuthorTap: widget.onAuthorTap,
          onMenu: widget.onMenu,
        ),
        AspectRatio(
          aspectRatio: PostFormat.aspectRatio,
          child: GestureDetector(
            onDoubleTap: _doubleTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: palette.surface,
                  child: post.media.length == 1
                      ? AppImage(
                          media: post.media.first,
                          variant: MediaVariant.postFull,
                        )
                      : PageView.builder(
                          itemCount: post.media.length,
                          onPageChanged: (i) => setState(() => _page = i),
                          itemBuilder: (context, i) => AppImage(
                            media: post.media[i],
                            variant: MediaVariant.postFull,
                          ),
                        ),
                ),
                if (post.hasCarousel)
                  Positioned(
                    top: AppSpacing.sm,
                    right: AppSpacing.sm,
                    child: _Pill(text: '${_page + 1}/${post.media.length}'),
                  ),
                IgnorePointer(child: _HeartBurst(controller: _burst)),
              ],
            ),
          ),
        ),
        if (post.hasCarousel) ...[
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: _Dots(count: post.media.length, active: _page),
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            0,
          ),
          child: Row(
            children: [
              _LikeButton(
                liked: post.likedByMe,
                pop: _pop,
                onTap: _tapHeart,
                semanticLabel: post.likedByMe ? l10n.unlike : l10n.like,
              ),
              const SizedBox(width: AppSpacing.xs),
              if (post.likeCount > 0)
                Text(
                  '${post.likeCount}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
        if (post.caption != null && post.caption!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              0,
            ),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: post.author.username,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(text: '  '),
                  TextSpan(text: post.caption),
                ],
              ),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          child: Text(
            Formatters.shortAgo(post.createdAt, locale),
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: palette.mutedText),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.post,
    required this.onAuthorTap,
    required this.onMenu,
  });

  final Post post;
  final VoidCallback onAuthorTap;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onAuthorTap,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    UserAvatar(
                      media: post.author.avatar,
                      fallbackLabel: post.author.name,
                      size: 34,
                      isPremium: post.author.isPremium,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        post.author.username,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            // Someone else's photo gets the flag directly — reporting is the
            // one thing a stranger might need in a hurry, and burying it in a
            // menu costs seconds that matter. Your own gets the menu, because
            // there is nothing to report and there is something to delete.
            icon: Icon(
              post.isMine ? Icons.more_horiz : Icons.flag_outlined,
              color: palette.text,
            ),
            tooltip: post.isMine ? l10n.more : l10n.report,
            onPressed: onMenu,
          ),
        ],
      ),
    );
  }
}

/// The heart that fills the moment a like lands, not when the server answers.
class _LikeButton extends StatelessWidget {
  const _LikeButton({
    required this.liked,
    required this.pop,
    required this.onTap,
    required this.semanticLabel,
  });

  final bool liked;
  final AnimationController pop;
  final VoidCallback onTap;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkResponse(
        onTap: onTap,
        radius: 26,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: ScaleTransition(
            // Overshoot and settle: the same shape as the burst over the
            // photo, so a double tap reads as one event in two places.
            scale: Tween<double>(begin: 1, end: 1.35).animate(
              CurvedAnimation(parent: pop, curve: Curves.elasticOut),
            ),
            child: Icon(
              liked ? Icons.favorite : Icons.favorite_border,
              size: 27,
              color: liked ? const Color(0xFFED4956) : palette.text,
            ),
          ),
        ),
      ),
    );
  }
}

/// The heart that swells over the photo on a double tap.
class _HeartBurst extends StatelessWidget {
  const _HeartBurst({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, child) {
          final t = controller.value;
          if (t == 0) return const SizedBox.shrink();

          // In fast, hold, out slow — the timing that makes it feel like a
          // stamp rather than a fade.
          final scale = t < 0.25
              ? Curves.easeOutBack.transform(t / 0.25) * 1.05
              : 1.05 - (t - 0.25) / 0.75 * 0.1;
          final opacity = t < 0.2
              ? t / 0.2
              : t < 0.6
              ? 1.0
              : 1 - (t - 0.6) / 0.4;

          return Opacity(
            opacity: opacity.clamp(0, 1),
            child: Transform.scale(scale: scale, child: child),
          );
        },
        child: const Icon(
          Icons.favorite,
          size: 108,
          color: Colors.white,
          shadows: [Shadow(color: Colors.black38, blurRadius: 18)],
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.active});

  final int count;
  final int active;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i == active
                  ? palette.primary
                  : palette.mutedText.withValues(alpha: 0.35),
            ),
          ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
