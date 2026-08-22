import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_spacing.dart';

/// The second half of posting: the photos are chosen, now say something.
///
/// Shared between a Post and a Giftbox because the two are the same gesture
/// with different consequences, and a person who has just learned one flow
/// should not have to learn the other. What differs — a caption box versus a
/// caption plus an icon and a map — arrives as [children].
///
/// Dark, edge to edge, with the photos at the top at the size they will
/// actually be seen. A form that shows its attachments as thumbnails is a form;
/// showing them full width is a preview, and a preview is what stops somebody
/// publishing the wrong picture.
class ComposeScaffold extends StatelessWidget {
  const ComposeScaffold({
    super.key,
    required this.title,
    required this.photos,
    required this.actionLabel,
    required this.onAction,
    required this.busy,
    required this.children,
    this.onBack,
    this.aspectRatio = 1,
  });

  final String title;

  /// Already cropped, in the order they will appear.
  final List<Uint8List> photos;

  final String actionLabel;
  final VoidCallback? onAction;
  final bool busy;
  final List<Widget> children;
  final VoidCallback? onBack;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final back = onBack;

    return PopScope(
      // The gesture and the button do the same thing, which is go back to the
      // grid. Letting the system pop this route would quietly discard a
      // caption and a set of chosen photos.
      canPop: back == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) back?.call();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: composeCanvas,
          body: SafeArea(
            child: Column(
              children: [
                _Bar(
                  title: title,
                  onBack: busy
                      ? null
                      : (onBack ?? () => Navigator.of(context).pop()),
                  actionLabel: actionLabel,
                  onAction: onAction,
                  busy: busy,
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
                    children: [
                      _Photos(photos: photos, aspectRatio: aspectRatio),
                      const SizedBox(height: AppSpacing.lg),
                      ...children,
                    ],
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

/// The ground both compose screens stand on.
const composeCanvas = Color(0xFF0A0A0B);

/// The blue every phone uses for "the thing you came here to do".
const composeAccent = Color(0xFF3B9BFF);

class _Bar extends StatelessWidget {
  const _Bar({
    required this.title,
    required this.onBack,
    required this.actionLabel,
    required this.onAction,
    required this.busy,
  });

  final String title;
  final VoidCallback? onBack;
  final String actionLabel;
  final VoidCallback? onAction;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Kept clear of both sides. A centred title in a Stack will happily
          // slide underneath a button and read as one long word, which is
          // exactly what it did.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 96),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.md),
              child: Material(
                color: Colors.white.withValues(alpha: 0.12),
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onBack,
                  child: const SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.arrow_back_ios_new,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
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
                      onPressed: onAction,
                      child: Text(
                        actionLabel,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: onAction == null
                              ? composeAccent.withValues(alpha: 0.35)
                              : composeAccent,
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

class _Photos extends StatelessWidget {
  const _Photos({required this.photos, required this.aspectRatio});

  final List<Uint8List> photos;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) return const SizedBox.shrink();

    // One photo fills the width. Several sit side by side at the size they
    // will be swiped through, so a carousel looks like a carousel here rather
    // than like a single picture with a surprise behind it.
    if (photos.length == 1) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: AspectRatio(
            aspectRatio: aspectRatio,
            child: Image.memory(photos.first, fit: BoxFit.cover),
          ),
        ),
      );
    }

    return SizedBox(
      height: MediaQuery.sizeOf(context).width * 0.62 / aspectRatio,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
        itemCount: photos.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (context, i) => ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: AspectRatio(
            aspectRatio: aspectRatio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.memory(photos[i], fit: BoxFit.cover),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      color: Colors.black.withValues(alpha: 0.55),
                    ),
                    child: Text(
                      '${i + 1}/${photos.length}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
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

/// The caption box, styled for the dark compose page.
///
/// No border and no label. On a page whose only other content is a photograph,
/// a boxed input reads as a form field in the middle of a picture; a plain
/// line of placeholder text reads as somewhere to write.
class ComposeField extends StatelessWidget {
  const ComposeField({
    super.key,
    required this.controller,
    required this.hint,
    required this.enabled,
    this.maxLength,
    this.minLines = 3,
    this.maxLines = 8,
  });

  final TextEditingController controller;
  final String hint;
  final bool enabled;
  final int? maxLength;
  final int minLines;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: TextField(
        controller: controller,
        enabled: enabled,
        minLines: minLines,
        maxLines: maxLines,
        maxLength: maxLength,
        textCapitalization: TextCapitalization.sentences,
        style: const TextStyle(fontSize: 16, height: 1.4, color: Colors.white),
        cursorColor: composeAccent,
        decoration: InputDecoration(
          // Everything the app's theme would otherwise supply, undone. This
          // page is dark on a phone set to light as well, so it cannot inherit
          // a fill, a border or a padding chosen for a white background.
          filled: false,
          fillColor: Colors.transparent,
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 16, color: Colors.white38),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.zero,
          counterStyle: const TextStyle(color: Colors.white24, fontSize: 11),
        ),
      ),
    );
  }
}
