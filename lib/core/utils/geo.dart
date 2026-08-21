import 'dart:math' as math;

/// Great-circle distance helpers.
///
/// The server is the authority on distance (PostGIS `ST_DWithin`); this exists
/// so locally created and fixture Giftboxes report a distance that matches
/// where they are actually drawn on the map.
abstract final class Geo {
  static const double _earthRadiusMeters = 6371008.8;

  static int distanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return (_earthRadiusMeters * c).round();
  }

  /// Offsets a coordinate by a north/east distance in metres. Used to place
  /// fixtures at a known distance from the viewer.
  static (double lat, double lng) offset(
    double lat,
    double lng, {
    required double northMeters,
    required double eastMeters,
  }) {
    final dLat = northMeters / _earthRadiusMeters;
    final dLng = eastMeters / (_earthRadiusMeters * math.cos(_toRadians(lat)));
    return (lat + _toDegrees(dLat), lng + _toDegrees(dLng));
  }

  static double _toRadians(double degrees) => degrees * math.pi / 180;
  static double _toDegrees(double radians) => radians * 180 / math.pi;
}
