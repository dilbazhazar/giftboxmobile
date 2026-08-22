import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../media/presentation/compose_scaffold.dart';
import '../../media/presentation/photo_picker_screen.dart';
import '../data/post_repository.dart';
import '../domain/post.dart';
import 'post_cropper_screen.dart';

/// Picking photos, cropping each to the one frame, and publishing.
///
/// Three steps in the order people already know: choose from a grid with the
/// choice shown above it, crop, then write. It used to be one screen with an
/// "add photo" button that opened a system sheet — which works, and looks like
/// a form. The photos are the content; the caption is the afterthought, and the
/// layout now says so.
///
/// Every photo still goes through the cropper on its way in. There is no path
/// from the gallery straight to the upload, because that is what produces a
/// grid of mismatched tiles.
class CreatePostScreen extends ConsumerStatefulWidget {
  const CreatePostScreen({super.key});

  @override
  ConsumerState<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends ConsumerState<CreatePostScreen> {
  final List<Uint8List> _photos = [];
  final _caption = TextEditingController();
  bool _publishing = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    // Straight into the grid. Landing on an empty compose screen and being
    // asked to press "add photo" is a step that exists only because it was
    // easier to build.
    WidgetsBinding.instance.addPostFrameCallback((_) => _pick());
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  bool get _canPublish => _photos.length >= PostFormat.minMedia && !_publishing;

  /// Opens the grid.
  ///
  /// [replace] is what "back" means: the grid opens on a fresh choice rather
  /// than adding to the one already made. Backing out of it keeps what was
  /// there, so changing your mind and then changing it back costs nothing.
  Future<void> _pick({bool replace = false}) async {
    final l10n = AppLocalizations.of(context);
    final remaining = replace
        ? PostFormat.maxMedia
        : PostFormat.maxMedia - _photos.length;
    if (remaining <= 0) return;

    final picked = await Navigator.of(context).push<PickedPhotos>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PhotoPickerScreen(
          title: l10n.newPost,
          maxSelection: remaining,
          aspectRatio: PostFormat.aspectRatio,
        ),
      ),
    );

    if (!mounted) return;

    // Backing out of the picker with nothing chosen, on the way in, means
    // there was never a post: close rather than leaving an empty page.
    if (picked == null || picked.files.isEmpty) {
      if (!_started && _photos.isEmpty && mounted) context.pop();
      return;
    }

    setState(() {
      _started = true;
      if (replace) _photos.clear();
    });

    for (var i = 0; i < picked.files.length; i++) {
      if (!mounted) return;
      final cropped = await PostCropperScreen.open(
        context,
        picked.files[i],
        index: i,
        total: picked.files.length,
      );
      // Backing out of the cropper drops that photo and keeps the rest: it is
      // a decision about one image, not about the whole batch.
      if (cropped != null) setState(() => _photos.add(cropped));
    }

