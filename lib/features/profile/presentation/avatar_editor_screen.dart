import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../l10n/gen/app_localizations.dart';

/// Full-screen circular crop.
///
/// The viewport is the crop: whatever sits inside the circle is what gets
/// saved. Drag to position, pinch to zoom — no handles to drag, because a
/// fixed circular target needs none and handles would only invite the user to
/// aim for a shape they cannot have.
class AvatarEditorScreen extends StatefulWidget {
  const AvatarEditorScreen({super.key, required this.bytes});

  final Uint8List bytes;

  /// Resolves to the cropped square PNG, or `null` if the user backed out.
  static Future<Uint8List?> open(BuildContext context, Uint8List bytes) {
    return Navigator.of(context, rootNavigator: true).push<Uint8List>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => AvatarEditorScreen(bytes: bytes),
      ),
    );
  }

  @override
  State<AvatarEditorScreen> createState() => _AvatarEditorScreenState();
}

class _AvatarEditorScreenState extends State<AvatarEditorScreen> {
  /// Avatars are delivered at 512 at most; cropping larger just wastes bytes.
  static const int outputSize = 512;
  static const double maxScale = 5;

  final _controller = TransformationController();
  ui.Image? _image;
  bool _saving = false;
  double _scale = 1;

  @override
  void initState() {
    super.initState();
    _decode();
    _controller.addListener(_onTransform);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTransform);
    _controller.dispose();
    _image?.dispose();
    super.dispose();
  }

  Future<void> _decode() async {
    final codec = await ui.instantiateImageCodec(widget.bytes);
    final frame = await codec.getNextFrame();
    if (!mounted) {
      frame.image.dispose();
      return;
    }
    setState(() => _image = frame.image);
  }

  void _onTransform() {
    final scale = _controller.value.getMaxScaleOnAxis();
    if ((scale - _scale).abs() > 0.005) setState(() => _scale = scale);
  }

  /// Keeps the slider and the pinch gesture describing the same thing, by
  /// zooming about the centre of the viewport.
  void _setScale(double scale, double viewport) {
    final centre = viewport / 2;
    _controller.value = Matrix4.identity()
      ..translateByDouble(centre, centre, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-centre, -centre, 0, 1);
  }

  /// Source rectangle that makes the image cover a square viewport — the same
  /// framing the editor shows at rest, so what is previewed is what is saved.
  Rect _coverSource(ui.Image image) {
    final side = math.min(image.width, image.height).toDouble();
    return Rect.fromLTWH(
      (image.width - side) / 2,
      (image.height - side) / 2,
      side,
      side,
    );
  }

  Future<void> _save(double viewport) async {
    final image = _image;
    if (image == null || _saving) return;
    setState(() => _saving = true);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final output = outputSize.toDouble();

    // Reproduce the on-screen composition at output resolution: scale the
    // viewport up, then apply the user's pan and zoom exactly as shown.
    canvas.scale(output / viewport);
    canvas.transform(_controller.value.storage);
    canvas.drawImageRect(
      image,
      _coverSource(image),
      Rect.fromLTWH(0, 0, viewport, viewport),
      Paint()..filterQuality = FilterQuality.high,
    );

    final picture = recorder.endRecording();
    final cropped = await picture.toImage(outputSize, outputSize);
    final data = await cropped.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    cropped.dispose();

    if (!mounted) return;
    AppHaptics.impact();
    Navigator.of(context).pop(data?.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final size = MediaQuery.sizeOf(context);
    // A generous circle, but never so wide that the controls get squeezed.
    final viewport = math.min(size.width - AppSpacing.xxxl * 2, 340.0);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(
          l10n.adjustPhoto,
          style: const TextStyle(color: Colors.white, fontSize: 17),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: l10n.cancel,
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
        ),
      ),
      body: _image == null
          ? const Center(
              child: SizedBox.square(
                dimension: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white54,
                ),
              ),
            )
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: SizedBox.square(
                        dimension: viewport,
                        child: Stack(
                          children: [
                            ClipRect(
                              child: InteractiveViewer(
                                transformationController: _controller,
                                minScale: 1,
                                maxScale: maxScale,
                                // The crop must stay filled, so the image is
                                // not allowed to be dragged off the circle.
                                constrained: true,
                                clipBehavior: Clip.none,
                                child: SizedBox.square(
                                  dimension: viewport,
                                  child: RawImage(
                                    image: _image,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                            // Scrim with a circular hole: the frame is shown,
                            // never drawn over the part being kept.
                            IgnorePointer(
                              child: CustomPaint(
                                size: Size.square(viewport),
                                painter: const _CircleMaskPainter(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxl,
                    ),
                    child: Text(
                      l10n.adjustPhotoHint,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxl,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.photo_size_select_small,
                          color: Colors.white54,
                          size: 18,
                        ),
                        Expanded(
                          child: Semantics(
                            label: l10n.zoom,
                            child: Slider(
                              value: _scale.clamp(1, maxScale),
                              min: 1,
                              max: maxScale,
                              onChanged: _saving
                                  ? null
                                  : (value) => _setScale(value, viewport),
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.photo_size_select_large,
                          color: Colors.white54,
                          size: 22,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xxl,
                      0,
                      AppSpacing.xxl,
                      AppSpacing.xl,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: _saving
                                ? null
                                : () => Navigator.of(context).pop(),
                            style: TextButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                              foregroundColor: Colors.white70,
                            ),
                            child: Text(l10n.cancel),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: _saving ? null : () => _save(viewport),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size.fromHeight(52),
                            ),
                            child: _saving
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(l10n.save),
                          ),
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

class _CircleMaskPainter extends CustomPainter {
  const _CircleMaskPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Path()..addRect(Offset.zero & size);
    final hole = Path()
      ..addOval(
        Rect.fromCircle(
          center: size.center(Offset.zero),
          radius: size.width / 2,
        ),
      );

    canvas.drawPath(
      Path.combine(PathOperation.difference, outer, hole),
      Paint()..color = Colors.black.withValues(alpha: 0.62),
    );
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width / 2 - 0.75,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white54,
    );
  }

  @override
  bool shouldRepaint(_CircleMaskPainter oldDelegate) => false;
}
