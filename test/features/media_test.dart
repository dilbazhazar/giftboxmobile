import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:giftbox/features/media/data/cloudflare_image_url_builder.dart';
import 'package:giftbox/features/media/data/media_service.dart';
import 'package:giftbox/features/media/domain/media.dart';

void main() {
  group('media variants', () {
    test('every variant names a Cloudflare variant and a pixel size', () {
      for (final variant in MediaVariant.values) {
        expect(variant.cloudflareName, isNotEmpty);
        expect(variant.pixels, greaterThan(0));
      }
    });

    test('avatar variants climb in size', () {
      expect(
        MediaVariant.avatarSmall.pixels,
        lessThan(MediaVariant.avatarMedium.pixels),
      );
      expect(
        MediaVariant.avatarMedium.pixels,
        lessThan(MediaVariant.avatarLarge.pixels),
      );
    });
  });

  group('delivery urls', () {
    test('an image id alone is not enough without an account hash', () {
      // `CF_ACCOUNT_HASH` is not defined in tests, so no URL can be forged.
      expect(
        CloudflareImageUrlBuilder.url('abc123', MediaVariant.avatarSmall),
        isNull,
      );
    });

    test('a local file resolves to its path, whatever the variant', () {
      final media = Media.local('/tmp/photo.jpg', type: MediaType.giftbox);
      expect(
        CloudflareImageUrlBuilder.source(media, MediaVariant.giftboxFull),
        '/tmp/photo.jpg',
      );
    });

    test('a plain url is passed through', () {
      final media = Media.url('https://example.com/a.png', type: MediaType.post);
      expect(
        CloudflareImageUrlBuilder.source(media, MediaVariant.giftboxThumbnail),
        'https://example.com/a.png',
      );
    });

    test('private media never resolves to a client-built url', () {
      // Its URL has to be signed by the backend after a permission check.
      const media = Media(
        id: 'm1',
        type: MediaType.giftbox,
        cloudflareImageId: 'abc123',
        visibility: MediaVisibility.private,
      );
      expect(
        CloudflareImageUrlBuilder.source(media, MediaVariant.giftboxFull),
        isNull,
      );
    });

    test('deleted media renders nothing', () {
      final media = Media(
        id: 'm2',
        type: MediaType.giftbox,
        directUrl: 'https://example.com/a.png',
        deletedAt: DateTime.now(),
      );
      expect(
        CloudflareImageUrlBuilder.source(media, MediaVariant.giftboxFull),
        isNull,
      );
    });
  });

  group('wire values', () {
    test('types and visibilities round-trip', () {
      for (final type in MediaType.values) {
        expect(MediaType.fromWire(type.wireValue), type);
      }
      for (final visibility in MediaVisibility.values) {
        expect(MediaVisibility.fromWire(visibility.wireValue), visibility);
      }
    });

    test('unknown visibility is treated as public, not as an error', () {
      expect(MediaVisibility.fromWire('WAT'), MediaVisibility.public);
    });
  });

  group('upload session', () {
    test('an expiry in the past marks the session unusable', () {
      final expired = MediaUploadSession(
        mediaId: 'm',
        uploadUrl: 'https://upload',
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      expect(expired.isExpired, isTrue);
    });

    test('no expiry means the backend did not set one', () {
      const session = MediaUploadSession(mediaId: 'm', uploadUrl: 'https://u');
      expect(session.isExpired, isFalse);
    });
  });

  group('local media service', () {
    test('upload keeps the bytes on the device', () async {
      final service = LocalMediaService();
      final bytes = Uint8List.fromList([1, 2, 3, 4]);

      final media = await service.upload(
        type: MediaType.avatar,
        bytes: bytes,
      );

      expect(media.type, MediaType.avatar);
      expect(media.base64Bytes, base64Encode(bytes));
      expect(media.isUploaded, isFalse, reason: 'nothing reached Cloudflare');
    });
  });
}
