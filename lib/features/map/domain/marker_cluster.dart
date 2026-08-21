import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../giftbox/domain/giftbox.dart';

/// Web Mercator, the projection Google Maps draws in.
///
/// Clustering has to be decided in screen pixels, not in metres. Two Giftboxes
/// forty metres apart are one blob at city zoom and comfortably separate on a
/// street, and a metre-based rule cannot tell those two cases apart — which is
/// why nudging overlapping pins a fixed few metres never worked.
abstract final class MapProjection {
  /// Google's tile size. One tile at zoom 0 covers the whole world.
  static const double tileSize = 256;

  /// Circumference of the earth at the equator, in metres.
  static const double _equatorMeters = 40075016.686;

  /// Where a coordinate falls on the world pixel plane at [zoom].
  static ({double x, double y}) toPixels(double lat, double lng, double zoom) {
    final worldSize = tileSize * math.pow(2, zoom).toDouble();

    // Mercator blows up at the poles; clamping keeps the maths finite for the
    // latitudes Google Maps itself will draw.
    final clamped = lat.clamp(-85.05112878, 85.05112878);
    final sinLat = math.sin(clamped * math.pi / 180);

    return (
      x: (lng + 180) / 360 * worldSize,
      y:
          (0.5 -
              math.log((1 + sinLat) / (1 - sinLat)) / (4 * math.pi)) *
          worldSize,
    );
  }

  /// How many metres one screen pixel covers at this latitude and zoom.
  static double metersPerPixel(double lat, double zoom) =>
      _equatorMeters *
      math.cos(lat * math.pi / 180) /
      (tileSize * math.pow(2, zoom));

  /// Where a coordinate lands on screen, in the widget's own logical pixels.
  ///
  /// Computed here rather than asked of the map controller, which answers
  /// asynchronously and in device pixels on one platform and logical points on
  /// the other. This is exact, synchronous, and the same on both — which is
  /// what an overlay anchored to a pin needs on every frame of a pan.
  ///
  /// Assumes a north-up, untilted map. The map switches rotation and tilt off
  /// for exactly that reason.
  static Offset screenOffset({
    required double latitude,
    required double longitude,
    required double cameraLatitude,
    required double cameraLongitude,
    required double zoom,
    required Size viewport,
    EdgeInsets padding = EdgeInsets.zero,
  }) {
    final point = toPixels(latitude, longitude, zoom);
    final camera = toPixels(cameraLatitude, cameraLongitude, zoom);

    // Padding moves the map's own centre: the camera target sits in the middle
    // of what is left after the insets, not in the middle of the widget.
    final centre = Offset(
      viewport.width / 2 + (padding.left - padding.right) / 2,
      viewport.height / 2 + (padding.top - padding.bottom) / 2,
    );

    return Offset(
      centre.dx + (point.x - camera.x),
      centre.dy + (point.y - camera.y),
    );
  }
}

/// One pin on the map: either a single Giftbox or a group standing in for
/// several that would otherwise land on top of each other.
@immutable
class MapCluster {
  const MapCluster({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.items,
  });

  /// Stable across refreshes, so Google Maps updates a pin rather than
  /// removing and re-adding it — which is what makes pins blink.
  final String id;

  final double latitude;
  final double longitude;
  final List<Giftbox> items;

  bool get isSingle => items.length == 1;
  Giftbox get first => items.first;

  int get count => items.length;

  /// A crowd. Drawn with a flame, because a number cannot say "go here".
  bool get isHot => count >= MarkerClusterer.hotThreshold;

  /// The closest member. A group is worth as much as the nearest thing in it,
  /// and that is what the map should say about it.
  Giftbox get nearest =>
      items.reduce((a, b) => a.distanceMeters <= b.distanceMeters ? a : b);

  /// True when at least one member is close enough to open.
  bool get hasOpenable => items.any((g) => g.canOpen);
}

/// Groups pins that would overlap on screen, and fans a group back out.
abstract final class MarkerClusterer {
  /// A marker is 46dp across. Anything closer than this centre-to-centre
  /// covers its neighbour rather than sitting beside it.
  static const double thresholdPixels = 54;

  /// How high the badge counts before it gives up and says "5+".
  ///
  /// Past a handful the exact number stops being information — six and seven
  /// look the same and mean the same thing, "several". What it costs to keep
  /// counting is a distinct bitmap per number and a badge that has to fit
  /// three digits.
  static const int maxLabelledCount = 5;

  /// A group this size is a crowd, and the map says so with a flame rather
  /// than a number. It is the one thing on the map worth walking towards
  /// without knowing what is in it.
  static const int hotThreshold = 10;

  /// Above this, opening the ring puts members shoulder to shoulder however
  /// wide the circle. Bigger groups zoom in instead, which splits them.
  static const int maxRingMembers = 12;

  /// What the badge reads.
  static String label(int count) =>
      count > maxLabelledCount ? '$maxLabelledCount+' : '$count';

