import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/post.dart';

/// Full-screen 4:5 crop, one photo at a time.
///
/// The viewport is the crop: what sits inside the frame is what gets
/// published. Drag to position, pinch to zoom — there are no handles, because
/// the frame is fixed and handles would only invite the user to aim for a
/// shape they cannot have.
///
/// This is where "every Post is the same shape" becomes true. Letting the
/// picker hand raw camera output straight to the upload is what produces a
/// grid of mismatched tiles.
class PostCropperScreen extends StatefulWidget {
  const PostCropperScreen({
    super.key,
    required this.bytes,
    this.index,
    this.total,
  });

  final Uint8List bytes;

  /// Position in a multi-photo run, for the "2 / 5" hint.
  final int? index;
  final int? total;

  /// Resolves to the cropped JPEG, or `null` if the user backed out.
  static Future<Uint8List?> open(
    BuildContext context,
    Uint8List bytes, {
    int? index,
    int? total,
  }) {
    return Navigator.of(context, rootNavigator: true).push<Uint8List>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            PostCropperScreen(bytes: bytes, index: index, total: total),
      ),
    );
  }

  @override
  State<PostCropperScreen> createState() => _PostCropperScreenState();
}

class _PostCropperScreenState extends State<PostCropperScreen> {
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
  /// zooming about the centre of the frame.
  void _setScale(double scale, Size viewport) {
    final centre = viewport.center(Offset.zero);
    _controller.value = Matrix4.identity()
      ..translateByDouble(centre.dx, centre.dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-centre.dx, -centre.dy, 0, 1);
  }

  /// Source rectangle that makes the image cover a 4:5 frame — the same
  /// framing shown at rest, so what is previewed is what is published.
  Rect _coverSource(ui.Image image) {
    final width = image.width.toDouble();
    final height = image.height.toDouble();

    if (width / height > PostFormat.aspectRatio) {
      final kept = height * PostFormat.aspectRatio;
      return Rect.fromLTWH((width - kept) / 2, 0, kept, height);
    }
    final kept = width / PostFormat.aspectRatio;
    return Rect.fromLTWH(0, (height - kept) / 2, width, kept);
  }

  Future<void> _save(Size viewport) async {
    final image = _image;
    if (image == null || _saving) return;
    setState(() => _saving = true);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Reproduce the on-screen composition at output resolution: scale the
    // frame up, then apply the user's pan and zoom exactly as shown.
    canvas.scale(PostFormat.outputWidth / viewport.width);
    canvas.transform(_controller.value.storage);
    canvas.drawImageRect(
      image,
      _coverSource(image),
      Offset.zero & viewport,
      Paint()..filterQuality = FilterQuality.high,
    );

    final picture = recorder.endRecording();
    final cropped = await picture.toImage(
      PostFormat.outputWidth,
      PostFormat.outputHeight,
    );
    final data = await cropped.toByteData(format: ui.ImageByteFormat.png);
    picture.dispose();
    cropped.dispose();

    if (data == null) {
      if (mounted) setState(() => _saving = false);
      return;
    }

    // Flutter's canvas can only hand back PNG, which for a photograph is
    // several megabytes of losslessly-stored noise. Re-encoding to JPEG here
    // is the difference between a post that uploads on a train and one that
    // does not.
    final jpeg = await FlutterImageCompress.compressWithList(
      data.buffer.asUint8List(),
      minWidth: PostFormat.outputWidth,
      minHeight: PostFormat.outputHeight,
      quality: 90,
      format: CompressFormat.jpeg,
    );

    if (!mounted) return;
    AppHaptics.impact();
    Navigator.of(context).pop(jpeg);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final media = MediaQuery.of(context);

    // As large as the frame can be without crowding the controls, and never
    // wider than the screen.
    final available = media.size.height - media.padding.vertical - 300;
    final width = math.min(
      media.size.width,
      math.max(available, 240.0) * PostFormat.aspectRatio,
    );
    final viewport = Size(width, width / PostFormat.aspectRatio);

    final counter = widget.index != null && (widget.total ?? 0) > 1
        ? '${widget.index! + 1}/${widget.total}'
        : null;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(
          counter == null ? l10n.cropPhoto : '${l10n.cropPhoto}  $counter',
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
                      child: SizedBox(
                        width: viewport.width,
                        height: viewport.height,
                        child: Stack(
                          children: [
                            ClipRect(
                              child: InteractiveViewer(
                                transformationController: _controller,
                                minScale: 1,
                                maxScale: maxScale,
                                // The frame must stay filled, so the image is
                                // not allowed to be dragged off it.
                                constrained: true,
                                clipBehavior: Clip.none,
                                child: SizedBox(
                                  width: viewport.width,
                                  height: viewport.height,
                                  child: RawImage(
                                    image: _image,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                            // Thirds, the way every camera draws them. Shown
                            // over the kept area rather than around it,
                            // because they are a composition aid, not a mask.
                            IgnorePointer(
                              child: CustomPaint(
                                size: viewport,
                                painter: const _ThirdsPainter(),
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
                      l10n.cropPhotoHint,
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
                                : Text(l10n.next),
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

class _ThirdsPainter extends CustomPainter {
  const _ThirdsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 1;

    for (var i = 1; i < 3; i++) {
      final x = size.width * i / 3;
      final y = size.height * i / 3;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white54,
    );
  }

  @override
  bool shouldRepaint(_ThirdsPainter oldDelegate) => false;
}
