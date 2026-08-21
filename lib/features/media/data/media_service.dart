import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/networking/dio_client.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/media.dart';
import 'cloudflare_image_url_builder.dart';

/// Everything the app does with media, behind one seam.
///
/// Storage is Cloudflare Images today. Should the media volume justify moving
/// to R2 + Images Transformations later, only an implementation of this
/// interface changes — no screen, model or repository has to.
abstract interface class MediaService {
  /// Asks the backend for a one-time upload target.
  Future<MediaUploadSession> createUploadSession(MediaType type);

  /// Full round trip: session, direct upload, confirmation.
  Future<Media> upload({
    required MediaType type,
    required Uint8List bytes,
    String filename,
  });

  Future<void> delete(String mediaId);

  /// What to render for [media] at [variant].
  ///
  /// Public images resolve locally from the image id; private ones require a
  /// short-lived signed URL, which only the backend can mint.
  Future<String?> resolveUrl(Media media, MediaVariant variant);
}

class CloudflareMediaService implements MediaService {
  CloudflareMediaService(this._dio, this._uploadDio);

  final Dio _dio;

  /// A bare client for the pre-signed upload: our Authorization header must
  /// not travel to a third party.
  final Dio _uploadDio;

  @override
  Future<MediaUploadSession> createUploadSession(MediaType type) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/media/upload-session',
        data: {'type': type.wireValue},
      );
      return MediaUploadSession.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<Media> upload({
    required MediaType type,
    required Uint8List bytes,
    String filename = 'upload.png',
  }) async {
    final session = await createUploadSession(type);

    try {
      // A relative target is our own API and needs the bearer token; an
      // absolute one is a pre-signed third-party URL that must never see it.
      final isOwnOrigin = session.uploadUrl.startsWith('/');
      final client = isOwnOrigin ? _dio : _uploadDio;
      final path = isOwnOrigin
          // The session URL already carries the version prefix.
          ? '${AppConfig.apiBaseUrl}${session.uploadUrl}'
          : session.uploadUrl;

      final response = await client.put<Map<String, dynamic>>(
        path,
        data: Stream.fromIterable([bytes]),
        options: Options(
          headers: {
            Headers.contentLengthHeader: bytes.length,
            Headers.contentTypeHeader: 'application/octet-stream',
          },
        ),
      );
      // The row is only usable once the server has seen the bytes itself.
      return Media.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<void> delete(String mediaId) async {
    try {
      await _dio.delete<void>('/media/$mediaId');
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<String?> resolveUrl(Media media, MediaVariant variant) async {
    if (!media.isPrivate) {
      return CloudflareImageUrlBuilder.source(media, variant);
    }
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/media/${media.id}/url',
        queryParameters: {'variant': variant.cloudflareName},
      );
      return response.data?['url'] as String?;
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }
}

/// Keeps media on the device until the backend exists.
///
/// It implements the same contract, so the screens above it are already
/// written against the real thing.
class LocalMediaService implements MediaService {
  @override
  Future<MediaUploadSession> createUploadSession(MediaType type) async =>
      MediaUploadSession(
        mediaId: 'local_${DateTime.now().microsecondsSinceEpoch}',
        uploadUrl: 'local://',
      );

  @override
  Future<Media> upload({
    required MediaType type,
    required Uint8List bytes,
    String filename = 'upload.png',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return Media.bytes(base64Encode(bytes), type: type);
  }

  @override
  Future<void> delete(String mediaId) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }

  @override
  Future<String?> resolveUrl(Media media, MediaVariant variant) async =>
      CloudflareImageUrlBuilder.source(media, variant);
}

final mediaServiceProvider = Provider<MediaService>((ref) {
  if (!AppConfig.useLiveGiftboxes) return LocalMediaService();
  return CloudflareMediaService(ref.watch(dioClientProvider).dio, Dio());
});
