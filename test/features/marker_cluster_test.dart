import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/utils/geo.dart';
import 'package:giftbox/features/giftbox/domain/giftbox.dart';
import 'package:giftbox/features/map/domain/marker_cluster.dart';

const _lat = 41.0082;
const _lng = 28.9784;

Giftbox _box(String id, {double? lat, double? lng, bool canOpen = true}) {
  final now = DateTime.now();
  return Giftbox(
    id: id,
    creator: const GiftboxCreator(id: 'u1', username: 'someone'),
    latitude: lat ?? _lat,
    longitude: lng ?? _lng,
    createdAt: now,
    expiresAt: now.add(const Duration(hours: 24)),
    distanceMeters: 10,
    canOpen: canOpen,
    media: const [],
  );
}

/// Giftboxes laid out a fixed number of metres apart on an east-west line.
List<Giftbox> _line(int count, double metersApart, {String prefix = 'g'}) => [
  for (var i = 0; i < count; i++)
    () {
      final (lat, lng) = Geo.offset(
        _lat,
        _lng,
        northMeters: 0,
        eastMeters: i * metersApart,
      );
      return _box('$prefix$i', lat: lat, lng: lng);
    }(),
];

/// How far apart two coordinates land on screen at a zoom.
double _pixelGap(
  double lat1,
  double lng1,
  double lat2,
  double lng2,
  double zoom,
) {
  final a = MapProjection.toPixels(lat1, lng1, zoom);
  final b = MapProjection.toPixels(lat2, lng2, zoom);
  final dx = a.x - b.x;
  final dy = a.y - b.y;
  return (dx * dx + dy * dy) == 0 ? 0 : (dx * dx + dy * dy);
}

