import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/location/location_service.dart';
import '../../../core/mock/mock_data.dart';
import '../../../core/networking/dio_client.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../media/data/media_service.dart';
import '../../media/domain/media.dart';
import '../../auth/domain/gender.dart';
import '../../map/presentation/gender_filter.dart';
import '../domain/giftbox.dart';

/// Access radius in metres. Displayed by the client for context only — the
/// server recomputes it from the subscription on every map query and open
/// attempt, and its answer is the only one that counts.
abstract final class AccessRadius {
  static const int free = 1000;
  static const int premium = 30000;

  static int forUser({required bool isPremium}) => isPremium ? premium : free;
}

class CreateGiftboxRequest {
  const CreateGiftboxRequest({
    required this.latitude,
    required this.longitude,
    this.caption,
    this.mediaAssetIds = const [],
    this.localMediaPaths = const [],
    this.iconId = 'basic',
    this.city,
  });

  /// Captured at publish time from the device. There is no picker, and the
  /// value is never editable afterwards.
  final double latitude;
  final double longitude;

  final String? caption;

  /// One or two confirmed uploads, in display order.
  final List<String> mediaAssetIds;

  /// Local file paths, used before the media upload step exists.
  final List<String> localMediaPaths;

  final String iconId;

  /// The town, as the device's geocoder named it. Null when it could not.
  ///
  /// Best effort and never blocking: a Giftbox with no town still works
  /// everywhere, and Discover falls back to a rounded distance.
  final String? city;

  bool get hasValidMediaCount {
    final count = localMediaPaths.isNotEmpty
        ? localMediaPaths.length
        : mediaAssetIds.length;
    return count >= Giftbox.minMedia && count <= Giftbox.maxMedia;
  }
}

abstract interface class GiftboxRepository {
  Future<List<Giftbox>> nearby({
    required double latitude,
    required double longitude,
    Gender? creatorGender,
  });
  Future<Giftbox> byId(String id);

  /// The caller's own live Giftboxes.
  ///
  /// A separate read from [nearby], because the map no longer carries them —
  /// and because a Giftbox left across town is still yours to see, which a
  /// radius search would hide.
  Future<List<Giftbox>> mine({double? latitude, double? longitude});

  /// Server-authoritative open. Throws [AppException] with
  /// `GIFTBOX_OUT_OF_RANGE` / `GIFTBOX_EXPIRED` when not permitted.
  Future<Giftbox> open(
    String id, {
    required double latitude,
    required double longitude,
  });

  Future<Giftbox> create(CreateGiftboxRequest request);

  /// Takes one of your own Giftboxes back.
  ///
  /// The endpoint has existed since the beginning and nothing ever called it,
  /// which meant a photograph dropped at somebody's exact location could not
  /// be withdrawn — by them, or by anybody. The server checks ownership; this
  /// is only the way to ask.
  Future<void> remove(String id);

  Future<List<GiftboxIcon>> icons();
}

class MockGiftboxRepository implements GiftboxRepository {
  @override
  Future<void> remove(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    _seeded?.removeWhere((g) => g.id == id);
  }

  MockGiftboxRepository();

  final List<Giftbox> _created = [];
  List<Giftbox>? _seeded;

