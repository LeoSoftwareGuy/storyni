// Builds the offline place list (#487): `assets/places/places.tsv.gz`.
//
// Run by hand when the list should be refreshed, never in CI:
//
//   dart run tool/build_places.dart <geonames-dir>
//
// <geonames-dir> holds, unzipped, from https://download.geonames.org/export/dump/:
//   cities15000.txt     cities with ≥ 15k people
//   countryInfo.txt     ISO-2 codes, English country names
//   alternateNamesV2.txt  only its `en` and `ru` names are read
//
// GeoNames data is CC BY 4.0 (https://www.geonames.org) — the app credits it
// in its licenses (lib/core/places/place_license.dart).
//
// Output, gzipped TSV, one row per line:
//   v<TAB><version>
//   C<TAB>CC<TAB>English<TAB>Russian<TAB>aliases (|-separated)
//   P<TAB>CC<TAB>English<TAB>Russian<TAB>aliases (|-separated)<TAB>lat<TAB>lng<TAB>population
// Russian is empty when GeoNames has none; lat/lng are rounded to 3 places
// (~100 m), plenty for suggestions and the nearest-city country lookup.
import 'dart:convert';
import 'dart:io';

/// Bump when the list's content changes: the app re-runs its country
/// backfill for every account on a new version.
const placesVersion = 1;

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln('usage: dart run tool/build_places.dart <geonames-dir>');
    exitCode = 64;
    return;
  }
  final dir = args.single;

  // Countries.
  final countries = <String, _Country>{}; // geonameid → country
  for (final line in File('$dir/countryInfo.txt').readAsLinesSync()) {
    if (line.startsWith('#') || line.trim().isEmpty) continue;
    final f = line.split('\t');
    final code = f[0];
    final geonameId = f[16];
    if (!RegExp(r'^[A-Z]{2}$').hasMatch(code) || geonameId.isEmpty) continue;
    countries[geonameId] = _Country(code, f[4]);
  }

  // Cities.
  final cities = <String, _City>{}; // geonameid → city
  for (final line in File('$dir/cities15000.txt').readAsLinesSync()) {
    final f = line.split('\t');
    if (f.length < 15) continue;
    final code = f[8];
    if (!RegExp(r'^[A-Z]{2}$').hasMatch(code)) continue;
    cities[f[0]] = _City(
      code: code,
      name: f[1],
      asciiName: f[2],
      lat: double.parse(f[4]),
      lng: double.parse(f[5]),
      population: int.tryParse(f[14]) ?? 0,
    );
  }

  // English and Russian names, streamed (the file is ~700 MB).
  final lines = File(
    '$dir/alternateNamesV2.txt',
  ).openRead().transform(utf8.decoder).transform(const LineSplitter());
  await for (final line in lines) {
    final f = line.split('\t');
    if (f.length < 8) continue;
    final lang = f[2];
    if (lang != 'ru' && lang != 'en') continue;
    final isHistoric = f[7] == '1';
    final isColloquial = f[6] == '1';
    if (isHistoric || isColloquial) continue;
    final name = f[3].trim();
    if (name.isEmpty) continue;
    final preferred = f[4] == '1';
    final short = f[5] == '1';
    cities[f[1]]?.offer(lang, name, preferred: preferred, short: short);
    countries[f[1]]?.offer(lang, name, preferred: preferred, short: short);
  }

  final out = StringBuffer('v\t$placesVersion\n');
  final sortedCountries = countries.values.toList()
    ..sort((a, b) => a.code.compareTo(b.code));
  for (final c in sortedCountries) {
    out.writeln(
      'C\t${c.code}\t${c.english}\t${c.russian ?? ''}\t${c.aliases.join('|')}',
    );
  }
  final sortedCities = cities.values.toList()
    ..sort((a, b) => b.population.compareTo(a.population));
  for (final c in sortedCities) {
    out.writeln(
      [
        'P',
        c.code,
        c.english,
        c.russian ?? '',
        c.aliases.join('|'),
        c.lat.toStringAsFixed(3),
        c.lng.toStringAsFixed(3),
        c.population,
      ].join('\t'),
    );
  }

  final bytes = gzip.encode(utf8.encode(out.toString()));
  final file = File('assets/places/places.tsv.gz')..createSync(recursive: true);
  file.writeAsBytesSync(bytes);
  stdout.writeln(
    '${sortedCountries.length} countries, ${sortedCities.length} cities → '
    '${file.path} (${(bytes.length / 1024).toStringAsFixed(0)} KB)',
  );
}

/// A name in one language: the preferred one wins, then a full one, then a
/// short one, then the first seen.
class _Names {
  String? best;
  int _rank = -1;

  void offer(String name, {required bool preferred, required bool short}) {
    final rank = preferred ? 2 : (short ? 0 : 1);
    if (rank > _rank) {
      best = name;
      _rank = rank;
    }
  }
}

class _Country {
  _Country(this.code, this.name);

  final String code;
  final String name;
  final _en = _Names();
  final _ru = _Names();
  final _all = <String>{};

  /// countryInfo's name ("Estonia") is already the common English one;
  /// GeoNames' preferred `en` names can be formal ("Republic of …").
  String get english => name;
  String? get russian => _russianOverrides[code] ?? _ru.best;

  /// Every other English and Russian name, plus the ones people type that
  /// GeoNames files elsewhere ("England" → GB).
  List<String> get aliases => {
    ..._all,
    ...?_extraCountryAliases[code],
  }.where((a) => a != english && a != russian).toList();

  void offer(
    String lang,
    String name, {
    required bool preferred,
    required bool short,
  }) {
    _all.add(name);
    (lang == 'ru' ? _ru : _en).offer(name, preferred: preferred, short: short);
  }
}

/// Where GeoNames' preferred Russian name isn't the one people use.
const _russianOverrides = {
  'GB': 'Великобритания',
  'AE': 'Объединённые Арабские Эмираты',
};

/// Names people write for a country that aren't GeoNames country names.
const _extraCountryAliases = {
  'GB': [
    'England',
    'Scotland',
    'Wales',
    'Northern Ireland',
    'Great Britain',
    'Britain',
    'UK',
    'Англия',
    'Шотландия',
    'Уэльс',
    'Северная Ирландия',
    'Британия',
  ],
  'US': ['USA', 'America', 'Америка', 'США'],
  'AE': ['UAE', 'ОАЭ'],
  'NL': ['Holland', 'Голландия'],
  'CZ': ['Czech Republic', 'Чехия'],
  'TR': ['Turkey', 'Türkiye', 'Турция'],
};

class _City {
  _City({
    required this.code,
    required this.name,
    required this.asciiName,
    required this.lat,
    required this.lng,
    required this.population,
  });

  final String code;
  final String name;
  final String asciiName;
  final double lat;
  final double lng;
  final int population;
  final _en = _Names();
  final _ru = _Names();

  /// GeoNames' main name is usually the English one already; a preferred
  /// `en` name wins when there is one ("Munich" over "München").
  String get english => _en._rank == 2 ? _en.best! : name;
  String? get russian => _ru.best;

  /// Other spellings people type: the main and ASCII names when the
  /// English display differs.
  List<String> get aliases => {
    name,
    asciiName,
  }.where((a) => a.isNotEmpty && a != english).toList();

  void offer(
    String lang,
    String name, {
    required bool preferred,
    required bool short,
  }) => (lang == 'ru' ? _ru : _en).offer(
    name,
    preferred: preferred,
    short: short,
  );
}
