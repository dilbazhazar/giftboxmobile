
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

import '../../../core/feedback/app_haptics.dart';
import 'camera_screen.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../l10n/gen/app_localizations.dart';

/// What the picker hands back.
class PickedPhotos {
  const PickedPhotos(this.files);

  /// In the order they were chosen, which is the order they will appear.
  final List<Uint8List> files;
}

/// The gallery, as a grid with the choice shown above it.
///
/// The system sheet asks for nothing and needs no permission, which is why it
/// was here first. It also shows nothing: you tap, a sheet covers the app, you
/// come back and hope. Every app people already use puts the picture they are
/// choosing directly above the grid, so the choice is made while looking at
/// the result rather than after it.
///
/// The cost is honest: this needs read access to the library, and on iOS that
/// may be "selected photos only", which is handled rather than argued with.
class PhotoPickerScreen extends StatefulWidget {
  const PhotoPickerScreen({
    super.key,
    required this.title,
    required this.maxSelection,
    this.aspectRatio = 1,
  });

  final String title;

  /// How many may be taken. One turns the multi-select toggle off entirely,
  /// because a control that can only ever be in one state is furniture.
  final int maxSelection;

  /// The shape of the preview, matching whatever the photos become later.
  final double aspectRatio;

  @override
  State<PhotoPickerScreen> createState() => _PhotoPickerScreenState();
}

class _PhotoPickerScreenState extends State<PhotoPickerScreen> {
  static const _pageSize = 120;
  static const _columns = 4;

  final _scroll = ScrollController();

  List<AssetPathEntity> _albums = const [];
  AssetPathEntity? _album;
  final List<AssetEntity> _assets = [];

  /// Chosen, in order. The index in this list is the badge number.
  final List<AssetEntity> _selected = [];

  AssetEntity? _preview;
  Uint8List? _previewBytes;

  bool _multi = false;
  bool _loading = true;
  bool _loadingMore = false;
  bool _exhausted = false;
  bool _denied = false;
  bool _busy = false;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _open();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final permission = await PhotoManager.requestPermissionExtend();

    // Limited access counts as access. On iOS somebody can grant a handful of
    // photos rather than the library, and refusing to show those would be the
    // app arguing with a choice it asked them to make.
    if (!permission.hasAccess) {
      if (mounted) setState(() => _denied = true);
      return;
    }

