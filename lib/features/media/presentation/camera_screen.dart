import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/feedback/app_haptics.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../l10n/gen/app_localizations.dart';

/// Taking the photo, in the shape it is going to be.
///
/// The system camera returns whatever the phone feels like and leaves the
/// cropping until afterwards, which means people frame a picture and then
/// discover half of it was never going to be in the post. Here the frame is
/// drawn while they are framing: the part that will be kept is bright, the
/// rest is dimmed, and what comes back is already cut to it.
///
/// The flash on the front camera is the screen. There is no lamp on that side
/// of any phone, and going white for a moment is what every app does instead —
/// it is not a trick, it is the only light available.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key, required this.aspectRatio});

  /// What the photo will be. 4:5 for a Post, 9:16 for a Giftbox.
  final double aspectRatio;

  /// Opens the camera and returns the photo, already cut to [aspectRatio].
  static Future<Uint8List?> open(
    BuildContext context, {
    required double aspectRatio,
  }) => Navigator.of(context).push<Uint8List>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => CameraScreen(aspectRatio: aspectRatio),
    ),
  );

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription> _cameras = const [];
  int _index = 0;

  bool _flash = false;
  bool _busy = false;
  bool _denied = false;

  /// The white sheet that stands in for a front-facing lamp.
  bool _screenFlash = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    // The camera is a shared piece of hardware. Holding it while the app is in
    // the background is how another app finds it unavailable.
    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      _open(_index);
    }
  }

  Future<void> _start() async {
    try {
      _cameras = await availableCameras();
    } on CameraException {
      if (mounted) setState(() => _denied = true);
      return;
    }
    if (_cameras.isEmpty) {
      if (mounted) setState(() => _denied = true);
      return;
    }

    // Front first. Somebody who opened the camera from a social app is far
    // more often pointing it at themselves.
    _index = _cameras.indexWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
    );
    if (_index < 0) _index = 0;

    await _open(_index);
  }

  Future<void> _open(int index) async {
    final previous = _controller;
    _controller = null;
    await previous?.dispose();

    final controller = CameraController(
      _cameras[index],
      ResolutionPreset.veryHigh,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await controller.initialize();
      await controller.setFlashMode(FlashMode.off);
    } on CameraException {
      if (mounted) setState(() => _denied = true);
      return;
    }

    if (!mounted) {
      await controller.dispose();
      return;
    }
    setState(() {
      _index = index;
      _controller = controller;
    });
  }

  bool get _isFront =>
      _cameras.isNotEmpty &&
      _cameras[_index].lensDirection == CameraLensDirection.front;

  Future<void> _flip() async {
    if (_cameras.length < 2 || _busy) return;
    AppHaptics.selection();
    await _open((_index + 1) % _cameras.length);
  }

  Future<void> _toggleFlash() async {
    AppHaptics.tap();
    setState(() => _flash = !_flash);

    // The back camera has a lamp; the front one has the screen. Setting a
    // flash mode on a lens that has no lamp throws on some phones, so it is
    // only ever set on the one that does.
    if (!_isFront) {
      await _controller?.setFlashMode(
        _flash ? FlashMode.always : FlashMode.off,
      );
    }
  }

  Future<void> _shoot() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _busy) return;

    setState(() => _busy = true);
    AppHaptics.impact();

    // The screen going white is the front camera's flash. It has to be up
    // before the shutter and down after, and long enough that the sensor sees
    // it — a frame or two is not enough.
    if (_flash && _isFront) {
      setState(() => _screenFlash = true);
      await Future<void>.delayed(const Duration(milliseconds: 260));
    }

    try {
      final shot = await controller.takePicture();
      final raw = await shot.readAsBytes();
      final cut = await _crop(raw, widget.aspectRatio, mirror: _isFront);

      if (!mounted) return;
      Navigator.of(context).pop(cut);
    } on CameraException {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _screenFlash = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = _controller;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (_denied)
              _Denied(message: l10n.cameraUnavailable)
            else if (controller == null || !controller.value.isInitialized)
              const Center(child: CircularProgressIndicator())
            else
              _Viewfinder(
                controller: controller,
                aspectRatio: widget.aspectRatio,
              ),

            if (_screenFlash) const ColoredBox(color: Colors.white),

            SafeArea(
              child: Column(
                children: [
                  _TopBar(
                    onClose: () => Navigator.of(context).pop(),
                    flash: _flash,
                    onFlash: _denied ? null : _toggleFlash,
                  ),
                  const Spacer(),
                  _BottomBar(
                    onGallery: () => Navigator.of(context).pop(),
                    onShoot: _denied || _busy ? null : _shoot,
                    onFlip: _cameras.length < 2 || _busy ? null : _flip,
                    busy: _busy,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The preview, with everything outside the frame dimmed.
///
/// The camera hands back a picture the shape of its sensor, which is never the
/// shape of a Post. Rather than crop afterwards and surprise somebody, the part
/// that will survive is the part that is lit.
class _Viewfinder extends StatelessWidget {
  const _Viewfinder({required this.controller, required this.aspectRatio});

  final CameraController controller;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final frame = width / aspectRatio;
        final top = ((height - frame) / 2).clamp(0.0, height);

        return Stack(
          fit: StackFit.expand,
          children: [
            // Filled rather than fitted: a letterboxed preview would show
            // black bars that are not part of the answer, and the dimming
            // below is what explains the edges instead.
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: controller.value.previewSize?.height ?? width,
                height: controller.value.previewSize?.width ?? height,
                child: CameraPreview(controller),
              ),
            ),

            // Two shades over the parts that will be cut away. Dark enough to
            // read as outside, light enough that somebody can still see what
            // they are about to lose.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: top,
              child: const ColoredBox(color: Color(0x8C000000)),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: (height - frame - top).clamp(0.0, height),
              child: const ColoredBox(color: Color(0x8C000000)),
            ),
          ],
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.onClose,
    required this.flash,
    required this.onFlash,
  });

  final VoidCallback onClose;
  final bool flash;
  final VoidCallback? onFlash;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.lg,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _PlainIcon(
            icon: Icons.close,
            label: l10n.cancel,
            onTap: onClose,
            size: 30,
          ),
          _PlainIcon(
            // Off is the struck-through bolt, so the state is legible without
            // having to remember which way round it was.
            icon: flash ? Icons.flash_on : Icons.flash_off,
            label: l10n.cameraFlash,
            onTap: onFlash,
            size: 30,
          ),
          // Nothing on the right. There was a settings gear here in the app
          // this is modelled on; there is nothing behind it worth a control.
          const SizedBox(width: 30),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.onGallery,
    required this.onShoot,
    required this.onFlip,
    required this.busy,
  });

  final VoidCallback onGallery;
  final VoidCallback? onShoot;
  final VoidCallback? onFlip;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xxl,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _Round(
            icon: Icons.photo_library_outlined,
            label: l10n.chooseFromGallery,
            onTap: onGallery,
          ),
          _Shutter(onTap: onShoot, busy: busy),
          _Round(
            icon: Icons.cameraswitch_outlined,
            label: l10n.cameraFlip,
            onTap: onFlip,
          ),
        ],
      ),
    );
  }
}

