import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/post_repository.dart';
import '../domain/post.dart';
import 'post_cropper_screen.dart';

/// Picking photos, cropping each to the one frame, and publishing.
///
/// Every photo goes through the cropper on its way in — there is no path from
/// the gallery straight to the upload, because that is what produces a grid of
/// mismatched tiles.
class CreatePostScreen extends ConsumerStatefulWidget {
  const CreatePostScreen({super.key});

  @override
  ConsumerState<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends ConsumerState<CreatePostScreen> {
  final List<Uint8List> _photos = [];
  final _caption = TextEditingController();
  bool _publishing = false;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  bool get _canPublish => _photos.length >= PostFormat.minMedia && !_publishing;

  Future<void> _add() async {
    final l10n = AppLocalizations.of(context);
    final remaining = PostFormat.maxMedia - _photos.length;
    if (remaining <= 0) return;

    final choice = await showAppActionSheet(
      context: context,
      title: l10n.addPhoto,
      cancelLabel: l10n.cancel,
      actions: [
        AppSheetAction(
          label: l10n.chooseFromGallery,
          icon: Icons.photo_library_outlined,
          value: 'gallery',
        ),
        AppSheetAction(
          label: l10n.takePhoto,
          icon: Icons.photo_camera_outlined,
          value: 'camera',
        ),
      ],
    );
    if (choice == null || !mounted) return;

    // The photo picker on both platforms grants access to exactly the files
    // the user chooses, so there is no library-wide permission to ask for and
    // no prompt to explain. Both stores prefer it that way.
    final picker = ImagePicker();
    final picked = <XFile>[];
    try {
      if (choice == 'camera') {
        final shot = await picker.pickImage(
          source: ImageSource.camera,
          maxWidth: 2400,
          imageQuality: 92,
        );
        if (shot != null) picked.add(shot);
      } else {
        final files = await picker.pickMultiImage(
          limit: remaining,
          maxWidth: 2400,
          imageQuality: 92,
        );
        picked.addAll(files.take(remaining));
      }
    } on PlatformException {
      if (mounted) AppFeedback.error(context, l10n.photoAccessDenied);
      return;
    }

    for (var i = 0; i < picked.length; i++) {
      final bytes = await picked[i].readAsBytes();
      if (!mounted) return;
      final cropped = await PostCropperScreen.open(
        context,
        bytes,
        index: i,
        total: picked.length,
      );
      // Backing out of the cropper drops that photo and keeps the rest: it is
      // a decision about one image, not about the whole batch.
      if (cropped != null) setState(() => _photos.add(cropped));
    }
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
    final palette = context.palette;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.newPost),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: l10n.cancel,
          onPressed: _publishing ? null : () => context.pop(),
        ),
        actions: [
          TextButton(
            onPressed: _canPublish ? _publish : null,
            child: _publishing
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.share),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.lg,
          AppSpacing.page,
          AppSpacing.xxxl,
        ),
        children: [
          SizedBox(
            height: 190,
            child: ReorderableListView.builder(
              scrollDirection: Axis.horizontal,
              buildDefaultDragHandles: false,
              padding: EdgeInsets.zero,
              footer: _photos.length < PostFormat.maxMedia
                  ? Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.sm),
                      child: _AddTile(onTap: _publishing ? null : _add),
                    )
                  : null,
              itemCount: _photos.length,
              onReorder: (from, to) => setState(() {
                if (to > from) to -= 1;
                _photos.insert(to, _photos.removeAt(from));
              }),
              itemBuilder: (context, i) => Padding(
                key: ValueKey(_photos[i]),
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: ReorderableDragStartListener(
                  index: i,
                  child: _PhotoTile(
                    bytes: _photos[i],
                    position: i,
                    onRemove: _publishing
                        ? null
                        : () => setState(() => _photos.removeAt(i)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _photos.length > 1 ? l10n.reorderPhotosHint : l10n.postPhotoHint,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
          ),
          const SizedBox(height: AppSpacing.xl),
          TextField(
            controller: _caption,
            enabled: !_publishing,
            maxLines: 6,
            minLines: 3,
            maxLength: PostFormat.maxCaptionLength,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: l10n.captionHint,
              alignLabelWithHint: true,
              // A 2200-character allowance does not need a counter ticking
              // under a two-word caption.
              counterText: '',
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.bytes,
    required this.position,
    this.onRemove,
  });

  final Uint8List bytes;
  final int position;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 190 * PostFormat.aspectRatio,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Image.memory(bytes, fit: BoxFit.cover),
            ),
          ),
          if (onRemove != null)
            Positioned(
              top: 6,
              right: 6,
              child: _RoundButton(icon: Icons.close, onTap: onRemove!),
            ),
          Positioned(
            left: 6,
            bottom: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                '${position + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    return Semantics(
      button: true,
      label: l10n.addPhoto,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          width: 190 * PostFormat.aspectRatio,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: palette.border),
            color: palette.surface,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_a_photo_outlined, color: palette.mutedText),
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.addPhoto,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.55),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Icon(icon, size: 16, color: Colors.white),
        ),
      ),
    );
  }
}
