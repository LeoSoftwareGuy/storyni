import 'dart:math' as math;

import 'fold_place_text.dart';
import 'place.dart';

/// The offline place list (#487), searchable: suggestions while typing
/// "Where did it happen?", an exact match for existing free text, and the
/// country of a GPS point. Pure Dart; loaded by `placeIndexProvider`.
class PlaceIndex {
  PlaceIndex({
    required this.version,
    required List<Place> countries,
    required List<Place> cities,
  }) : _countryByCode = {for (final c in countries) c.countryCode: c},
       _entries = [
         for (final place in [...countries, ...cities]) _Entry(place),
       ],
       _cities = cities;

  /// Parses the bundled TSV (`tool/build_places.dart` writes it).
  factory PlaceIndex.parse(String tsv) {
    var version = 0;
    final countries = <Place>[];
    final cities = <Place>[];
    for (final line in tsv.split('\n')) {
      if (line.isEmpty) continue;
      final f = line.split('\t');
      switch (f[0]) {
        case 'v':
          version = int.parse(f[1]);
        case 'C' when f.length >= 4:
          countries.add(
            Place(
              kind: PlaceKind.country,
              countryCode: f[1],
              nameEn: f[2],
              nameRu: f[3].isEmpty ? null : f[3],
              aliases: _aliases(f.length > 4 ? f[4] : ''),
            ),
          );
        case 'P' when f.length >= 8:
          cities.add(
            Place(
              kind: PlaceKind.city,
              countryCode: f[1],
              nameEn: f[2],
              nameRu: f[3].isEmpty ? null : f[3],
              aliases: _aliases(f[4]),
              lat: double.parse(f[5]),
              lng: double.parse(f[6]),
              population: int.parse(f[7]),
            ),
          );
      }
    }
    return PlaceIndex(version: version, countries: countries, cities: cities);
  }

  static List<String> _aliases(String field) =>
      field.isEmpty ? const [] : field.split('|');

  /// The list's version: a new one re-runs the country backfill.
  final int version;
  final Map<String, Place> _countryByCode;
  final List<_Entry> _entries;
  final List<Place> _cities;

  /// The country [code] names, if it's on the list.
  Place? country(String code) => _countryByCode[code.toUpperCase()];

  /// What a picked place reads as: "Tallinn, Estonia", or "Estonia".
  String label(Place place, String languageCode) {
    final name = place.name(languageCode);
    if (!place.isCity) return name;
    final country = _countryByCode[place.countryCode];
    return country == null ? name : '$name, ${country.name(languageCode)}';
  }

  /// Up to [limit] places for what the user typed, in English or Russian.
  /// A name starting with the text first, then one with a word starting
  /// with it; countries before cities; bigger cities first. "City,
  /// Country" keeps cities of that country.
  List<Place> search(
    String query, {
    required String languageCode,
    int limit = 6,
  }) {
    var text = query;
    Set<String>? countryCodes;
    final comma = query.lastIndexOf(',');
    if (comma >= 0) {
      final countryPart = foldPlaceText(query.substring(comma + 1));
      text = query.substring(0, comma);
      if (countryPart.isNotEmpty) {
        countryCodes = {
          for (final entry in _entries)
            if (!entry.place.isCity && entry.tier(countryPart) != null)
              entry.place.countryCode,
        };
      }
    }
    final q = foldPlaceText(text);
    if (q.length < 2) return const [];

    final matches = <(_Entry, int)>[];
    for (final entry in _entries) {
      if (countryCodes != null &&
          (!entry.place.isCity ||
              !countryCodes.contains(entry.place.countryCode))) {
        continue;
      }
      final tier = entry.tier(q);
      if (tier != null) matches.add((entry, tier));
    }
    matches.sort((a, b) {
      final byTier = a.$2.compareTo(b.$2);
      if (byTier != 0) return byTier;
      final byKind = a.$1.place.kind.index.compareTo(b.$1.place.kind.index);
      if (byKind != 0) return -byKind; // country (1) before city (0)
      return b.$1.place.population.compareTo(a.$1.place.population);
    });

    final seen = <String>{};
    final result = <Place>[];
    for (final (entry, _) in matches) {
      if (!seen.add(label(entry.place, languageCode))) continue;
      result.add(entry.place);
      if (result.length == limit) break;
    }
    return result;
  }

