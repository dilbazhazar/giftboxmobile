import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_circular_progress.dart';
import '../../../core/widgets/gift_glyph.dart';
import '../../media/data/cloudflare_image_url_builder.dart';
import '../../media/domain/media.dart';
import '../domain/marker_cluster.dart';

/// How much of the marker to draw, chosen by zoom level.
///
/// At city zoom a hundred avatars are illegible confetti; a dot reads better
/// and costs a fraction of the work. Detail appears when it can be seen.
enum MarkerDetail {
  /// Zoomed out: a plain brand dot.
  dot,

  /// Zoomed in: avatar inside a remaining-time ring.
  full;

  static MarkerDetail forZoom(double zoom) =>
      zoom < 13.5 ? MarkerDetail.dot : MarkerDetail.full;
}

/// Identity of a rendered marker.
///
/// Only your own Giftboxes carry an avatar; everyone else's wear the Giftbox
/// mark, so all of theirs with the same remaining-time bucket share a single
/// bitmap — and no stranger's avatar is ever fetched for the map.
@immutable
class _MarkerKey {
  const _MarkerKey({
    required this.avatarKey,
    required this.progressBucket,
    required this.isMine,
    required this.detail,
    required this.isDark,
  });

  final String avatarKey;
  final int progressBucket;
  final bool isMine;
  final MarkerDetail detail;
  final bool isDark;

  @override
  bool operator ==(Object other) =>
      other is _MarkerKey &&
      other.avatarKey == avatarKey &&
      other.progressBucket == progressBucket &&
      other.isMine == isMine &&
      other.detail == detail &&
      other.isDark == isDark;

  @override
  int get hashCode =>
      Object.hash(avatarKey, progressBucket, isMine, detail, isDark);
}


/// Identity of a rendered group marker.
///
/// Groups of the same size look the same, so one bitmap serves every group of
/// three on the map.
@immutable
class _ClusterKey {
  const _ClusterKey({
    required this.label,
    required this.detail,
    required this.isDark,
    required this.openable,
    required this.hot,
  });

  /// Keyed on what is drawn rather than on the count, so every group of six
  /// or more shares the single "5+" bitmap.
  final String label;
  final MarkerDetail detail;
  final bool isDark;
  final bool openable;
  final bool hot;

  @override
  bool operator ==(Object other) =>
      other is _ClusterKey &&
      other.label == label &&
      other.detail == detail &&
      other.isDark == isDark &&
      other.openable == openable &&
      other.hot == hot;

  @override
  int get hashCode => Object.hash(label, detail, isDark, openable, hot);
}

/// Renders and caches Google Maps marker bitmaps.
///
/// Markers are painted rather than shipped as assets so the ring, the avatar
/// and the theme can all vary without new artwork. Two caches do the heavy
/// lifting: decoded avatars (network work, done once per creator) and finished
/// bitmaps (paint work, done once per appearance).
class MarkerIconFactory {
  MarkerIconFactory(this._dio);

  final Dio _dio;

  /// Ring positions are quantised: a 24-hour lifetime moves the arc by 1.7%
  /// per bucket, which is below what a 46dp ring can show, and it turns a
  /// continuous value into a cacheable one.
  static const int progressBuckets = 60;

  static const double _logicalSize = 46;
  static const double _dotLogicalSize = 18;

  /// Group pins are drawn a little larger than a single one: they stand for
  /// more, and they have a number to fit.
  ///
  /// Public because the flame overlay is positioned against them — it has to
  /// know how tall a pin is in order to rise from behind one.
  static const double clusterLogicalSize = 54;
  static const double clusterDotLogicalSize = 30;

  /// How tall a group pin is at this zoom.
  static double clusterSizeFor(MarkerDetail detail) =>
      detail == MarkerDetail.dot ? clusterDotLogicalSize : clusterLogicalSize;