  @override
  Future<List<Giftbox>> nearby({
    required double latitude,
    required double longitude,
    Gender? creatorGender,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    _seeded ??= [
      ...MockData.myGiftboxesAround(latitude, longitude),
      ...MockData.giftboxesAround(latitude, longitude),
    ];
    final all = [..._created, ..._seeded!]
      ..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    // Your own drops are not discoveries, so they are not on the map.
    return all.where((g) => !g.isExpired && !g.isMine).toList();
  }

  @override
  Future<List<Giftbox>> mine({double? latitude, double? longitude}) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    _seeded ??= [
      ...MockData.myGiftboxesAround(latitude ?? 41.0, longitude ?? 29.0),
      ...MockData.giftboxesAround(latitude ?? 41.0, longitude ?? 29.0),
    ];
    return [..._created, ..._seeded!]
        .where((g) => g.isMine && !g.isExpired)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Giftbox> byId(String id) async {
    final all = [..._created, ...?_seeded];
    final match = all.where((g) => g.id == id);
    if (match.isEmpty) {
      throw const AppException(
        code: AppErrorCodes.giftboxNotFound,
        statusCode: 404,
      );
    }
    return match.first;
  }

  @override
  Future<Giftbox> open(
    String id, {
    required double latitude,
    required double longitude,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final giftbox = await byId(id);
    if (giftbox.isExpired) {
      throw const AppException(
        code: AppErrorCodes.giftboxExpired,
        statusCode: 410,
      );
    }
    if (!giftbox.canOpen) {
      throw const AppException(
        code: AppErrorCodes.giftboxOutOfRange,
        statusCode: 403,
      );
    }
    return giftbox;
  }

  @override
  Future<Giftbox> create(CreateGiftboxRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final now = DateTime.now();
    final me = MockData.currentUser;
    final giftbox = Giftbox(
      id: 'gb_local_${now.millisecondsSinceEpoch}',
      creator: GiftboxCreator(
        id: me.id,
        username: me.username,
        displayName: me.displayName,
        avatar: me.avatar,
      ),
      latitude: request.latitude,
      longitude: request.longitude,
      createdAt: now,
      // Always 24 hours, always computed away from the client's wishes.
      expiresAt: now.add(const Duration(hours: 24)),
      distanceMeters: 0,
      canOpen: true,
      isMine: true,
      media: request.localMediaPaths.isEmpty
          ? [
              Media.url(
                MockData.portrait('mine${now.second}'),
                type: MediaType.giftbox,
              ),
            ]
          : [
              for (final path in request.localMediaPaths)
                Media.local(path, type: MediaType.giftbox),
            ],
      caption: request.caption,
      iconId: request.iconId,
    );
    _created.insert(0, giftbox);
    return giftbox;
  }

  @override
  Future<List<GiftboxIcon>> icons() async => MockData.icons;
}

class ApiGiftboxRepository implements GiftboxRepository {
  ApiGiftboxRepository(this._dio, this._media);

  final Dio _dio;
  final MediaService _media;

  @override
  Future<List<Giftbox>> nearby({
    required double latitude,
    required double longitude,
    Gender? creatorGender,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/map/giftboxes',
        queryParameters: {
          'latitude': latitude,
          'longitude': longitude,
          // Omitted rather than sent as null when the filter is off. The
          // server tells an unreadable filter apart from an absent one and
          // refuses the first, which is what keeps a typo from quietly
          // handing back the whole map to somebody who asked for half of it.
          if (creatorGender != null) 'gender': creatorGender.wireValue,
        },
      );
      final items = response.data!['items'] as List<dynamic>;
      return items
          .map((e) => Giftbox.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<List<Giftbox>> mine({double? latitude, double? longitude}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/giftboxes/mine',
        queryParameters: {
          if (latitude != null) 'latitude': latitude,
          if (longitude != null) 'longitude': longitude,
        },
      );
      final items = response.data!['items'] as List<dynamic>;
      return items
          .map((e) => Giftbox.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<Giftbox> byId(String id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/giftboxes/$id');
      return Giftbox.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<Giftbox> open(
    String id, {
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/giftboxes/$id/open',
        data: {'latitude': latitude, 'longitude': longitude},
      );
      return Giftbox.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<Giftbox> create(CreateGiftboxRequest request) async {
    // The photos are uploaded and confirmed before the Giftbox exists: one
    // that referenced media the server never received would be broken from
    // the moment it was dropped.
    final mediaIds = <String>[...request.mediaAssetIds];
    for (final path in request.localMediaPaths) {
      final uploaded = await _media.upload(
        type: MediaType.giftbox,
        bytes: await File(path).readAsBytes(),
        filename: path.split(Platform.pathSeparator).last,
      );
      mediaIds.add(uploaded.id);
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/giftboxes',
        data: {
          'latitude': request.latitude,
          'longitude': request.longitude,
          'caption': request.caption,
          if (request.city != null) 'city': request.city,
          'mediaIds': mediaIds,
          'iconId': request.iconId,
        },
      );
      return Giftbox.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<void> remove(String id) async {
    try {
      await _dio.delete<void>('/giftboxes/$id');
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  // The glyphs ship with the app, so the catalogue is a client asset. The
  // server only ever stores which one was chosen.
  Future<List<GiftboxIcon>> icons() async => MockData.icons;
}

final giftboxRepositoryProvider = Provider<GiftboxRepository>((ref) {
  if (!AppConfig.useLiveGiftboxes) return MockGiftboxRepository();
  return ApiGiftboxRepository(
    ref.watch(dioClientProvider).dio,
    ref.watch(mediaServiceProvider),
  );
});

/// Giftboxes around the current position, refreshed by invalidating this
/// provider (pull to refresh, after a create, on a realtime event).
final nearbyGiftboxesProvider = FutureProvider<List<Giftbox>>((ref) async {
  final location = await ref.watch(currentLocationProvider.future);
  // Watched rather than read, so flipping the filter refetches the map. The
  // narrowing happens on the server: sifting a list the client already holds
  // would look identical until somebody panned, and then show a half-empty
  // map made of whatever the last unfiltered query happened to contain.
  final gender = ref.watch(mapGenderFilterProvider);
  return ref
      .watch(giftboxRepositoryProvider)
      .nearby(
        latitude: location.latitude,
        longitude: location.longitude,
        creatorGender: gender,
      );
});

final giftboxIconsProvider = FutureProvider<List<GiftboxIcon>>(
  (ref) => ref.watch(giftboxRepositoryProvider).icons(),
);

/// Radius the current user is entitled to, for map visualisation only.
final accessRadiusProvider = Provider<int>((ref) {
  final user = ref.watch(currentUserProvider);
  return AccessRadius.forUser(isPremium: user?.isPremium ?? false);
});

/// Giftboxes the current user dropped, newest first. Powers the profile tab
/// where the creator sees their own reach.
///
/// Read on its own rather than sifted out of the map's answer: the map no
/// longer carries your own drops at all, and this one is not bounded by the
/// access radius, so a Giftbox you left across town still appears.
final myGiftboxesProvider = FutureProvider<List<Giftbox>>((ref) async {
  final location = await ref.watch(currentLocationProvider.future);
  return ref
      .watch(giftboxRepositoryProvider)
      .mine(latitude: location.latitude, longitude: location.longitude);
});

/// Nearest openable Giftbox — drives the map's bottom banner.
final nearestGiftboxProvider = Provider<Giftbox?>((ref) {
  final boxes = ref.watch(nearbyGiftboxesProvider).valueOrNull;
  if (boxes == null) return null;
  // Your own Giftbox is not a discovery, so it never fills the banner. The
  // server already leaves them out; this is the same rule stated where the
  // banner is decided, so a fixture set cannot break it either.
  final others = boxes.where((g) => !g.isMine).toList();
  if (others.isEmpty) return null;
  return others.reduce((a, b) => a.distanceMeters <= b.distanceMeters ? a : b);
});
