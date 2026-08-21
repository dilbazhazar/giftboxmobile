import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_refresh.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../moderation/data/report_repository.dart';
import '../../moderation/presentation/report_sheet.dart';
import '../data/post_repository.dart';
import '../domain/post.dart';
import 'post_card.dart';

/// One Post, opened from a grid.
///
/// The like state is read from and written to the author's wall rather than
/// held here, so a heart filled on this screen is already filled on the grid
/// behind it. Only when the wall has no copy — a link opened cold — does this
/// screen fetch the Post on its own.
class PostDetailScreen extends ConsumerStatefulWidget {
  const PostDetailScreen({
    super.key,
    required this.authorId,
    required this.postId,
  });

  final String authorId;
  final String postId;

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  Post? _standalone;
  Object? _error;
  bool _fetching = false;

  Post? _fromWall() {
    final page = ref.watch(postWallProvider(widget.authorId)).valueOrNull;
    for (final post in page?.items ?? const <Post>[]) {
      if (post.id == widget.postId) return post;
    }
    return null;
  }

  Future<void> _fetch() async {
    if (_fetching) return;
    _fetching = true;
    try {
      final post = await ref.read(postRepositoryProvider).byId(widget.postId);
      if (mounted) setState(() => _standalone = post);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      _fetching = false;
    }
  }

  Future<void> _setLike(Post post, bool liked) async {
    final wall = ref.read(postWallProvider(widget.authorId).notifier);
    if (_standalone == null) {
      try {
        await wall.setLike(post.id, liked: liked);
      } catch (_) {
        if (mounted) {
          AppFeedback.error(context, AppLocalizations.of(context).errorGeneric);
        }
      }
      return;
    }

    // The standalone copy keeps its own optimistic state, rolled back the same
    // way the wall rolls its own back.
    final before = _standalone!;
    setState(
      () => _standalone = before.copyWith(
        likedByMe: liked,
        likeCount: (before.likeCount + (liked ? 1 : -1)).clamp(0, 1 << 30),
      ),
    );
    try {
      final result = await ref
          .read(postRepositoryProvider)
          .setLike(post.id, liked: liked);
      if (!mounted) return;
      setState(
        () => _standalone = before.copyWith(
          likedByMe: result.likedByMe,
          likeCount: result.likeCount,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _standalone = before);
      AppFeedback.error(context, AppLocalizations.of(context).errorGeneric);
    }
  }

  Future<void> _menu(Post post) async {
    final l10n = AppLocalizations.of(context);

    if (!post.isMine) {
      await showReportSheet(
        context,
        ref,
        target: ReportTarget.post,
        targetId: post.id,
        title: l10n.reportPostTitle,
      );
      return;
    }

    final choice = await showAppActionSheet(
      context: context,
      title: l10n.postOptions,
      cancelLabel: l10n.cancel,
      actions: [
        AppSheetAction(
          label: l10n.deletePost,
          icon: Icons.delete_outline,
          value: 'delete',
          destructive: true,
        ),
      ],
    );
    if (choice != 'delete' || !mounted) return;

    final confirmed = await showAppConfirm(
      context: context,
      icon: Icons.delete_outline,
      title: l10n.deletePostTitle,
      message: l10n.deletePostBody,
      confirmLabel: l10n.delete,
      cancelLabel: l10n.cancel,
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    final router = GoRouter.of(context);
    try {
      await ref.read(postRepositoryProvider).delete(post.id);
      ref.read(postWallProvider(widget.authorId).notifier).remove(post.id);
      // The profile's post count is part of what just changed.
      await ref.read(authControllerProvider.notifier).refreshUser();
      if (!mounted) return;
      AppFeedback.success(context, l10n.postDeleted);
      router.pop();
    } catch (_) {
      if (mounted) AppFeedback.error(context, l10n.errorGeneric);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final post = _fromWall() ?? _standalone;

    if (post == null && _error == null) {
      // Nothing in the wall and nothing fetched yet: ask, once.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _standalone == null) _fetch();
      });
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.post)),
      body: post == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : EmptyState(
                      icon: Icons.image_not_supported_outlined,
                      title: l10n.postUnavailable,
                      body: l10n.postUnavailableBody,
                    ),
            )
          : AppRefresh(
              onRefresh: () =>
                  ref.read(postWallProvider(widget.authorId).notifier).refresh(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  ColoredBox(
                    color: palette.background,
                    child: PostCard(
                      post: post,
                      onLikeChanged: (liked) => _setLike(post, liked),
                      onAuthorTap: () => post.isMine
                          ? context.go(AppRoutes.profile)
                          : context.push(AppRoutes.person(post.author.id)),
                      onMenu: () => _menu(post),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
