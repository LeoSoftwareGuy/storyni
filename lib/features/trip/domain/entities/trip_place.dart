import 'package:equatable/equatable.dart';

import '../../../../core/places/place.dart';

/// A place picked from the offline list for "Where did it happen?" (#487):
/// what a memory stores next to its free-text `destination`. Its country
/// counts toward the Countries stat; free text alone never does.
class TripPlace extends Equatable {
  const TripPlace({
    required this.countryCode,
    this.city,
    this.lat,
    this.lng,
  });

  /// A picked city keeps its English name and coordinates; a picked country
  /// only its code.
  factory TripPlace.fromPlace(Place place) => TripPlace(
    countryCode: place.countryCode,
    city: place.isCity ? place.nameEn : null,
    lat: place.lat,
    lng: place.lng,
  );

  /// ISO 3166-1 alpha-2 ("EE").
  final String countryCode;
  final String? city;
  final double? lat;
  final double? lng;

  @override
  List<Object?> get props => [countryCode, city, lat, lng];
}
