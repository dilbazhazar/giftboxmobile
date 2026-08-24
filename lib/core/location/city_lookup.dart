import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';

/// The name of the town a Giftbox was dropped in.
///
/// Resolved on the device, by the geocoder the platform already ships, and
/// stamped onto the Giftbox once at publish time. Discover is not allowed to
/// publish the pin — a stranger four hundred kilometres away, chosen for
/// somebody by which half of the map they are not in, is not a person whose
/// address anybody should be handed — so a town is the most that can be said,
/// and this is where it comes from.
///
/// Resolved once, at creation, rather than on every read. A hundred lookups
/// per swipe against a billed web service would be paying repeatedly for a
/// string the phone that dropped it already knew.
///
/// Every failure returns null, and null is a working answer: the card falls
/// back to a rounded distance, which is vaguer and never wrong. There is no
/// retry and no error surfaced. Somebody who is offline, or on a device whose
/// geocoder has nothing for a stretch of coastline, should still be able to
/// leave a Giftbox.
class CityLookup {
  const CityLookup();

  Future<String?> of(double latitude, double longitude) async {
    try {
      final places = await placemarkFromCoordinates(latitude, longitude);
      if (places.isEmpty) return null;

      final place = places.first;

      // In order of how people would answer "where are you". `locality` is
      // the town; the two administrative areas are what a geocoder falls back
      // to out in the country, where the nearest named place is a province.
      for (final candidate in [
        place.locality,
        place.subAdministrativeArea,
        place.administrativeArea,
      ]) {
        final value = candidate?.trim();
        if (value != null && value.isNotEmpty) return value;
      }
      return null;
    } catch (error) {
      // Offline, no platform geocoder, a coordinate it has nothing for. All
      // of them mean the same thing here, and none of them is worth stopping
      // somebody from leaving a Giftbox over.
      debugPrint('City lookup failed: $error');
      return null;
    }
  }
}
