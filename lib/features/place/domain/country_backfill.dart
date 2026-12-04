import 'package:equatable/equatable.dart';

import '../../../core/places/place.dart';
import '../../../core/places/place_index.dart';

/// A photo with GPS and no country yet.
class BackfillPhoto extends Equatable {
  const BackfillPhoto({required this.id, required this.lat, required this.lng});

  final String id;
  final double lat;
  final double lng;

  @override
  List<Object?> get props => [id, lat, lng];
}

/// A memory with "where" text and no country yet.
class BackfillTrip extends Equatable {
  const BackfillTrip({required this.id, required this.destination});

  final String id;
  final String destination;

  @override
  List<Object?> get props => [id, destination];
}

/// What the one-time country backfill (#487) writes.
class CountryBackfillPlan extends Equatable {
  const CountryBackfillPlan({
    this.photoCountries = const {},
    this.tripPlaces = const {},
  });

  /// Photo id → ISO-2 country of its GPS.
  final Map<String, String> photoCountries;

  /// Memory id → the listed place its "where" text names exactly.
  final Map<String, Place> tripPlaces;

  bool get isEmpty => photoCountries.isEmpty && tripPlaces.isEmpty;

  @override
  List<Object?> get props => [photoCountries, tripPlaces];
}

/// Countries for rows saved before #487: photos by GPS (nearest listed
/// city within 100 km), memories by an exact "where" match ("Tallinn,
/// Estonia", "Worcester, England"). Free text that names no listed place
/// stays without a country.
CountryBackfillPlan planCountryBackfill({
  required PlaceIndex index,
  required List<BackfillPhoto> photos,
  required List<BackfillTrip> trips,
}) {
  final photoCountries = <String, String>{};
  for (final photo in photos) {
    final code = index.countryAt(photo.lat, photo.lng);
    if (code != null) photoCountries[photo.id] = code;
  }
  final tripPlaces = <String, Place>{};
  for (final trip in trips) {
    final place = index.exactMatch(trip.destination);
    if (place != null) tripPlaces[trip.id] = place;
  }
  return CountryBackfillPlan(
    photoCountries: photoCountries,
    tripPlaces: tripPlaces,
  );
}
