import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/location/location_service.dart';
import '../../../core/networking/dio_client.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/domain/gender.dart';
import '../../giftbox/domain/giftbox.dart';
import '../../media/domain/media.dart';
import '../domain/discover_card.dart';

abstract interface class DiscoverRepository {
  /// The cards, free, without their contents.
  Future<DiscoverDeck> deck({
    required double latitude,
    required double longitude,
    Gender? creatorGender,
  });

  /// Pays for one and returns it.
  ///
  /// Safe to call twice for the same Giftbox: the second call returns the same
  /// thing and charges nothing, which is what makes a dropped connection
  /// survivable rather than expensive.
  Future<DiscoverOpened> open({
    required String id,
    required double latitude,
    required double longitude,
  });
}

class MockDiscoverRepository implements DiscoverRepository {
  int _balance = 300;
  final _paid = <String>{};

  static const _cost = 15;

  @override
  Future<DiscoverDeck> deck({
    required double latitude,
    required double longitude,
    Gender? creatorGender,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));

    final cards = List.generate(8, (i) => 'mock-far-$i')
        .where((id) => !_paid.contains(id))
        .map(
          (id) => DiscoverCard(
            id: id,
            creator: GiftboxCreator(
              id: 'far-${id.hashCode.abs() % 40}',
              username: 'gezgin${id.hashCode.abs() % 90}',
              displayName: null,
              avatar: null,
              isFriend: false,
            ),
            city: _cities[id.hashCode.abs() % _cities.length],
            approximateDistanceMeters:
                (4 + id.hashCode.abs() % 60) * 10 * 1000,
            iconId: 'basic',
            mediaCount: 1,
            isPremiumCreator: id.hashCode.isEven,
            createdAt: DateTime.now().subtract(
              Duration(hours: id.hashCode.abs() % 20),
            ),
          ),
        )
        .toList();

    return DiscoverDeck(items: cards, balance: _balance, cost: _cost);
  }

  @override
  Future<DiscoverOpened> open({
    required String id,
    required double latitude,
    required double longitude,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));

    var charged = 0;
    if (!_paid.contains(id)) {
      if (_balance < _cost) {
        throw const AppException(
          code: AppErrorCodes.giftCoinsInsufficient,
          statusCode: 402,
        );
      }
      _balance -= _cost;
      charged = _cost;
      _paid.add(id);
    }

    return DiscoverOpened(
      giftbox: DiscoverGiftbox(
        id: id,
        creator: GiftboxCreator(
          id: 'far-${id.hashCode.abs() % 40}',
          username: 'gezgin${id.hashCode.abs() % 90}',
          displayName: null,
          avatar: null,
          isFriend: false,
        ),
        city: _cities[id.hashCode.abs() % _cities.length],
        approximateDistanceMeters: (4 + id.hashCode.abs() % 60) * 10 * 1000,
        caption: 'Buradan selam',
        iconId: 'basic',
        isPremiumCreator: id.hashCode.isEven,
        createdAt: DateTime.now(),
        media: const <Media>[],
      ),
      balance: _balance,
      charged: charged,
    );
  }

  static const _cities = [
    'Ankara',
    'İzmir',
    'Trabzon',
    'Gaziantep',
    'Konya',
    'Eskişehir',
  ];
}

class ApiDiscoverRepository implements DiscoverRepository {
  ApiDiscoverRepository(this._dio);

  final Dio _dio;

  @override
  Future<DiscoverDeck> deck({
    required double latitude,
    required double longitude,
    Gender? creatorGender,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/discover/deck',
        queryParameters: {
          'latitude': latitude,
          'longitude': longitude,
          if (creatorGender != null) 'gender': creatorGender.wireValue,
        },
      );
      return DiscoverDeck.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }

  @override
  Future<DiscoverOpened> open({
    required String id,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/discover/$id/open',
        data: {'latitude': latitude, 'longitude': longitude},
      );
      return DiscoverOpened.fromJson(response.data!);
    } catch (e) {
      throw DioClient.mapError(e);
    }
  }
}

final discoverRepositoryProvider = Provider<DiscoverRepository>((ref) {
  if (!AppConfig.useLiveGiftboxes) return MockDiscoverRepository();
  return ApiDiscoverRepository(ref.watch(dioClientProvider).dio);
});

/// Which half of the map Discover is dealing from. Null is all of it.
///
/// Its own state rather than the map's, because they are two different
/// questions asked in two different places: narrowing the city you are
/// standing in and narrowing a country are not the same decision, and sharing
/// one value would have each screen silently changing the other.
final discoverGenderFilterProvider = StateProvider<Gender?>((ref) => null);

/// The deck, refetched whenever the filter changes.
final discoverDeckProvider = FutureProvider.autoDispose<DiscoverDeck>((
  ref,
) async {
  final location = await ref.watch(currentLocationProvider.future);
  final gender = ref.watch(discoverGenderFilterProvider);
  return ref
      .watch(discoverRepositoryProvider)
      .deck(
        latitude: location.latitude,
        longitude: location.longitude,
        creatorGender: gender,
      );
});
