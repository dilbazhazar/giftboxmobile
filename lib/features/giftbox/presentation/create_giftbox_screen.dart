import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/location/location_service.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/gift_glyph.dart';
import '../../../core/widgets/responsive.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/giftbox_repository.dart';
import '../domain/giftbox.dart';

/// Creation flow. There is deliberately no location picker, no map pin and no
/// category selector — see mvp.md §2.1 and §2.2.
class CreateGiftboxScreen extends ConsumerStatefulWidget {
  const CreateGiftboxScreen({super.key});

  @override
  ConsumerState<CreateGiftboxScreen> createState() =>
      _CreateGiftboxScreenState();
}

class _CreateGiftboxScreenState extends ConsumerState<CreateGiftboxScreen> {
  final _captionController = TextEditingController();

  /// One photo minimum, two maximum — see [Giftbox.maxMedia].
  final List<XFile> _media = [];
  bool _publishing = false;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickMedia({int? replaceIndex}) async {
    final l10n = AppLocalizations.of(context);
    final choice = await showAppActionSheet(
      context: context,
      title: l10n.media,
      cancelLabel: l10n.cancel,
      actions: [
        AppSheetAction(
          label: l10n.addPhoto,
          icon: Icons.photo_camera_outlined,
          value: 'camera',
        ),
        AppSheetAction(
          label: l10n.media,
          icon: Icons.photo_library_outlined,
          value: 'gallery',
        ),
      ],
    );
    if (choice == null) return;

    final picked = await ImagePicker().pickImage(
      source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 2000,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (replaceIndex != null && replaceIndex < _media.length) {
        _media[replaceIndex] = picked;
      } else if (_media.length < Giftbox.maxMedia) {
        _media.add(picked);
      }
    });
  }

  void _removeMedia(int index) => setState(() => _media.removeAt(index));

  Future<void> _publish() async {
    final l10n = AppLocalizations.of(context);
    final location = ref.read(currentLocationProvider).valueOrNull;

    if (location == null || location.status != LocationStatus.granted) {
      AppFeedback.warning(
        context,
        l10n.locationPermissionTitle,
        description: l10n.locationPermissionBody,
      );
      ref.invalidate(currentLocationProvider);
      return;
    }

    setState(() => _publishing = true);
    try {
      final caption = _captionController.text.trim();
      await ref
          .read(giftboxRepositoryProvider)
          .create(
            CreateGiftboxRequest(
              // Taken from the device at publish time — never from user input.
              latitude: location.latitude,
              longitude: location.longitude,
              caption: caption.isEmpty ? null : caption,
              localMediaPaths: [for (final file in _media) file.path],
            ),
          );
      // The new Giftbox lands on the profile, not on the map — the map
      // shows what other people left.
      ref.invalidate(myGiftboxesProvider);
      if (!mounted) return;
      context.go(AppRoutes.map);
      AppFeedback.success(context, l10n.giftboxDropped);
    } catch (_) {
      if (!mounted) return;
      setState(() => _publishing = false);
      AppFeedback.error(context, l10n.errorGeneric);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final canPublish = _media.length >= Giftbox.minMedia && !_publishing;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.createGiftboxTitle),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageWidth(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.page,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: _MediaSlot(
                              media: _media.isNotEmpty ? _media[0] : null,
                              label: l10n.addPhoto,
                              onTap: () => _pickMedia(
                                replaceIndex: _media.isNotEmpty ? 0 : null,
                              ),
                              onRemove: _media.isNotEmpty
                                  ? () => _removeMedia(0)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: _MediaSlot(
                              media: _media.length > 1 ? _media[1] : null,
                              label: l10n.addSecondPhoto,
                              // The second slot unlocks once the first is set.
                              onTap: _media.isEmpty
                                  ? null
                                  : () => _pickMedia(
                                      replaceIndex: _media.length > 1
                                          ? 1
                                          : null,
                                    ),
                              onRemove: _media.length > 1
                                  ? () => _removeMedia(1)
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.photoCountHint,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        l10n.messageOptional,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextField(
                        controller: _captionController,
                        maxLines: 3,
                        maxLength: 280,
                        textInputAction: TextInputAction.newline,
                        decoration: InputDecoration(
                          hintText: l10n.writeSomething,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _InfoRow(
                        icon: Icons.place_outlined,
                        title: l10n.location,
                        value: l10n.currentLocation,
                        // Locked on purpose: the location is immutable.
                        trailing: Icon(
                          Icons.lock_outline,
                          size: 18,
                          color: palette.mutedText,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 16,
                            color: palette.mutedText,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              l10n.locationImmutableNotice,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: palette.mutedText),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                ),
              ),
            ),
            PageWidth(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.sm,
                  AppSpacing.page,
                  AppSpacing.lg,
                ),
                child: ElevatedButton(
                  onPressed: canPublish ? _publish : null,
                  child: _publishing
                      ? SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: palette.onPrimary,
                          ),
                        )
                      : Text(l10n.dropGiftbox),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Portrait media slot. Giftbox photos are 1080x1920, so the picker preview
/// uses the same aspect ratio the viewer will see.
class _MediaSlot extends StatelessWidget {
  const _MediaSlot({
    required this.media,
    required this.label,
    required this.onTap,
    this.onRemove,
  });

  final XFile? media;
  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onTap != null;

    return AspectRatio(
      aspectRatio: 1080 / 1920,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: media == null
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      child: CustomPaint(
                        painter: _DashedBorderPainter(
                          color: enabled
                              ? palette.radiusStroke
                              : palette.border,
                          radius: AppRadius.lg,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Opacity(
                              opacity: enabled ? 1 : 0.4,
                              child: const GiftGlyph(size: 54),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                              ),
                              child: Text(
                                label,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: enabled
                                          ? palette.mutedText
                                          : palette.border,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Image.file(File(media!.path), fit: BoxFit.cover),
            ),
            if (media != null && onRemove != null)
              Positioned(
                top: AppSpacing.sm,
                right: AppSpacing.sm,
                child: Material(
                  color: Colors.black54,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onRemove,
                    child: const SizedBox(
                      width: 30,
                      height: 30,
                      child: Icon(Icons.close, size: 17, color: Colors.white),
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

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = color;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0.7, 0.7, size.width - 1.4, size.height - 1.4),
          Radius.circular(radius),
        ),
      );

    const dash = 7.0;
    const gap = 5.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(
            distance,
            (distance + dash).clamp(0, metric.length),
          ),
          paint,
        );
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color;
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: palette.mutedText),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: palette.mutedText),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
