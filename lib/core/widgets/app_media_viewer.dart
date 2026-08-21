import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import 'app_feedback.dart';
import '../../features/media/domain/media.dart';
import 'app_image.dart';

/// Opens media full screen.
///
/// Transparent route so the photo appears to lift off the page it came from,
/// and the page underneath stays visible while it is dragged away.
Future<void> showAppMediaViewer(
  BuildContext context, {
  required List<Media> sources,
  required String heroPrefix,
  int initialIndex = 0,
  String? closeLabel,
  AppMediaAction? action,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, animation, _) => FadeTransition(
        opacity: animation,
        child: AppMediaViewer(
          sources: sources,
          heroPrefix: heroPrefix,
          initialIndex: initialIndex,
          closeLabel: closeLabel,
          action: action,
        ),
      ),
    ),
  );
}

/// A single action offered over a full-screen photo.
///
/// Deliberately one action rather than a toolbar: the photo is the content,
/// and every button placed over it is content taken away.
@immutable
class AppMediaAction {
  const AppMediaAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;

  /// Read aloud, and shown beside the icon so the button is never a mystery.
  final String label;

  /// Given the viewer's own context, so an action that deletes the photo can
  /// close the screen that was showing it.
  final void Function(BuildContext context) onPressed;
}

class AppMediaViewer extends StatefulWidget {
  const AppMediaViewer({
    super.key,
    required this.sources,
    required this.heroPrefix,
    this.initialIndex = 0,
    this.closeLabel,
    this.action,
  });

  final List<Media> sources;
  final String heroPrefix;
  final int initialIndex;
  final String? closeLabel;
  final AppMediaAction? action;

  @override
  State<AppMediaViewer> createState() => _AppMediaViewerState();
}

class _AppMediaViewerState extends State<AppMediaViewer> {
  late final PageController _pageController = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;

  /// Vertical drag offset while dismissing. The backdrop fades with it, so
  /// the gesture feels like peeling the photo away rather than a page pop.
  double _dragOffset = 0;

  /// True while a photo is zoomed in; dismissal is disabled then so panning
  /// around a zoomed image cannot be mistaken for a swipe away.
  bool _zoomed = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  double get _dismissProgress => (_dragOffset.abs() / 260).clamp(0.0, 1.0);

  void _onDragUpdate(DragUpdateDetails details) {
    if (_zoomed) return;
    setState(() => _dragOffset += details.delta.dy);
  }

  void _onDragEnd(DragEndDetails details) {
    if (_zoomed) return;
    final velocity = details.velocity.pixelsPerSecond.dy.abs();
    if (_dismissProgress > 0.28 || velocity > 700) {
      AppHaptics.selection();
      Navigator.of(context).pop();
      return;
    }
    setState(() => _dragOffset = 0);
  }

  @override
  Widget build(BuildContext context) {
    final backdropOpacity = 1 - _dismissProgress * 0.85;

    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: backdropOpacity),
      body: Stack(
        children: [
          GestureDetector(
            onVerticalDragUpdate: _onDragUpdate,
            onVerticalDragEnd: _onDragEnd,
            child: Transform.translate(
              offset: Offset(0, _dragOffset),
              child: Transform.scale(
                scale: 1 - _dismissProgress * 0.12,
                child: PageView.builder(
                  controller: _pageController,
                  // With one photo there is nothing to page between.
                  physics: widget.sources.length > 1
                      ? const PageScrollPhysics()
                      : const NeverScrollableScrollPhysics(),
                  onPageChanged: (i) => setState(() => _index = i),
                  itemCount: widget.sources.length,
                  itemBuilder: (context, i) => _ZoomablePage(
                    source: widget.sources[i],
                    heroTag: '${widget.heroPrefix}-$i',
                    onZoomChanged: (zoomed) {
                      if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
                    },
                  ),
                ),
              ),
            ),
          ),

          // Chrome fades out as the photo is dragged away, so nothing floats
          // over an empty screen.
          Opacity(
            opacity: (1 - _dismissProgress * 2).clamp(0.0, 1.0),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  children: [
                    Row(
                      children: [
                        _ViewerButton(
                          icon: Icons.arrow_back,
                          label: widget.closeLabel,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        const Spacer(),
                        if (widget.sources.length > 1)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Text(
                              '${_index + 1} / ${widget.sources.length}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (widget.action != null) ...[
                      const Spacer(),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.only(
                            right: AppSpacing.sm,
                            bottom: AppSpacing.lg,
                          ),
                          child: _ViewerActionButton(action: widget.action!),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewerButton extends StatelessWidget {
  const _ViewerButton({required this.icon, required this.onTap, this.label});

  final IconData icon;
  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.black.withValues(alpha: 0.45),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          // Comfortably above the 44dp minimum target.
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }
}

/// The action button that floats over the photo.
///
/// Labelled rather than icon-only: this is where a photo gets deleted, and a
/// bare pencil over someone's face is not a clear enough warning of that.
class _ViewerActionButton extends StatelessWidget {
  const _ViewerActionButton({required this.action});

  final AppMediaAction action;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: action.label,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => action.onPressed(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: 13,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(action.icon, size: 19, color: Colors.black),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  action.label,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ZoomablePage extends StatefulWidget {
  const _ZoomablePage({
    required this.source,
    required this.heroTag,
    required this.onZoomChanged,
  });

  final Media source;
  final String heroTag;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePage> createState() => _ZoomablePageState();
}

class _ZoomablePageState extends State<_ZoomablePage>
    with SingleTickerProviderStateMixin {
  final _controller = TransformationController();
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  )..addListener(() => _controller.value = _zoomAnimation!.value);

  Animation<Matrix4>? _zoomAnimation;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_reportZoom);
  }

  @override
  void dispose() {
    _controller.removeListener(_reportZoom);
    _animation.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _reportZoom() {
    widget.onZoomChanged(_controller.value.getMaxScaleOnAxis() > 1.02);
  }

  /// Double tap zooms to the point tapped, and again to reset.
  void _onDoubleTapDown(TapDownDetails details) {
    final zoomedIn = _controller.value.getMaxScaleOnAxis() > 1.02;
    final target = zoomedIn
        ? Matrix4.identity()
        : (Matrix4.identity()
            ..translateByDouble(
              -details.localPosition.dx * 1.6,
              -details.localPosition.dy * 1.6,
              0,
              1,
            )
            ..scaleByDouble(2.6, 2.6, 1, 1));

    _zoomAnimation = Matrix4Tween(
      begin: _controller.value,
      end: target,
    ).animate(CurvedAnimation(parent: _animation, curve: Curves.easeOutCubic));
    _animation.forward(from: 0);
    AppHaptics.selection();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: _onDoubleTapDown,
      onDoubleTap: () {},
      child: InteractiveViewer(
        transformationController: _controller,
        minScale: 1,
        maxScale: 5,
        child: Center(
          child: Hero(
            tag: widget.heroTag,
            child: AppImage(media: widget.source, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
