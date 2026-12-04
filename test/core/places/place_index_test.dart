import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/places/fold_place_text.dart';
import 'package:traviato/core/places/place.dart';
import 'package:traviato/core/places/place_index.dart';
import 'package:traviato/core/places/place_index_provider.dart';

import 'place_fixture.dart';

void main() {
  final index = testPlaceIndex();

  group('foldPlaceText', () {
    test('folds case, diacritics, ё and punctuation', () {
      expect(foldPlaceText('Zürich'), 'zurich');
      expect(foldPlaceText('Saint-Petersburg'), 'saint petersburg');
      expect(foldPlaceText('  St.  Ives '), 'st ives');
      expect(foldPlaceText('Ёлки'), 'елки');
    });
  });

  group('PlaceIndex.parse', () {
    test('reads the version, countries and cities', () {
      expect(index.version, 3);
      expect(index.country('ee')?.nameRu, 'Эстония');
      final tallinn = index.search('Tallinn', languageCode: 'en').first;
      expect(tallinn.kind, PlaceKind.city);
      expect(tallinn.lat, 59.437);
    });
  });

  group('PlaceIndex.search', () {
    test('a name starting with the text, biggest city first', () {
      final names = [
        for (final p in index.search('lon', languageCode: 'en'))
          index.label(p, 'en'),
      ];
      expect(names, ['London, United Kingdom', 'London, United States']);
    });

    test('Russian text finds the place and labels it in Russian', () {
      final result = index.search('талл', languageCode: 'ru');
      expect(result, hasLength(1));
      expect(index.label(result.single, 'ru'), 'Таллин, Эстония');
    });

    test('diacritics and aliases match', () {
      expect(index.search('zur', languageCode: 'en').single.nameEn, 'Zurich');
      expect(
        index.search('Zürich', languageCode: 'en').single.nameEn,
        'Zurich',
      );
      final england = index.search('engl', languageCode: 'en').single;
      expect(england.kind, PlaceKind.country);
      expect(england.countryCode, 'GB');
    });

    test('countries come before cities of the same match', () {
      final result = index.search('georg', languageCode: 'en');
      expect(result.first.kind, PlaceKind.country);
    });

    test('"City, Country" keeps that country\'s cities', () {
      final result = index.search('Worcester, eng', languageCode: 'en');
      expect(result, hasLength(1));
      expect(result.single.countryCode, 'GB');
    });

    test('nothing under two letters', () {
      expect(index.search('t', languageCode: 'en'), isEmpty);
      expect(index.search('', languageCode: 'en'), isEmpty);
    });

    test('honours the limit', () {
      expect(index.search('ta', languageCode: 'en', limit: 1), hasLength(1));
    });
  });

  group('PlaceIndex.exactMatch', () {
    test('"City, Country" and the issue\'s examples', () {
      expect(index.exactMatch('Tallinn, Estonia')?.nameEn, 'Tallinn');
      final worcester = index.exactMatch('Worcester, England');
      expect(worcester?.countryCode, 'GB');
      expect(worcester?.isCity, isTrue);
    });

    test('a country, or a country alias', () {
      expect(index.exactMatch('Estonia')?.kind, PlaceKind.country);
      expect(index.exactMatch('England')?.countryCode, 'GB');
      expect(index.exactMatch('Эстония')?.countryCode, 'EE');
    });

    test('a city alone only when it is clear which one', () {
      expect(index.exactMatch('Tallinn')?.countryCode, 'EE');
      // London, UK is 10× any other London.
      expect(index.exactMatch('London')?.countryCode, 'GB');
      // Worcester, US and Worcester, UK are alike.
      expect(index.exactMatch('Worcester'), isNull);
    });

    test('free text is no match', () {
      expect(index.exactMatch('Home'), isNull);
      expect(index.exactMatch('Forest by the lake'), isNull);
      expect(index.exactMatch('Cabin, Estonia'), isNull);
      expect(index.exactMatch('Tallinn, Narnia'), isNull);
      expect(index.exactMatch(' , '), isNull);
    });
  });

  group('PlaceIndex.countryAt', () {
    test('the nearest listed city within 100 km', () {
      // Tallinn old town.
      expect(index.countryAt(59.437, 24.745), 'EE');
      // Between Tallinn and Tartu, nearer Tartu.
      expect(index.countryAt(58.5, 26.5), 'EE');
      // Malvern, 12 km from Worcester, UK.
      expect(index.countryAt(52.11, -2.33), 'GB');
    });

    test('null far from any listed city', () {
      // Mid-Atlantic.
      expect(index.countryAt(40.0, -40.0), isNull);
    });
  });

  group('the bundled list (#487)', () {
    late PlaceIndex bundled;

    setUpAll(() {
      final bytes = File(placesAsset).readAsBytesSync();
      bundled = PlaceIndex.parse(utf8.decode(gzip.decode(bytes)));
    });

    test('stays small', () {
      // Target ≤ ~2 MB.
      expect(File(placesAsset).lengthSync(), lessThan(2 * 1024 * 1024));
    });

    test("matches the test account's memories", () {
      expect(bundled.exactMatch('Worcester, England')?.countryCode, 'GB');
      expect(bundled.exactMatch('Tallinn, Estonia')?.countryCode, 'EE');
    });

    test('suggests in English and Russian', () {
      final en = bundled.search('Tallin', languageCode: 'en').first;
      expect(bundled.label(en, 'en'), 'Tallinn, Estonia');
      final ru = bundled.search('Таллин', languageCode: 'ru').first;
      expect(bundled.label(ru, 'ru'), 'Таллин, Эстония');
    });

    test('photos in two countries get two countries', () {
      // Helsinki and Stockholm.
      expect(bundled.countryAt(60.170, 24.940), 'FI');
      expect(bundled.countryAt(59.330, 18.070), 'SE');
    });
  });
}