void main() {
  group('projection', () {
    test('the same spot is the same pixel', () {
      final a = MapProjection.toPixels(_lat, _lng, 16);
      final b = MapProjection.toPixels(_lat, _lng, 16);
      expect(a.x, b.x);
      expect(a.y, b.y);
    });

    test('zooming in one level doubles the distance between two points', () {
      final near = _pixelGap(_lat, _lng, _lat + 0.001, _lng, 14);
      final far = _pixelGap(_lat, _lng, _lat + 0.001, _lng, 15);
      // Squared distances, so one zoom level is a factor of four.
      expect(far / near, closeTo(4, 0.01));
    });

    test('north is up', () {
      final south = MapProjection.toPixels(_lat, _lng, 16);
      final north = MapProjection.toPixels(_lat + 0.01, _lng, 16);
      expect(north.y, lessThan(south.y));
    });

    test('a pixel covers fewer metres the further in you zoom', () {
      expect(
        MapProjection.metersPerPixel(_lat, 16),
        closeTo(MapProjection.metersPerPixel(_lat, 15) / 2, 1e-6),
      );
    });
  });

  group('putting a coordinate on screen', () {
    const viewport = Size(400, 800);

    test('the camera target lands in the middle', () {
      final offset = MapProjection.screenOffset(
        latitude: _lat,
        longitude: _lng,
        cameraLatitude: _lat,
        cameraLongitude: _lng,
        zoom: 16,
        viewport: viewport,
      );

      expect(offset.dx, closeTo(200, 1e-6));
      expect(offset.dy, closeTo(400, 1e-6));
    });

    test('padding moves the middle, because it moves the map own centre', () {
      final offset = MapProjection.screenOffset(
        latitude: _lat,
        longitude: _lng,
        cameraLatitude: _lat,
        cameraLongitude: _lng,
        zoom: 16,
        viewport: viewport,
        padding: const EdgeInsets.only(top: 90, bottom: 150),
      );

      // The camera sits in the middle of what is left after the insets:
      // 30px higher than the middle of the widget.
      expect(offset.dy, closeTo(400 - 30, 1e-6));
    });

    test('north is up and east is right', () {
      final north = MapProjection.screenOffset(
        latitude: _lat + 0.002,
        longitude: _lng,
        cameraLatitude: _lat,
        cameraLongitude: _lng,
        zoom: 16,
        viewport: viewport,
      );
      final east = MapProjection.screenOffset(
        latitude: _lat,
        longitude: _lng + 0.002,
        cameraLatitude: _lat,
        cameraLongitude: _lng,
        zoom: 16,
        viewport: viewport,
      );

      expect(north.dy, lessThan(400));
      expect(east.dx, greaterThan(200));
    });

    test('a point drifts twice as far for each zoom level', () {
      double drift(double zoom) => MapProjection.screenOffset(
        latitude: _lat,
        longitude: _lng + 0.002,
        cameraLatitude: _lat,
        cameraLongitude: _lng,
        zoom: zoom,
        viewport: viewport,
      ).dx - 200;

      expect(drift(16), closeTo(drift(15) * 2, 1e-6));
    });

    test('agrees with the clustering projection', () {
      // Both have to measure the same screen, or a ring would open away from
      // the pin it belongs to.
      const zoom = 17.0;
      final a = MapProjection.toPixels(_lat, _lng, zoom);
      final b = MapProjection.toPixels(_lat + 0.001, _lng + 0.001, zoom);

      final onScreen = MapProjection.screenOffset(
        latitude: _lat + 0.001,
        longitude: _lng + 0.001,
        cameraLatitude: _lat,
        cameraLongitude: _lng,
        zoom: zoom,
        viewport: viewport,
      );

      expect(onScreen.dx - 200, closeTo(b.x - a.x, 1e-6));
      expect(onScreen.dy - 400, closeTo(b.y - a.y, 1e-6));
    });
  });

  group('clustering', () {
    test('leaves well-separated giftboxes alone', () {
      final clusters = MarkerClusterer.cluster(_line(4, 200), zoom: 17);

      expect(clusters, hasLength(4));
      expect(clusters.every((c) => c.isSingle), isTrue);
    });

    test('groups giftboxes dropped from the same spot', () {
      final clusters = MarkerClusterer.cluster([
        _box('a'),
        _box('b'),
        _box('c'),
      ], zoom: 17);

      expect(clusters, hasLength(1));
      expect(clusters.single.items, hasLength(3));
    });

    test('the same set groups at low zoom and separates at high zoom', () {
      // Thirty metres apart: one blob across a city, plainly separate on a
      // street. This is the case a fixed metre threshold cannot decide.
      final boxes = _line(3, 30);

      expect(MarkerClusterer.cluster(boxes, zoom: 14).single.items, hasLength(3));
      expect(MarkerClusterer.cluster(boxes, zoom: 19), hasLength(3));
    });

    test('nothing is lost or counted twice', () {
      final boxes = [
        ..._line(6, 8, prefix: 'tight'),
        ..._line(5, 400, prefix: 'spread'),
      ];
      for (final zoom in [12.0, 14.5, 16.0, 18.0, 20.0]) {
        final clusters = MarkerClusterer.cluster(boxes, zoom: zoom);
        final ids = clusters.expand((c) => c.items).map((g) => g.id).toList();

        expect(ids.toSet(), hasLength(ids.length), reason: 'zoom $zoom');
        expect(ids.toSet(), boxes.map((g) => g.id).toSet(), reason: 'zoom $zoom');
      }
    });

    test('expired giftboxes are dropped rather than grouped', () {
      final stale = DateTime.now().subtract(const Duration(hours: 25));
      final expired = Giftbox(
        id: 'old',
        creator: const GiftboxCreator(id: 'u1', username: 'someone'),
        latitude: _lat,
        longitude: _lng,
        createdAt: stale,
        expiresAt: stale.add(const Duration(hours: 24)),
        distanceMeters: 5,
        canOpen: true,
        media: const [],
      );

      final clusters = MarkerClusterer.cluster([
        _box('a'),
        expired,
      ], zoom: 17);

      expect(clusters, hasLength(1));
      expect(clusters.single.isSingle, isTrue);
      expect(clusters.single.first.id, 'a');
    });

    test('the same input always produces the same groups', () {
      final boxes = _line(9, 12);
      final first = MarkerClusterer.cluster(boxes, zoom: 16);
      final second = MarkerClusterer.cluster(
        boxes.reversed.toList(),
        zoom: 16,
      );

      // Order of the input must not move the pins around, or they rearrange
      // themselves on every refresh.
      expect(
        first.map((c) => c.id).toList(),
        second.map((c) => c.id).toList(),
      );
    });

    test('a group says whether anything in it can be opened', () {
      final closed = MarkerClusterer.cluster([
        _box('a', canOpen: false),
        _box('b', canOpen: false),
      ], zoom: 17).single;
      final mixed = MarkerClusterer.cluster([
        _box('a', canOpen: false),
        _box('b', canOpen: true),
      ], zoom: 17).single;

      expect(closed.hasOpenable, isFalse);
      expect(mixed.hasOpenable, isTrue);
    });
  });

  group('the badge', () {
    test('counts up to five', () {
      expect(MarkerClusterer.label(2), '2');
      expect(MarkerClusterer.label(5), '5');
    });

    test('says 5+ past that, because six and seven mean the same thing', () {
      expect(MarkerClusterer.label(6), '5+');
      expect(MarkerClusterer.label(40), '5+');
    });
  });

  group('a crowd', () {
    test('is ten or more', () {
      expect(MarkerClusterer.hotThreshold, 10);

      final warm = MarkerClusterer.cluster(
        List.generate(9, (i) => _box('g$i')),
        zoom: 17,
      ).single;
      final hot = MarkerClusterer.cluster(
        List.generate(10, (i) => _box('g$i')),
        zoom: 17,
      ).single;

      expect(warm.isHot, isFalse);
      expect(hot.isHot, isTrue);
    });
  });

  group('the ring', () {
    test('gives every member room to be touched', () {
      for (final count in [2, 3, 5, 8, 12]) {
        final layout = MarkerClusterer.ringLayout(count);
        expect(layout, hasLength(count));

        for (var i = 0; i < count; i++) {
          for (var j = i + 1; j < count; j++) {
            expect(
              (layout[i] - layout[j]).distance,
              greaterThan(MarkerClusterer.ringTileSize),
              reason: 'members $i and $j overlap in a ring of $count',
            );
          }
        }
      }
    });

    test('starts at the top and runs clockwise', () {
      final layout = MarkerClusterer.ringLayout(4);

      expect(layout[0].dx, closeTo(0, 1e-9));
      expect(layout[0].dy, lessThan(0), reason: 'first is above the centre');
      expect(layout[1].dx, greaterThan(0), reason: 'second is to the right');
      expect(layout[3].dx, lessThan(0), reason: 'last is to the left');
    });

    test('a finger picks the member it is aimed at', () {
      const count = 4;
      final layout = MarkerClusterer.ringLayout(count);

      for (var i = 0; i < count; i++) {
        // Dead on.
        expect(MarkerClusterer.memberAt(layout[i], count), i);
        // Overshooting stays aimed at the same one: a sweep outward is
        // choosing a direction, not a spot.
        expect(MarkerClusterer.memberAt(layout[i] * 2.5, count), i);
      }
    });

    test('resting in the middle picks nothing', () {
      expect(MarkerClusterer.memberAt(Offset.zero, 5), isNull);
      expect(MarkerClusterer.memberAt(const Offset(8, 8), 5), isNull);
    });

    test('the ring widens as it fills, so it never crowds', () {
      expect(
        MarkerClusterer.ringRadius(12),
        greaterThan(MarkerClusterer.ringRadius(3)),
      );
    });
  });

  group('bounds', () {
    test('the bounds of a group have area even when it is one spot', () {
      final cluster = MarkerClusterer.cluster([
        _box('a'),
        _box('b'),
      ], zoom: 17).single;

      final bounds = MarkerClusterer.boundsOf(cluster);
      expect(bounds.north, greaterThan(bounds.south));
      expect(bounds.east, greaterThan(bounds.west));
    });
  });
}
