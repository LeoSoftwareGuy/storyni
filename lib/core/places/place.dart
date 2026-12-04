import 'package:equatable/equatable.dart';

enum PlaceKind { city, country }

/// A city or a country from the bundled offline place list (#487, GeoNames
/// cities with ≥ 15k people and every country).
class Place extends Equatable {
  const Place({
    required this.kind,
    required this.countryCode,
    required this.nameEn,
    this.nameRu,
    this.aliases = const [],
    this.lat,
    this.lng,
    this.population = 0,
  });

  final PlaceKind kind;

  /// ISO 3166-1 alpha-2, upper case ("EE").
  final String countryCode;
  final String nameEn;

  /// Null when GeoNames has no Russian name: Russian UI shows [nameEn].
  final String? nameRu;

  /// Other spellings people type ("München", "England", "USA").
  final List<String> aliases;

  /// A city's coordinates; null for a country.
  final double? lat;
  final double? lng;
  final int population;

  bool get isCity => kind == PlaceKind.city;

  /// The name in [languageCode] (`en` / `ru`), English as the fallback.
  String name(String languageCode) =>
      languageCode == 'ru' ? (nameRu ?? nameEn) : nameEn;

  @override
  List<Object?> get props => [kind, countryCode, nameEn, lat, lng];
}
