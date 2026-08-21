import 'dart:convert';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../features/media/data/cloudflare_image_url_builder.dart';
import '../../features/media/domain/media.dart';
import '../theme/app_colors.dart';
import 'app_skeleton.dart';
import 'gift_glyph.dart';

/// Single entry point for rendering media.
///
/// Screens name a [Media] and the size they need; the delivery URL, the decode
/// size, the loading placeholder and the failure state are all handled here.
/// No screen builds an image URL by hand.
///
/// ```dart
/// AppImage(media: user.avatar, variant: MediaVariant.avatarMedium)
/// ```
class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    required this.media,
    this.variant = MediaVariant.giftboxFull,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholderIcon,
  });

  final Media? media;
  final MediaVariant variant;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  /// Shown when there is no media at all. Defaults to the Giftbox mark.
  final Widget? placeholderIcon;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final image = _build(palette);
    if (borderRadius == null) return image;
    return ClipRRect(borderRadius: borderRadius!, child: image);
  }

  Widget _build(AppPalette palette) {
    final current = media;

    // Bytes held on the device: no network, no placeholder needed.
    if (current?.base64Bytes != null) {
      return Image.memory(
        base64Decode(current!.base64Bytes!),
        fit: fit,
        errorBuilder: (_, __, ___) => _empty(palette),
      );
    }

    final source = CloudflareImageUrlBuilder.source(current, variant);
    if (source == null || source.isEmpty) return _empty(palette);

    if (!source.startsWith('http')) {
      return Image.file(
        File(source),
        fit: fit,
        errorBuilder: (_, __, ___) => _empty(palette),
      );
    }

    return CachedNetworkImage(
      imageUrl: source,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 180),
      // Decoding at the size actually drawn keeps large photos off the heap.
      memCacheWidth: variant.pixels,
      placeholder: (_, __) => const AppSkeleton(height: double.infinity),
      errorWidget: (_, __, ___) => ColoredBox(
        color: palette.surface2,
        child: Center(
          child: Icon(
            Icons.image_not_supported_outlined,
            color: palette.mutedText,
            size: 32,
          ),
        ),
      ),
    );
  }

  Widget _empty(AppPalette palette) => ColoredBox(
    color: palette.surface2,
    child: Center(child: placeholderIcon ?? const GiftGlyph(size: 44)),
  );
}