    if (mounted && _photos.isEmpty) context.pop();
  }

  void _remove(int index) {
    setState(() => _photos.removeAt(index));
    // Emptying the strip used to leave a spinner with nothing behind it.
    if (_photos.isEmpty) _pick();
  }

  Future<void> _publish() async {
    if (!_canPublish) return;
    final l10n = AppLocalizations.of(context);
    final router = GoRouter.of(context);

    setState(() => _publishing = true);
    try {
      await ref
          .read(postRepositoryProvider)
          .create(photos: _photos, caption: _caption.text.trim());

      final me = ref.read(currentUserProvider);
      if (me != null) {
        // The wall and the profile's post count both have to catch up.
        await ref.read(postWallProvider(me.id).notifier).refresh();
        await ref.read(authControllerProvider.notifier).refreshUser();
      }

      if (!mounted) return;
      AppFeedback.success(context, l10n.postShared);
      router.pop();
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _publishing = false);
      AppFeedback.error(context, _messageFor(e, l10n));
    } catch (_) {
      if (!mounted) return;
      setState(() => _publishing = false);
      AppFeedback.error(context, l10n.errorGeneric);
    }
  }

  /// The daily cap is a rule, so it is explained in words rather than shown as
  /// a generic failure.
  String _messageFor(AppException e, AppLocalizations l10n) => switch (e.code) {
    'POST_DAILY_LIMIT' => l10n.postDailyLimitReached(PostFormat.dailyLimit),
    'POST_ASPECT_INVALID' => l10n.postAspectInvalid,
    'RATE_LIMITED' => l10n.postTooFast,
    _ => l10n.errorGeneric,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    // Before the picker has answered there is nothing to compose. A blank
    // dark page for a moment beats a form with nothing in it.
    if (_photos.isEmpty) {
      return const Scaffold(
        backgroundColor: composeCanvas,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return ComposeScaffold(
      title: l10n.newPost,
      photos: _photos,
      aspectRatio: PostFormat.aspectRatio,
      actionLabel: l10n.share,
      busy: _publishing,
      onAction: _canPublish ? _publish : null,
      // Back goes to the grid, not out of the flow.
      onBack: _publishing ? null : () => _pick(replace: true),
      children: [
        ComposeField(
          controller: _caption,
          hint: l10n.addCaption,
          enabled: !_publishing,
          maxLength: PostFormat.maxCaptionLength,
        ),
        const SizedBox(height: AppSpacing.lg),
        _PhotoStrip(
          photos: _photos,
          onAdd: _photos.length < PostFormat.maxMedia && !_publishing
              ? _pick
              : null,
          onRemove: _publishing ? null : _remove,
          onReorder: _publishing
              ? null
              : (from, to) => setState(() {
                  if (to > from) to -= 1;
                  _photos.insert(to, _photos.removeAt(from));
                }),
        ),
        const SizedBox(height: AppSpacing.sm),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          child: Text(
            _photos.length > 1 ? l10n.reorderPhotosHint : l10n.postPhotoHint,
            style: const TextStyle(fontSize: 12, color: Colors.white38),
          ),
        ),
      ],
    );
  }
}

/// The chosen photos as small tiles, for reordering and removing.
///
/// Separate from the big preview above: that one answers "what will this look
/// like", this one answers "what is in it and in what order". Trying to do
/// both in one strip is what made the old screen read as a file list.
class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({
    required this.photos,
    required this.onAdd,
    required this.onRemove,
    required this.onReorder,
  });

  final List<Uint8List> photos;
  final VoidCallback? onAdd;
  final ValueChanged<int>? onRemove;
  final void Function(int from, int to)? onReorder;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 74,
      // Pinned to the right, and still in order. Reversing the list would put
      // it on the right too and renumber the carousel while it was there.
      child: Align(
        alignment: Alignment.centerRight,
        child: ReorderableListView.builder(
          shrinkWrap: true,
          scrollDirection: Axis.horizontal,
          buildDefaultDragHandles: false,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
          onReorder: onReorder ?? (_, __) {},
          footer: onAdd == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.sm),
                  child: _AddTile(onTap: onAdd!),
                ),
          itemCount: photos.length,
          itemBuilder: (context, i) => Padding(
            key: ValueKey(photos[i]),
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: ReorderableDragStartListener(
              index: i,
              child: _StripTile(
                bytes: photos[i],
                onRemove: onRemove == null ? null : () => onRemove!(i),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StripTile extends StatelessWidget {
  const _StripTile({required this.bytes, required this.onRemove});

  final Uint8List bytes;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 62,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Image.memory(
              bytes,
              width: 62,
              height: 74,
              fit: BoxFit.cover,
            ),
          ),
          if (onRemove != null)
            Positioned(
              top: -4,
              right: -4,
              child: GestureDetector(
                onTap: onRemove,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withValues(alpha: 0.75),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Icon(Icons.close, size: 13, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 62,
        height: 74,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.md),
          color: Colors.white.withValues(alpha: 0.06),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: const Icon(Icons.add, color: Colors.white70),
      ),
    );
  }
}