  final Map<_MarkerKey, BitmapDescriptor> _bitmaps = {};
  final Map<_ClusterKey, BitmapDescriptor> _clusters = {};
  final Map<String, ui.Image?> _avatars = {};

  BitmapDescriptor? cached({
    required String avatarKey,
    required double progress,
    required bool isMine,
    required MarkerDetail detail,
    required bool isDark,
  }) => _bitmaps[_keyFor(avatarKey, progress, isMine, detail, isDark)];

  _MarkerKey _keyFor(
    String avatarKey,
    double progress,
    bool isMine,
    MarkerDetail detail,
    bool isDark,
  ) => _MarkerKey(
    // Other people's boxes all look alike, so they all key alike.
    avatarKey: detail == MarkerDetail.dot || !isMine ? '' : avatarKey,
    progressBucket: detail == MarkerDetail.dot
        ? 0
        : (progress * progressBuckets).round(),
    isMine: isMine,
    detail: detail,
    isDark: isDark,
  );

  /// Returns the bitmap for this appearance, rendering it if needed.
  Future<BitmapDescriptor> resolve({
    required String avatarKey,
    Media? avatar,
    String initials = '',
    required double progress,
    required bool isMine,
    required MarkerDetail detail,
    required AppPalette palette,
    required bool isDark,
    required double devicePixelRatio,
  }) async {
    final key = _keyFor(avatarKey, progress, isMine, detail, isDark);
    final hit = _bitmaps[key];
    if (hit != null) return hit;

    // Your own mark is your face; everyone else's is the Giftbox itself.
    final decoded = detail == MarkerDetail.full && isMine
        ? await _avatar(avatarKey, avatar)
        : null;

    final bytes = detail == MarkerDetail.dot
        ? await _renderDot(
            palette: palette,
            devicePixelRatio: devicePixelRatio,
            isMine: isMine,
          )
        : await _renderFull(
            avatar: decoded,
            initials: initials,
            progress: key.progressBucket / progressBuckets,
            isMine: isMine,
            palette: palette,
            devicePixelRatio: devicePixelRatio,
          );

    final descriptor = BitmapDescriptor.bytes(
      bytes,
      imagePixelRatio: devicePixelRatio,
    );
    _bitmaps[key] = descriptor;
    return descriptor;
  }

  /// Decoded avatar for a creator, fetched at most once.
  Future<ui.Image?> _avatar(String key, Media? media) async {
    if (_avatars.containsKey(key)) return _avatars[key];

    // The marker is 46dp, so the smallest variant is more than enough.
    final url = CloudflareImageUrlBuilder.source(
      media,
      MediaVariant.avatarSmall,
    );

    Uint8List? bytes;
    try {
      final base64Image = media?.base64Bytes;
      if (base64Image != null && base64Image.isNotEmpty) {
        bytes = base64Decode(base64Image);
      } else if (url != null && url.isNotEmpty && url.startsWith('http')) {
        final response = await _dio.get<List<int>>(
          url,
          options: Options(
            responseType: ResponseType.bytes,
            receiveTimeout: const Duration(seconds: 8),
          ),
        );
        final data = response.data;
        if (data != null && data.isNotEmpty) bytes = Uint8List.fromList(data);
      }
    } catch (_) {
      // A missing avatar falls back to the Giftbox glyph; it is not an error
      // worth surfacing on the map.
    }

    ui.Image? image;
    if (bytes != null) {
      try {
        final codec = await ui.instantiateImageCodec(
          bytes,
          targetWidth: 128,
          targetHeight: 128,
        );
        image = (await codec.getNextFrame()).image;
      } catch (_) {
        image = null;
      }
    }

    _avatars[key] = image;
    return image;
  }

