import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../mock/mock_data.dart';

enum LocationStatus { unknown, granted, denied, deniedForever, serviceDisabled }

@immutable
class UserLocation {
  const UserLocation({
    required this.latitude,
    required this.longitude,
    required this.status,
    this.isFallback = false,
  });

  final double latitude;
  final double longitude;
  final LocationStatus status;

  /// True when the coordinates are the demo fallback rather than a real fix.
  /// A Giftbox must never be published from a fallback position.
  final bool isFallback;

  static const fallback = UserLocation(
    latitude: MockData.fallbackLat,
    longitude: MockData.fallbackLng,
    status: LocationStatus.unknown,
    isFallback: true,
  );

  bool get isUsable => status == LocationStatus.granted && !isFallback;
}

/// Thin wrapper over geolocator so screens never touch the plugin directly.
class LocationService {
  const LocationService();

  Future<LocationStatus> checkPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationStatus.serviceDisabled;
    }
    final permission = await Geolocator.checkPermission();
    return _map(permission);
  }

  Future<LocationStatus> requestPermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationStatus.serviceDisabled;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return _map(permission);
  }

  Future<UserLocation> currentLocation() async {
    final status = await checkPermission();
    if (status != LocationStatus.granted) {
      return UserLocation(
        latitude: UserLocation.fallback.latitude,
        longitude: UserLocation.fallback.longitude,
        status: status,
        isFallback: true,
      );
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      return UserLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        status: LocationStatus.granted,
      );
    } catch (_) {
      // Timeout or no fix yet — fall back to the last known position.
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) {
        return UserLocation(
          latitude: last.latitude,
          longitude: last.longitude,
          status: LocationStatus.granted,
        );
      }
      return UserLocation(
        latitude: UserLocation.fallback.latitude,
        longitude: UserLocation.fallback.longitude,
        status: LocationStatus.granted,
        isFallback: true,
      );
    }
  }

  Future<void> openAppSettings() => Geolocator.openAppSettings();

  /// The OS toggle for location services themselves, not this app's grant.
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  static LocationStatus _map(LocationPermission permission) =>
      switch (permission) {
        LocationPermission.always ||
        LocationPermission.whileInUse => LocationStatus.granted,
        LocationPermission.deniedForever => LocationStatus.deniedForever,
        _ => LocationStatus.denied,
      };
}

final locationServiceProvider = Provider<LocationService>(
  (ref) => const LocationService(),
);

/// Current position, refreshable via `ref.invalidate(currentLocationProvider)`.
final currentLocationProvider = FutureProvider<UserLocation>((ref) async {
  return ref.watch(locationServiceProvider).currentLocation();
});