  /// Groups [giftboxes] by how close they would land on screen at [zoom].
  ///
  /// Deliberately not a quadtree: a map page is at most a few hundred pins,
  /// and the straightforward sweep is both fast enough and something a person
  /// can read.
  static List<MapCluster> cluster(
    List<Giftbox> giftboxes, {
    required double zoom,
    double thresholdPixels = thresholdPixels,
  }) {
    final live = giftboxes.where((g) => !g.isExpired).toList()
      // A stable order makes the output stable: the same input must always
      // produce the same groups, or the pins rearrange themselves on every
      // refresh.
      ..sort((a, b) => a.id.compareTo(b.id));

    final pixels = [
      for (final g in live) MapProjection.toPixels(g.latitude, g.longitude, zoom),
    ];

    final taken = List<bool>.filled(live.length, false);
    final clusters = <MapCluster>[];
    final threshold = thresholdPixels * thresholdPixels;

    for (var i = 0; i < live.length; i++) {
      if (taken[i]) continue;
      taken[i] = true;

      final members = <Giftbox>[live[i]];
      var sumX = pixels[i].x;
      var sumY = pixels[i].y;

      for (var j = i + 1; j < live.length; j++) {
        if (taken[j]) continue;

        // Measured against the group's running centre rather than against the
        // first member, so a line of pins collapses into one group instead of
        // a chain of overlapping pairs.
        final centreX = sumX / members.length;
        final centreY = sumY / members.length;
        final dx = pixels[j].x - centreX;
        final dy = pixels[j].y - centreY;
        if (dx * dx + dy * dy > threshold) continue;

        taken[j] = true;
        members.add(live[j]);
        sumX += pixels[j].x;
        sumY += pixels[j].y;
      }

      if (members.length == 1) {
        clusters.add(
          MapCluster(
            id: members.first.id,
            latitude: members.first.latitude,
            longitude: members.first.longitude,
            items: members,
          ),
        );
        continue;
      }

      clusters.add(
        MapCluster(
          // Named for its members, so the same group keeps the same id across
          // refreshes and a changed group gets a new one.
          id: 'cluster:${members.map((g) => g.id).join(',')}',
          latitude: members.map((g) => g.latitude).reduce((a, b) => a + b) /
              members.length,
          longitude: members.map((g) => g.longitude).reduce((a, b) => a + b) /
              members.length,
          items: members,
        ),
      );
    }

    return clusters;
  }

  /// A tile on the ring, and the gap between two of them.
  static const double ringTileSize = 56;
  static const double ringSeparation = 66;

  /// Where each member sits on the opened ring, relative to its centre.
  ///
  /// Laid out in the widget's own pixels rather than in coordinates: the ring
  /// is drawn over the map, not on it, so it keeps its shape and spacing at
  /// every zoom without any conversion at all.
  ///
  /// The first member starts at the top and they run clockwise — the eye is
  /// already at the top of the pin it just tapped.
  static List<Offset> ringLayout(int count) {
    final radius = ringRadius(count);
    return [
      for (var i = 0; i < count; i++)
        () {
          final angle = -math.pi / 2 + 2 * math.pi * i / count;
          return Offset(radius * math.cos(angle), radius * math.sin(angle));
        }(),
    ];
  }

  /// Wide enough that neighbours clear each other, never smaller than a circle
  /// the thumb can travel comfortably.
  static double ringRadius(int count) => math.max(
    96,
    ringSeparation * count / (2 * math.pi),
  );

  /// Which member a finger at [point] is pointing at, or null if it is resting
  /// in the middle.
  ///
  /// Answered by angle rather than by distance, so a drag that overshoots the
  /// ring still picks the one it is aimed at — a finger sweeping outward is
  /// choosing a direction, not a spot.
  static int? memberAt(Offset point, int count, {double deadZone = 34}) {
    if (count == 0) return null;
    if (point.distance < deadZone) return null;

    // Angles run clockwise from the top, matching the layout above.
    var angle = math.atan2(point.dy, point.dx) + math.pi / 2;
    while (angle < 0) {
      angle += 2 * math.pi;
    }
    while (angle >= 2 * math.pi) {
      angle -= 2 * math.pi;
    }

    final step = 2 * math.pi / count;
    return ((angle + step / 2) ~/ step) % count;
  }

  /// The box that holds every member, for the zoom-in path.
  static ({double south, double west, double north, double east}) boundsOf(
    MapCluster cluster,
  ) {
    var south = cluster.items.first.latitude;
    var north = south;
    var west = cluster.items.first.longitude;
    var east = west;

    for (final item in cluster.items) {
      south = math.min(south, item.latitude);
      north = math.max(north, item.latitude);
      west = math.min(west, item.longitude);
      east = math.max(east, item.longitude);
    }

    // Google refuses a bounds with no area, and a group of Giftboxes dropped
    // from one doorway has exactly that.
    const padding = 0.00012;
    return (
      south: south - padding,
      west: west - padding,
      north: north + padding,
      east: east + padding,
    );
  }
}
