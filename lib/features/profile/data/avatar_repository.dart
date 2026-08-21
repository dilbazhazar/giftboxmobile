import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/networking/dio_client.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/storage/app_preferences.dart';
import '../../auth/data/auth_repository.dart';
import '../../media/data/media_service.dart';
import '../../media/domain/media.dart';

/// Storing and removing the profile photo.
///
/// The order matters (mvp v2 §30): the new image is written and confirmed
/// *before* the old reference is dropped, so a failed upload never leaves the
/// account without an avatar.
abstract interface class AvatarRepository {
  /// [pngBytes] is the already-cropped square the user approved.
  Future<void> update(Uint8List pngBytes);

  Future<void> remove();
}

class MockAvatarRepository implements AvatarRepository {
  MockAvatarRepository(this._prefs);

  final AppPreferences _prefs;

  @override
  Future<void> update(Uint8List pngBytes) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    // Base64 is the stopgap while media has nowhere else to live; the crop
    // keeps it small enough for that to be reasonable.
    await _prefs.setProfile(avatarBase64: base64Encode(pngBytes));
    await _prefs.clearAvatarUrl();
  }

  @override
  Future<void> remove() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await _prefs.clearAvatar();
  }
}

/// Backed by the shared media pipeline.
///
/// Avatars do not get their own upload path (mvp v2 §20): the same
/// [MediaService] serves Giftbox photos, posts and attachments, so the
/// Cloudflare details live in exactly one place.
class ApiAvatarRepository implements AvatarRepository {
  ApiAvatarRepository(this._dio, this._media);

  final Dio _dio;
  final MediaService _media;

  @override
  Future<void> update(Uint8List pngBytes) async {
    // Upload and confirm first; the account is only pointed at the new image
    // once it is known to exist.
    final media = await _media.upload(
      type: MediaType.avatar,
      bytes: pngBytes,
      filename: 'avatar.png',
    );
    try {
      await _dio.put<void>('/users/me/avatar', data: {'mediaId': media.id});
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<void> remove() async {
    try {
      await _dio.delete<void>('/users/me/avatar');
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }
}

final avatarRepositoryProvider = Provider<AvatarRepository>((ref) {
  if (!AppConfig.useLiveGiftboxes) {
    return MockAvatarRepository(ref.watch(appPreferencesProvider));
  }
  return ApiAvatarRepository(
    ref.watch(dioClientProvider).dio,
    ref.watch(mediaServiceProvider),
  );
});
