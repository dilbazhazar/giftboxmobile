import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/core/mock/mock_data.dart';
import 'package:giftbox/core/utils/geo.dart';
import 'package:giftbox/features/giftbox/data/giftbox_repository.dart';
import 'package:giftbox/features/giftbox/domain/giftbox.dart';

void main() {
  const userLat = 41.0;
  const userLng = 29.0;

  group('access radius entitlement', () {
    test('free users get 1 km', () {
      expect(AccessRadius.forUser(isPremium: false), 1000);
    });

    test('premium users get 30 km', () {
      expect(AccessRadius.forUser(isPremium: true), 30000);
    });
  });

  group('giftbox creation', () {
    test('lives for exactly 24 hours', () async {
      final repository = MockGiftboxRepository();
      final giftbox = await repository.create(
        const CreateGiftboxRequest(latitude: 41.0, longitude: 29.0),
      );

      expect(
        giftbox.expiresAt.difference(giftbox.createdAt),
        const Duration(hours: 24),
      );
      expect(giftbox.isExpired, isFalse);
    });

    test('is pinned to the coordinates captured at publish time', () async {
      final repository = MockGiftboxRepository();
      final giftbox = await repository.create(
        const CreateGiftboxRequest(latitude: 41.0082, longitude: 28.9784),
      );

      expect(giftbox.latitude, 41.0082);
      expect(giftbox.longitude, 28.9784);
    });

    test('belongs to its creator and is not addressed to anyone', () async {
      final repository = MockGiftboxRepository();
      final giftbox = await repository.create(
        const CreateGiftboxRequest(latitude: 41.0, longitude: 29.0),
      );

      // Compile-time guard: the request carries media, caption, icon and the
      // captured coordinates — no recipient, no category.
      expect(giftbox.isMine, isTrue);
      expect(giftbox.creator.id, MockData.currentUser.id);
    });

    test('accepts one or two photos and rejects anything else', () {
      bool valid(int count) => CreateGiftboxRequest(
        latitude: 0,
        longitude: 0,
        localMediaPaths: List.filled(count, '/tmp/photo.jpg'),
      ).hasValidMediaCount;

      expect(valid(0), isFalse);
      expect(valid(1), isTrue);
      expect(valid(2), isTrue);
      expect(valid(3), isFalse);
    });

    test('carries the media it was created with', () async {
      final repository = MockGiftboxRepository();
      final giftbox = await repository.create(
        const CreateGiftboxRequest(
          latitude: 41.0,
          longitude: 29.0,
          localMediaPaths: ['/tmp/a.jpg', '/tmp/b.jpg'],
        ),
      );

      expect(giftbox.media.map((m) => m.localPath).toList(), [
        '/tmp/a.jpg',
        '/tmp/b.jpg',
      ]);
    });
  });

  group('map consistency', () {
    test('reported distance matches the plotted coordinates', () async {
      final repository = MockGiftboxRepository();
      final boxes = await repository.nearby(
        latitude: userLat,
        longitude: userLng,
      );

      for (final giftbox in boxes) {
        final actual = Geo.distanceMeters(
          userLat,
          userLng,
          giftbox.latitude,
          giftbox.longitude,
        );
        // A box drawn inside the radius circle must not claim to be far away.
        expect(
          (actual - giftbox.distanceMeters).abs(),
          lessThanOrEqualTo(2),
          reason:
              'giftbox ${giftbox.id} is plotted ${actual}m away but '
              'reports ${giftbox.distanceMeters}m',
        );
      }
    });

    test('openability agrees with the free access radius', () async {
      final repository = MockGiftboxRepository();
      final boxes = await repository.nearby(
        latitude: userLat,
        longitude: userLng,
      );

      for (final giftbox in boxes.where((g) => !g.isMine)) {
        expect(
          giftbox.canOpen,
          giftbox.distanceMeters <= AccessRadius.free,
          reason: 'giftbox ${giftbox.id} at ${giftbox.distanceMeters}m',
        );
      }
    });

    test('every giftbox carries between one and two photos', () async {
      final repository = MockGiftboxRepository();
      final boxes = await repository.nearby(
        latitude: userLat,
        longitude: userLng,
      );

      for (final giftbox in boxes) {
        expect(giftbox.media.length, greaterThanOrEqualTo(Giftbox.minMedia));
        expect(giftbox.media.length, lessThanOrEqualTo(Giftbox.maxMedia));
      }
    });
  });

  group('opening authorization', () {
    test('a box outside the radius cannot be opened', () async {
      final repository = MockGiftboxRepository();
      final boxes = await repository.nearby(
        latitude: userLat,
        longitude: userLng,
      );
      final outOfRange = boxes.firstWhere((g) => g.distanceMeters > 1000);

      expect(
        () => repository.open(
          outOfRange.id,
          latitude: userLat,
          longitude: userLng,
        ),
        throwsA(isA<Exception>()),
      );
    });

    test('a box within the radius opens', () async {
      final repository = MockGiftboxRepository();
      final boxes = await repository.nearby(
        latitude: userLat,
        longitude: userLng,
      );
      final inRange = boxes.firstWhere((g) => g.canOpen && !g.isMine);

      final opened = await repository.open(
        inRange.id,
        latitude: userLat,
        longitude: userLng,
      );
      expect(opened.id, inRange.id);
    });
  });

  group('reach privacy', () {
    test("another creator's viewers are never exposed", () async {
      final repository = MockGiftboxRepository();
      final boxes = await repository.nearby(
        latitude: userLat,
        longitude: userLng,
      );

      for (final giftbox in boxes.where((g) => !g.isMine)) {
        expect(giftbox.viewers, isEmpty);
        expect(giftbox.viewCount, 0);
      }
    });

    test('your own giftboxes do carry their reach', () async {
      final repository = MockGiftboxRepository();
      // Read from your own list, not from the map: the map is what other
      // people left, and yours are no longer on it.
      final mine = await repository.mine(
        latitude: userLat,
        longitude: userLng,
      );

      expect(mine, isNotEmpty);
      expect(mine.every((g) => g.isMine), isTrue);
      expect(mine.any((g) => g.viewCount > 0 && g.viewers.isNotEmpty), isTrue);
    });

    test('the map carries none of your own', () async {
      final repository = MockGiftboxRepository();
      final boxes = await repository.nearby(
        latitude: userLat,
        longitude: userLng,
      );

      expect(boxes, isNotEmpty);
      expect(boxes.any((g) => g.isMine), isFalse);
    });

    test('a giftbox you just dropped is on your list, not on the map',
        () async {
      final repository = MockGiftboxRepository();
      final dropped = await repository.create(
        const CreateGiftboxRequest(latitude: userLat, longitude: userLng),
      );

      final map = await repository.nearby(
        latitude: userLat,
        longitude: userLng,
      );
      final mine = await repository.mine(
        latitude: userLat,
        longitude: userLng,
      );

      expect(map.map((g) => g.id), isNot(contains(dropped.id)));
      expect(mine.map((g) => g.id), contains(dropped.id));
    });
  });
}