  /// The place [text] names exactly, for memories saved before
  /// suggestions: a country ("Estonia", "England"), "City, Country"
  /// ("Tallinn, Estonia", "Worcester, England"), or a city alone when it's
  /// clear which one ("Tallinn"; "London" — 10× bigger than any other
  /// London; not "Worcester", UK and US are alike). Anything else is free
  /// text: null.
  Place? exactMatch(String text) {
    final parts = [
      for (final part in text.split(','))
        if (foldPlaceText(part).isNotEmpty) foldPlaceText(part),
    ];
    if (parts.isEmpty) return null;

    if (parts.length == 1) {
      final country = _countryNamed(parts.single);
      if (country != null) return country;
      return _clearCity(_citiesNamed(parts.single));
    }

    final countryCodes = {
      for (final entry in _entries)
        if (!entry.place.isCity && entry.names.contains(parts.last))
          entry.place.countryCode,
    };
    if (countryCodes.isEmpty) return null;
    final cities =
        _citiesNamed(
            parts.first,
          ).where((c) => countryCodes.contains(c.countryCode)).toList()
          ..sort((a, b) => b.population.compareTo(a.population));
    return cities.firstOrNull;
  }

  Place? _countryNamed(String folded) {
    for (final entry in _entries) {
      if (!entry.place.isCity && entry.names.contains(folded)) {
        return entry.place;
      }
    }
    return null;
  }

  List<Place> _citiesNamed(String folded) => [
    for (final entry in _entries)
      if (entry.place.isCity && entry.names.contains(folded)) entry.place,
  ];

  static Place? _clearCity(List<Place> cities) {
    if (cities.isEmpty) return null;
    cities.sort((a, b) => b.population.compareTo(a.population));
    final top = cities.first;
    final rival = cities.skip(1).where((c) => c.countryCode != top.countryCode);
    if (rival.isEmpty || top.population >= 10 * rival.first.population) {
      return top;
    }
    return null;
  }

  /// The country of the listed city nearest to a GPS point, within
  /// [maxKm]; null further out (sea, wilderness). A point right on a
  /// border can get the neighbour — accepted for counting countries.
  String? countryAt(double lat, double lng, {double maxKm = 100}) {
    final maxLatDelta = maxKm / 111.0;
    Place? nearest;
    var nearestKm = maxKm;
    for (final city in _cities) {
      final cityLat = city.lat!;
      if ((cityLat - lat).abs() > maxLatDelta) continue;
      final km = _haversineKm(lat, lng, cityLat, city.lng!);
      if (km <= nearestKm) {
        nearestKm = km;
        nearest = city;
      }
    }
    return nearest?.countryCode;
  }

  static double _haversineKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthKm = 6371.0;
    double rad(double deg) => deg * math.pi / 180;
    final dLat = rad(lat2 - lat1);
    final dLng = rad(lng2 - lng1);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * earthKm * math.asin(math.min(1, math.sqrt(a)));
  }
}

class _Entry {
  _Entry(this.place)
    : names = {
        foldPlaceText(place.nameEn),
        if (place.nameRu != null) foldPlaceText(place.nameRu!),
        for (final alias in place.aliases) foldPlaceText(alias),
      }.where((n) => n.isNotEmpty).toList(growable: false);

  final Place place;
  final List<String> names;

  /// 0 = a name is [q], 1 = a name starts with it, 2 = a word in a name
  /// starts with it; null = no match.
  int? tier(String q) {
    int? best;
    for (final name in names) {
      if (name == q) return 0;
      if (name.startsWith(q)) {
        best = 1;
      } else if (best == null && name.contains(' $q')) {
        best = 2;
      }
    }
    return best;
  }
}