  Future<Uint8List> _renderFull({
    required ui.Image? avatar,
    required String initials,
    required double progress,
    required bool isMine,
    required AppPalette palette,
    required double devicePixelRatio,
  }) async {
    final px = _logicalSize * devicePixelRatio;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    final center = Offset(px / 2, px / 2);
    final stroke = px * 0.055;
    final ringRadius = px / 2 - stroke / 2 - px * 0.02;
    final plateRadius = ringRadius - stroke * 0.9;

    // Drop shadow so the marker separates from the map underneath.
    canvas.drawCircle(
      center.translate(0, px * 0.02),
      plateRadius,
      Paint()
        ..color = const Color(0x40000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, px * 0.05),
    );

    // Plate behind the avatar, in the surface colour so the ring reads.
    canvas.drawCircle(center, plateRadius, Paint()..color = palette.surface);

    // Avatar, clipped round.
    if (avatar != null) {
      canvas.save();
      canvas.clipPath(
        Path()..addOval(Rect.fromCircle(center: center, radius: plateRadius)),
      );
      final source = Rect.fromLTWH(
        0,
        0,
        avatar.width.toDouble(),
        avatar.height.toDouble(),
      );
      canvas.drawImageRect(
        avatar,
        source,
        Rect.fromCircle(center: center, radius: plateRadius),
        Paint()..filterQuality = FilterQuality.medium,
      );
      canvas.restore();
    } else if (isMine && initials.isNotEmpty) {
      // Your own box must still read as yours before a photo exists, and an
      // initial does that without borrowing the mark everyone else wears.
      final painter = TextPainter(
        text: TextSpan(
          text: initials,
          style: TextStyle(
            color: palette.primary,
            fontSize: plateRadius * 0.92,
            fontWeight: FontWeight.w600,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
      );
      painter.dispose();
    } else {
      final inset = plateRadius * 0.55;
      canvas.save();
      canvas.translate(center.dx - inset, center.dy - inset);
      GiftGlyphPainter(
        GiftGlyphColors.classic,
      ).paint(canvas, Size(inset * 2, inset * 2));
      canvas.restore();
    }

    // Remaining-time ring: full track, then the arc that is left.
    final ringColor = CountdownPalette.forProgress(progress);
    final ringRect = Rect.fromCircle(center: center, radius: ringRadius);

    canvas.drawCircle(
      center,
      ringRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = ringColor.withValues(alpha: 0.18),
    );
    if (progress > 0) {
      canvas.drawArc(
        ringRect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = ringColor,
      );
    }

    // No brand ring here on purpose: your own Giftbox already wears your
    // face, and a red band around it fought the countdown ring for attention.

    return _toPng(recorder, px);
  }

  Future<Uint8List> _renderDot({
    required AppPalette palette,
    required double devicePixelRatio,
    required bool isMine,
  }) async {
    final px = _dotLogicalSize * devicePixelRatio;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final center = Offset(px / 2, px / 2);

    canvas.drawCircle(
      center,
      px * 0.42,
      Paint()
        ..color = const Color(0x33000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, px * 0.08),
    );
    canvas.drawCircle(center, px * 0.42, Paint()..color = palette.surface);
    canvas.drawCircle(
      center,
      px * 0.28,
      Paint()..color = isMine ? palette.primary : CountdownPalette.healthy,
    );

    return _toPng(recorder, px);
  }


  /// The pin that stands in for a group of Giftboxes.
  ///
  /// Drawn as overlapping discs with the count on top — the shape people
  /// already read as "several of these", the same one a stack of avatars uses.
  /// The faces behind it are deliberately not shown: nobody else's photo is
  /// fetched for the map, and a group pin is not a reason to start.
  Future<BitmapDescriptor> resolveCluster({
    required int count,
    required bool openable,
    required bool hot,
    required MarkerDetail detail,
    required AppPalette palette,
    required bool isDark,
    required double devicePixelRatio,
  }) async {
    final key = _ClusterKey(
      label: MarkerClusterer.label(count),
      detail: detail,
      isDark: isDark,
      openable: openable,
      hot: hot,
    );
    final hit = _clusters[key];
    if (hit != null) return hit;

    final descriptor = BitmapDescriptor.bytes(
      await _renderCluster(
        label: key.label,
        openable: openable,
        hot: hot,
        detail: detail,
        palette: palette,
        devicePixelRatio: devicePixelRatio,
      ),
      imagePixelRatio: devicePixelRatio,
    );
    _clusters[key] = descriptor;
    return descriptor;
  }

  Future<Uint8List> _renderCluster({
    required String label,
    required bool openable,
    required bool hot,
    required MarkerDetail detail,
    required AppPalette palette,
    required double devicePixelRatio,
  }) async {
    final logical = clusterSizeFor(detail);
    final px = logical * devicePixelRatio;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // A crowded spot wears ember instead of the usual accent, so the pin
    // agrees with the flame burning under it.
    final accent = hot
        ? const Color(0xFFFF6A00)
        : openable
        ? palette.primary
        : CountdownPalette.healthy;
    final discRadius = px * 0.30;

    // Two discs peeking out behind the front one, fanned up and to the sides.
    // Three overlapping circles is the smallest arrangement that reads as a
    // stack rather than as a smudge.
    final backs = <Offset>[
      Offset(px * 0.30, px * 0.40),
      Offset(px * 0.70, px * 0.40),
    ];
    final front = Offset(px / 2, px * 0.56);

    canvas.drawCircle(
      front.translate(0, px * 0.03),
      discRadius * 1.05,
      Paint()
        ..color = const Color(0x40000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, px * 0.05),
    );

    for (final centre in backs) {
      canvas.drawCircle(
        centre,
        discRadius * 0.86,
        Paint()..color = palette.surface,
      );
      canvas.drawCircle(
        centre,
        discRadius * 0.86,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = px * 0.02
          ..color = accent.withValues(alpha: 0.45),
      );
      // A hint of the Giftbox mark, so the stack says what is in it.
      final inset = discRadius * 0.44;
      canvas.save();
      canvas.translate(centre.dx - inset, centre.dy - inset);
      GiftGlyphPainter(
        GiftGlyphColors.classic,
      ).paint(canvas, Size(inset * 2, inset * 2));
      canvas.restore();
    }

    canvas.drawCircle(front, discRadius, Paint()..color = palette.surface);
    canvas.drawCircle(
      front,
      discRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = px * 0.032
        ..color = accent,
    );

    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: palette.text,
          // Three characters have to fit in the same disc as one.
          fontSize: discRadius * (label.length > 2 ? 0.72 : 0.98),
          fontWeight: FontWeight.w700,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(front.dx - painter.width / 2, front.dy - painter.height / 2),
    );
    painter.dispose();

    return _toPng(recorder, px);
  }

  /// The user's own position marker.
  Future<Uint8List> renderUserDot({
    required AppPalette palette,
    required double devicePixelRatio,
    double logicalSize = 26,
  }) async {
    final px = logicalSize * devicePixelRatio;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final center = Offset(px / 2, px / 2);

    canvas.drawCircle(
      center,
      px * 0.46,
      Paint()
        ..color = palette.primary.withValues(alpha: 0.22)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, px * 0.08),
    );
    canvas.drawCircle(center, px * 0.36, Paint()..color = palette.background);
    canvas.drawCircle(center, px * 0.26, Paint()..color = palette.primary);

    return _toPng(recorder, px);
  }

  static Future<Uint8List> _toPng(
    ui.PictureRecorder recorder,
    double px,
  ) async {
    final picture = recorder.endRecording();
    final image = await picture.toImage(px.round(), px.round());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    return bytes!.buffer.asUint8List();
  }

  void dispose() {
    for (final image in _avatars.values) {
      image?.dispose();
    }
    _avatars.clear();
    _bitmaps.clear();
    _clusters.clear();
  }
}

final markerIconFactoryProvider = Provider<MarkerIconFactory>((ref) {
  final factory = MarkerIconFactory(Dio());
  ref.onDispose(factory.dispose);
  return factory;
});
