import 'dart:io';

import 'package:flutter/material.dart';
import '../../media/presentation/photo_picker_screen.dart';
import '../../media/presentation/compose_scaffold.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/location/location_service.dart';
import '../../../core/location/city_lookup.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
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
  final List<Uint8List> _media = [];
  bool _publishing = false;

  @override
  void initState() {
    super.initState();
    // Straight into the grid, the same as a Post. Landing on an empty form and
    // being asked to press a dashed square is a step that existed because it
    // was easier to build.
    WidgetsBinding.instance.addPostFrameCallback((_) => _pickMedia());
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  /// Opens the grid.
  ///
  /// [replace] is what "back" means: a fresh choice rather than an addition to
  /// the one already made. Backing out keeps what was there.
  Future<void> _pickMedia({bool replace = false}) async {
    final l10n = AppLocalizations.of(context);
    final remaining = replace
        ? Giftbox.maxMedia
        : Giftbox.maxMedia - _media.length;
    if (remaining <= 0) return;

    final picked = await Navigator.of(context).push<PickedPhotos>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PhotoPickerScreen(
          title: l10n.createGiftboxTitle,
          maxSelection: remaining,
          // Portrait, because that is the shape a Giftbox is opened in.
          aspectRatio: giftboxAspect,
        ),
      ),
    );

    if (!mounted) return;

    // Backing out of the grid leaves the flow — whether it was opened on the
    // way in or by pressing back from the compose page. Otherwise a second
    // press of back does nothing at all.
    if (picked == null || picked.files.isEmpty) {
      if (mounted) context.pop();
      return;
    }

    setState(() {
      if (replace) _media.clear();
      _media.addAll(picked.files.take(remaining));
    });
  }

  void _removeMedia(int index) {
    setState(() => _media.removeAt(index));
    // Nothing left to compose. Sitting on a spinner forever is what it did
    // before; the grid is where somebody who just deleted everything wants to
    // be anyway.
    if (_media.isEmpty) _pickMedia();
  }

  /// The bytes on disk, because the upload takes paths.
  ///
  /// Written under the system temp directory and left there: the OS clears it,
  /// and holding them open until the upload finishes is the only reason they
  /// exist.
  Future<List<String>> _spill() async {
    final directory = await Directory.systemTemp.createTemp('giftbox');
    final paths = <String>[];
    for (var i = 0; i < _media.length; i++) {
      final file = File('${directory.path}/$i.jpg');
      await file.writeAsBytes(_media[i]);
      paths.add(file.path);
    }
    return paths;
  }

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
      // Asked for alongside the upload rather than before it, and its failure
      // is not this screen's problem: Discover falls back to a distance when
      // there is no town, and nobody should be stopped from leaving a Giftbox
      // because a geocoder was busy.
      final city = await const CityLookup().of(
        location.latitude,
        location.longitude,
      );
      await ref
          .read(giftboxRepositoryProvider)
          .create(
            CreateGiftboxRequest(
              // Taken from the device at publish time — never from user input.
              latitude: location.latitude,
              longitude: location.longitude,
              caption: caption.isEmpty ? null : caption,
              city: city,
              localMediaPaths: await _spill(),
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
    final canPublish = _media.length >= Giftbox.minMedia && !_publishing;

    // Before the picker has answered there is nothing to compose.
    if (_media.isEmpty) {
      return const Scaffold(
        backgroundColor: composeCanvas,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return ComposeScaffold(
      title: l10n.createGiftboxTitle,
      photos: _media,
      aspectRatio: giftboxAspect,
      actionLabel: l10n.dropAction,
      busy: _publishing,
      onAction: canPublish ? _publish : null,
      // Back goes to the grid, not out of the flow. Losing a caption and
      // two chosen photos because you wanted to swap one of them is the kind
      // of thing people only forgive once.
      onBack: _publishing ? null : () => _pickMedia(replace: true),
      children: [
        ComposeField(
          controller: _captionController,
          hint: l10n.writeSomething,
          enabled: !_publishing,
          maxLength: 280,
          minLines: 2,
          maxLines: 6,
        ),
        const SizedBox(height: AppSpacing.lg),
        _Strip(
          photos: _media,
          onAdd: _media.length < Giftbox.maxMedia && !_publishing
              ? _pickMedia
              : null,
          onRemove: _publishing ? null : _removeMedia,
        ),
        const SizedBox(height: AppSpacing.sm),
        _Note(text: l10n.photoCountHint),
        const SizedBox(height: AppSpacing.xl),

        // Where it lands, said plainly rather than as a field. The location is
        // taken from the device at publish time; drawing it as an input would
        // invite somebody to try changing it.
        _Locked(
          icon: Icons.place_outlined,
          title: l10n.location,
          value: l10n.currentLocation,
        ),
        const SizedBox(height: AppSpacing.md),
        _Note(text: l10n.locationImmutableNotice, icon: Icons.info_outline),
      ],
    );
  }
}

/// 1080x1920 is what a Giftbox photo becomes, so it is previewed that way.
const giftboxAspect = 9 / 16;

class _Strip extends StatelessWidget {
  const _Strip({
    required this.photos,
    required this.onAdd,
    required this.onRemove,
  });

  final List<Uint8List> photos;
  final VoidCallback? onAdd;
  final ValueChanged<int>? onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 74,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        children: [
          for (var i = 0; i < photos.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: SizedBox(
                width: 46,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Image.memory(
                        photos[i],
                        width: 46,
                        height: 74,
                        fit: BoxFit.cover,
                      ),
                    ),
                    if (onRemove != null)
                      Positioned(
                        top: -4,
                        right: -4,
                        child: GestureDetector(
                          onTap: () => onRemove!(i),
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
                            child: const Icon(
                              Icons.close,
                              size: 13,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (onAdd != null)
            GestureDetector(
              onTap: onAdd,
              child: Container(
                width: 46,
                height: 74,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  color: Colors.white.withValues(alpha: 0.06),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                  ),
                ),
                child: const Icon(Icons.add, color: Colors.white70),
              ),
            ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: Colors.white38),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                height: 1.35,
                color: Colors.white38,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Locked extends StatelessWidget {
  const _Locked({required this.icon, required this.title, required this.value});

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          color: Colors.white.withValues(alpha: 0.05),
        ),
        child: Row(
          children: [
            Icon(icon, size: 19, color: Colors.white70),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 11, color: Colors.white38),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.lock_outline, size: 17, color: Colors.white38),
          ],
        ),
      ),
    );
  }
}