    final albums = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      onlyAll: false,
    );
    if (!mounted) return;
    if (albums.isEmpty) {
      setState(() => _loading = false);
      return;
    }

    setState(() {
      _albums = albums;
      _album = albums.first;
    });
    await _loadPage(reset: true);
  }

  Future<void> _loadPage({bool reset = false}) async {
    final album = _album;
    if (album == null || _loadingMore) return;

    setState(() => _loadingMore = true);
    if (reset) {
      _page = 0;
      _exhausted = false;
      _assets.clear();
    }

    final batch = await album.getAssetListPaged(page: _page, size: _pageSize);
    if (!mounted) return;

    setState(() {
      _assets.addAll(batch);
      _page += 1;
      _exhausted = batch.length < _pageSize;
      _loading = false;
      _loadingMore = false;
    });

    if (reset && _assets.isNotEmpty) _choose(_assets.first, silent: true);
  }

  void _onScroll() {
    if (_exhausted || _loadingMore) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 600) {
      _loadPage();
    }
  }

  Future<void> _choose(AssetEntity asset, {bool silent = false}) async {
    if (!silent) AppHaptics.selection();

    setState(() {
      _preview = asset;
      _previewBytes = null;
    });

    // Big enough to fill the preview on any phone, small enough not to stall
    // the tap. The full file is only read when the picker is done.
    final bytes = await asset.thumbnailDataWithSize(
      const ThumbnailSize(1200, 1200),
      quality: 90,
    );
    if (!mounted || _preview != asset) return;
    setState(() => _previewBytes = bytes);
  }

  void _toggle(AssetEntity asset) {
    AppHaptics.selection();
    setState(() {
      if (_selected.remove(asset)) return;
      if (_selected.length >= widget.maxSelection) return;
      _selected.add(asset);
    });
    _choose(asset, silent: true);
  }

  void _tap(AssetEntity asset) {
    if (_multi) {
      _toggle(asset);
      return;
    }
    _choose(asset);
  }

  /// Opens the camera and, if it comes back with a photo, that is the answer.
  ///
  /// It does not join the grid or the selection. Somebody who has just taken a
  /// picture has made their choice; putting it back in a list to be chosen
  /// again is a step that exists only because the code was easier that way.
  Future<void> _camera() async {
    AppHaptics.selection();
    final shot = await CameraScreen.open(
      context,
      aspectRatio: widget.aspectRatio,
    );
    if (!mounted || shot == null) return;
    Navigator.of(context).pop(PickedPhotos([shot]));
  }

  Future<void> _done() async {
    final chosen = _multi
        ? _selected
        : [if (_preview != null) _preview!];
    if (chosen.isEmpty || _busy) return;

    setState(() => _busy = true);
    final files = <Uint8List>[];
    for (final asset in chosen) {
      // The original, not a thumbnail: this is what gets cropped and uploaded.
      final bytes = await asset.originBytes ?? await asset.thumbnailDataWithSize(
        const ThumbnailSize(2400, 2400),
        quality: 95,
      );
      if (bytes != null) files.add(bytes);
    }

    if (!mounted) return;
    setState(() => _busy = false);
    Navigator.of(context).pop(PickedPhotos(files));
  }

  /// The photo on its own, whole, over everything.
  ///
  /// The preview is capped so the grid stays reachable, and a cap means a tall
  /// photo is shown cropped. This is where you check the part that was cut off
  /// — which for a portrait Giftbox photo is most of it.
  void _expand() {
    final bytes = _previewBytes;
    if (bytes == null) return;

    showDialog<void>(
      context: context,
      barrierColor: Colors.black,
      builder: (context) => GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                maxScale: 4,
                child: Center(
                  child: Image.memory(bytes, fit: BoxFit.contain),
                ),
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: SafeArea(
                child: _GlassButton(
                  icon: Icons.close,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _canvas,
        body: SafeArea(
          child: Column(
            children: [
              _TopBar(
                title: widget.title,
                onClose: () => Navigator.of(context).pop(),
                onNext: _hasChoice && !_busy ? _done : null,
                busy: _busy,
                nextLabel: l10n.pickerNext,
              ),
              if (_denied)
                Expanded(
                  child: _Denied(
                    onSettings: PhotoManager.openSetting,
                    onCamera: _camera,
                  ),
                )
              else if (_loading)
                const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                Expanded(
                  child: Stack(
                    children: [
                      _body(l10n),
                      Positioned(
                        left: AppSpacing.lg,
                        bottom: AppSpacing.lg,
                        child: _CameraButton(onTap: _camera),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool get _hasChoice => _multi ? _selected.isNotEmpty : _preview != null;

  Widget _body(AppLocalizations l10n) {
    return CustomScrollView(
      controller: _scroll,
      slivers: [
        SliverToBoxAdapter(
          child: _Preview(
            bytes: _previewBytes,
            aspectRatio: widget.aspectRatio,
            onExpand: _previewBytes == null ? null : _expand,
          ),
        ),
        SliverToBoxAdapter(
          child: _AlbumBar(
            album: _album,
            albums: _albums,
            onPick: (album) {
              setState(() => _album = album);
              _loadPage(reset: true);
            },
            // One photo means there is nothing to toggle between.
            multi: widget.maxSelection > 1 ? _multi : null,
            onToggleMulti: () {
              AppHaptics.tap();
              setState(() {
                _multi = !_multi;
                if (_multi && _preview != null && _selected.isEmpty) {
                  _selected.add(_preview!);
                } else if (!_multi) {
                  _selected.clear();
                }
              });
            },
          ),
        ),
        SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _columns,
            crossAxisSpacing: 1.5,
            mainAxisSpacing: 1.5,
          ),
          delegate: SliverChildBuilderDelegate((context, i) {
            final asset = _assets[i];
            final order = _selected.indexOf(asset);
            return _Tile(
              asset: asset,
              selectedOrder: order < 0 ? null : order + 1,
              showsCircle: _multi,
              current: asset == _preview,
              onTap: () => _tap(asset),
              onLongPress: () => _choose(asset),
            );
          }, childCount: _assets.length),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
      ],
    );
  }
}

/// The page's ground. Deliberately not the app's dark surface: a picker is a
/// place to look at pictures, and anything but near-black competes with them.
const _canvas = Color(0xFF0A0A0B);

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.onClose,
    required this.onNext,
    required this.busy,
    required this.nextLabel,
  });

  final String title;
  final VoidCallback onClose;
  final VoidCallback? onNext;
  final bool busy;
  final String nextLabel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.md),
              child: _GlassButton(icon: Icons.close, onTap: onClose),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: busy
                  ? const Padding(
                      padding: EdgeInsets.only(right: AppSpacing.md),
                      child: SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      ),
                    )
                  : TextButton(
                      onPressed: onNext,
                      child: Text(
                        nextLabel,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: onNext == null
                              ? _accent.withValues(alpha: 0.35)
                              : _accent,
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The one blue in the app, and only here: it is the colour every phone uses
/// for "the thing you came to do", and a picker is not the place to be novel.
const _accent = Color(0xFF3B9BFF);

class _GlassButton extends StatelessWidget {
  const _GlassButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.12),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 20, color: Colors.white),
        ),
      ),
    );
  }
}

/// The way to the camera, floating over the grid.
///
/// Over rather than in it: a tile in the first cell scrolls away with the
/// gallery, and the one control that always works is the one that must not.
class _CameraButton extends StatelessWidget {
  const _CameraButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).takePhoto,
      child: Material(
        color: const Color(0xE6222226),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: const SizedBox(
            width: 58,
            height: 58,
            child: Icon(
              Icons.photo_camera_rounded,
              size: 28,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({
    required this.bytes,
    required this.aspectRatio,
    required this.onExpand,
  });

  final Uint8List? bytes;
  final double aspectRatio;
  final VoidCallback? onExpand;

  /// The most of the screen the preview may take.
  ///
  /// A square photo on a tall phone happens to leave room underneath. A 9:16
  /// one does not: at its true aspect it is taller than the screen, so the
  /// grid was there and simply could not be reached. The picture is worth more
  /// space than the grid, but not all of it.
  static const _maxFraction = 0.46;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final natural = size.width / aspectRatio;
    final height = natural.clamp(0.0, size.height * _maxFraction);
    final cropped = natural > height + 1;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            color: const Color(0xFF141416),
            child: bytes == null
                ? const Center(
                    child: SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : Image.memory(
                    bytes!,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  ),
          ),

          // Only when there is something to expand *to*. A button that opens
          // the same picture at the same size is a button that teaches people
          // to stop pressing buttons.
          if (onExpand != null && cropped)
            Positioned(
              right: AppSpacing.md,
              bottom: AppSpacing.md,
              child: _GlassButton(
                icon: Icons.open_in_full,
                onTap: onExpand!,
              ),
            ),
        ],
      ),
    );
  }
}