class _Shutter extends StatelessWidget {
  const _Shutter({required this.onTap, required this.busy});

  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).takePhoto,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
          ),
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: busy ? Colors.white54 : Colors.white,
              ),
              child: busy
                  ? const Padding(
                      padding: EdgeInsets.all(18),
                      child: CircularProgressIndicator(strokeWidth: 2.4),
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _Round extends StatelessWidget {
  const _Round({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Opacity(
        opacity: onTap == null ? 0.35 : 1,
        child: Material(
          color: Colors.white.withValues(alpha: 0.16),
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(icon, size: 24, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlainIcon extends StatelessWidget {
  const _PlainIcon({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.size,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            icon,
            size: size,
            color: Colors.white.withValues(alpha: onTap == null ? 0.4 : 1),
            shadows: const [Shadow(color: Colors.black54, blurRadius: 6)],
          ),
        ),
      ),
    );
  }
}

class _Denied extends StatelessWidget {
  const _Denied({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.photo_camera_outlined,
            size: 44,
            color: Colors.white38,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.4,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Cuts the shot down to the frame that was shown, centred.
///
/// The dimming promised a particular rectangle. Returning the sensor's whole
/// picture and cropping it somewhere else later would make that promise a lie,
/// so the cut happens here, against the same aspect the viewfinder drew.
///
/// [mirror] flips a front-camera shot back the way it was previewed. Phones
/// hand back the unmirrored frame, which is what the lens saw and not what the
/// person was looking at while they framed it.
Future<Uint8List> _crop(
  Uint8List raw,
  double aspectRatio, {
  required bool mirror,
}) async {
  final decoded = await ui.instantiateImageCodec(raw);
  final frame = await decoded.getNextFrame();
  final source = frame.image;

  final sourceAspect = source.width / source.height;
  late final double width;
  late final double height;

  if (sourceAspect > aspectRatio) {
    // Too wide: keep the full height and take the middle.
    height = source.height.toDouble();
    width = height * aspectRatio;
  } else {
    width = source.width.toDouble();
    height = width / aspectRatio;
  }

  final left = (source.width - width) / 2;
  final top = (source.height - height) / 2;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  if (mirror) {
    canvas
      ..translate(width, 0)
      ..scale(-1, 1);
  }

  canvas.drawImageRect(
    source,
    Rect.fromLTWH(left, top, width, height),
    Rect.fromLTWH(0, 0, width, height),
    Paint()..filterQuality = FilterQuality.high,
  );

  final picture = recorder.endRecording();
  final cut = await picture.toImage(width.round(), height.round());
  final bytes = await cut.toByteData(format: ui.ImageByteFormat.png);

  source.dispose();
  cut.dispose();
  picture.dispose();

  return bytes!.buffer.asUint8List();
}
