import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/gift_glyph.dart';
import '../../../core/widgets/responsive.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../core/routing/app_routes.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(onboardingSeenProvider.notifier).complete();
    if (mounted) context.go(AppRoutes.welcome);
  }

  void _next(int total) {
    if (_index >= total - 1) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    final pages = <_OnboardingPage>[
      _OnboardingPage(l10n.onboardingTitle1, l10n.onboardingBody1, 0),
      _OnboardingPage(l10n.onboardingTitle2, l10n.onboardingBody2, 1),
      _OnboardingPage(l10n.onboardingTitle3, l10n.onboardingBody3, 2),
      _OnboardingPage(l10n.onboardingTitle4, l10n.onboardingBody4, 3),
    ];
    final isLast = _index == pages.length - 1;

    return Scaffold(
      body: SafeArea(
        child: PageWidth(
          alignment: Alignment.center,
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: AnimatedOpacity(
                    opacity: isLast ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: TextButton(
                      onPressed: isLast ? null : _finish,
                      child: Text(
                        l10n.skip,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) =>
                      _OnboardingPageView(page: pages[i]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.lg,
                  AppSpacing.page,
                  AppSpacing.xxl,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < pages.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOut,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            height: 6,
                            width: i == _index ? 22 : 6,
                            decoration: BoxDecoration(
                              color: i == _index
                                  ? palette.primary
                                  : palette.border,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    ElevatedButton(
                      onPressed: () => _next(pages.length),
                      child: Text(isLast ? l10n.start : l10n.next),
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
}

class _OnboardingPage {
  const _OnboardingPage(this.title, this.body, this.artIndex);
  final String title;
  final String body;
  final int artIndex;
}

class _OnboardingPageView extends StatelessWidget {
  const _OnboardingPageView({required this.page});

  final _OnboardingPage page;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Column(
        children: [
          Expanded(
            child: Center(child: _OnboardingArt(index: page.artIndex)),
          ),
          Text(
            page.title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Text(
              page.body,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: palette.mutedText),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}

/// Lightweight painted illustrations — no raster assets, both themes covered.
class _OnboardingArt extends StatelessWidget {
  const _OnboardingArt({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size.square(260),
            painter: _RingsPainter(
              stroke: palette.border,
              fill: palette.radiusFill,
              accent: palette.radiusStroke,
              variant: index,
            ),
          ),
          switch (index) {
            0 => _ScatteredGifts(palette: palette),
            1 => _DropPin(palette: palette),
            2 => _Countdown(palette: palette),
            _ => _ChatPair(palette: palette),
          },
        ],
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter({
    required this.stroke,
    required this.fill,
    required this.accent,
    required this.variant,
  });

  final Color stroke;
  final Color fill;
  final Color accent;
  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = stroke;

    for (final r in [size.width * 0.5, size.width * 0.38, size.width * 0.26]) {
      canvas.drawCircle(center, r, ringPaint);
    }

    canvas.drawCircle(center, size.width * 0.26, Paint()..color = fill);
    canvas.drawCircle(
      center,
      size.width * 0.26,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = accent,
    );
  }

  @override
  bool shouldRepaint(_RingsPainter old) =>
      old.stroke != stroke || old.fill != fill || old.variant != variant;
}

class _ScatteredGifts extends StatelessWidget {
  const _ScatteredGifts({required this.palette});
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    const positions = [
      Offset(-88, -60),
      Offset(76, -84),
      Offset(96, 34),
      Offset(-72, 72),
    ];
    return Stack(
      alignment: Alignment.center,
      children: [
        for (final p in positions)
          Transform.translate(
            offset: p,
            child: _Badge(palette: palette, child: const GiftGlyph(size: 20)),
          ),
        _Badge(palette: palette, size: 66, child: const GiftGlyph(size: 34)),
      ],
    );
  }
}

class _DropPin extends StatelessWidget {
  const _DropPin({required this.palette});
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Badge(palette: palette, size: 66, child: const GiftGlyph(size: 34)),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: palette.primary,
            shape: BoxShape.circle,
            border: Border.all(color: palette.background, width: 2),
          ),
        ),
      ],
    );
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.palette});
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox.square(
          dimension: 150,
          child: CustomPaint(
            painter: _ArcPainter(color: palette.primary, track: palette.border),
          ),
        ),
        _Badge(palette: palette, size: 66, child: const GiftGlyph(size: 34)),
        Positioned(
          bottom: 4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: palette.border),
            ),
            child: Text(
              '24:00',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: palette.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter({required this.color, required this.track});
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.width / 2,
    );
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = track,
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 1.35,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.color != color;
}

class _ChatPair extends StatelessWidget {
  const _ChatPair({required this.palette});
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    Widget bubble({required bool mine, required double width}) => Container(
      width: width,
      height: 34,
      decoration: BoxDecoration(
        color: mine ? palette.bubbleOutgoing : palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg).copyWith(
          bottomRight: mine ? const Radius.circular(4) : null,
          bottomLeft: mine ? null : const Radius.circular(4),
        ),
        border: mine ? null : Border.all(color: palette.border),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Badge(palette: palette, size: 60, child: const GiftGlyph(size: 30)),
        const SizedBox(height: AppSpacing.xl),
        Align(
          alignment: Alignment.centerLeft,
          child: bubble(mine: false, width: 130),
        ),
        const SizedBox(height: AppSpacing.sm),
        Align(
          alignment: Alignment.centerRight,
          child: bubble(mine: true, width: 100),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.palette, required this.child, this.size = 40});

  final AppPalette palette;
  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: palette.surface,
        shape: BoxShape.circle,
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Center(child: child),
    );
  }
}