class _AlbumBar extends StatelessWidget {
  const _AlbumBar({
    required this.album,
    required this.albums,
    required this.onPick,
    required this.multi,
    required this.onToggleMulti,
  });

  final AssetPathEntity? album;
  final List<AssetPathEntity> albums;
  final ValueChanged<AssetPathEntity> onPick;

  /// Null when there is nothing to toggle.
  final bool? multi;
  final VoidCallback onToggleMulti;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Row(
        // The album name takes what it needs and the toggle sits hard against
        // the right edge, opposite it, rather than trailing after it.
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: InkWell(
              onTap: albums.length < 2 ? null : () => _pickAlbum(context),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      album?.name ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (albums.length > 1)
                    const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Icon(
                        Icons.expand_more,
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const Spacer(),
          if (multi != null)
            _GlassButton(
              icon: multi! ? Icons.filter_none : Icons.photo_library_outlined,
              onTap: onToggleMulti,
            ),
        ],
      ),
    );
  }

  Future<void> _pickAlbum(BuildContext context) async {
    final chosen = await showModalBottomSheet<AssetPathEntity>(
      context: context,
      backgroundColor: const Color(0xFF16161A),
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final option in albums)
              ListTile(
                title: Text(
                  option.name,
                  style: const TextStyle(color: Colors.white),
                ),
                trailing: option.id == album?.id
                    ? const Icon(Icons.check, color: _accent, size: 20)
                    : null,
                onTap: () => Navigator.of(context).pop(option),
              ),
          ],
        ),
      ),
    );
    if (chosen != null) onPick(chosen);
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.asset,
    required this.selectedOrder,
    required this.showsCircle,
    required this.current,
    required this.onTap,
    required this.onLongPress,
  });

  final AssetEntity asset;
  final int? selectedOrder;
  final bool showsCircle;
  final bool current;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AssetEntityImage(
            asset,
            isOriginal: false,
            thumbnailSize: const ThumbnailSize.square(300),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                const ColoredBox(color: Color(0xFF1C1C20)),
          ),

          // Dimmed while it is one of the chosen, the way every gallery does
          // it: the tile reads as spent rather than merely ticked.
          if (selectedOrder != null)
            const ColoredBox(color: Color(0x66000000)),

          // The one being previewed, when there is no numbering to say so.
          if (current && !showsCircle)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2.5),
              ),
            ),

          if (showsCircle)
            Positioned(
              top: 6,
              right: 6,
              child: _SelectionCircle(order: selectedOrder),
            ),
        ],
      ),
    );
  }
}

class _SelectionCircle extends StatelessWidget {
  const _SelectionCircle({required this.order});

  final int? order;

  @override
  Widget build(BuildContext context) {
    final chosen = order != null;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: chosen ? Colors.white : Colors.black.withValues(alpha: 0.28),
        border: Border.all(
          color: chosen ? Colors.white : Colors.white.withValues(alpha: 0.85),
          width: 1.6,
        ),
      ),
      child: chosen
          ? Text(
              '$order',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            )
          : null,
    );
  }
}

class _Denied extends StatelessWidget {
  const _Denied({required this.onSettings, required this.onCamera});

  final VoidCallback onSettings;
  final VoidCallback onCamera;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.photo_library_outlined,
            size: 44,
            color: Colors.white38,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.photoAccessTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.photoAccessBody,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.4,
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            onPressed: onSettings,
            child: Text(l10n.openSettings),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Refusing the library is not refusing the camera, and there is no
          // reason a person who said no to one should be stuck.
          TextButton.icon(
            onPressed: onCamera,
            icon: const Icon(Icons.photo_camera_rounded, size: 18),
            label: Text(l10n.takePhoto),
            style: TextButton.styleFrom(foregroundColor: Colors.white),
          ),
        ],
      ),
    );
  }
}
