import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/place/domain/country_backfill.dart';
import 'package:traviato/features/place/domain/run_country_backfill.dart';
import 'package:traviato/features/trip/domain/entities/trip_place.dart';

import '../../../core/places/place_fixture.dart';
import '../fakes/fake_country_backfill_repository.dart';

void main() {
  final index = testPlaceIndex();

  group('planCountryBackfill', () {
    test('photos by GPS; memories by an exact "where" match', () {
      final plan = planCountryBackfill(
        index: index,
        photos: const [
          BackfillPhoto(id: 'p1', lat: 59.43, lng: 24.75), // Tallinn
          BackfillPhoto(id: 'p2', lat: 52.19, lng: -2.22), // Worcester
          BackfillPhoto(id: 'p3', lat: 40.0, lng: -40.0), // the Atlantic
        ],
        trips: const [
          BackfillTrip(id: 't1', destination: 'Worcester, England'),
          BackfillTrip(id: 't2', destination: 'Tallinn, Estonia'),
          BackfillTrip(id: 't3', destination: 'Forest by the lake'),
        ],
      );

      expect(plan.photoCountries, {'p1': 'EE', 'p2': 'GB'});
      expect(plan.tripPlaces.keys, ['t1', 't2']);
      expect(plan.tripPlaces['t1']?.countryCode, 'GB');
      expect(plan.tripPlaces['t2']?.nameEn, 'Tallinn');
    });

    test('nothing to do is an empty plan', () {
      final plan = planCountryBackfill(index: index, photos: [], trips: []);
      expect(plan.isEmpty, isTrue);
    });
  });

  group('runCountryBackfill', () {
    test('writes the plan, then re-runs the achievement check', () async {
      final repo = FakeCountryBackfillRepository()
        ..photos = const [BackfillPhoto(id: 'p1', lat: 60.0, lng: 24.9)]
        ..trips = const [
          BackfillTrip(id: 't1', destination: 'Worcester, England'),
        ];

      final result = await runCountryBackfill(repository: repo, index: index);

      expect(result.isRight(), isTrue);
      expect(repo.calls, ['photos', 'trips', 'setPhotos', 'setTrips', 'check']);
      // 60.0, 24.9 is the Gulf of Finland, 60 km from Tallinn.
      expect(repo.writtenPhotoCountries, {'p1': 'EE'});
      expect(
        repo.writtenTripPlaces['t1'],
        const TripPlace(
          countryCode: 'GB',
          city: 'Worcester',
          lat: 52.189,
          lng: -2.22,
        ),
      );
    });

    test('checks achievements even with nothing to write', () async {
      final repo = FakeCountryBackfillRepository();

      await runCountryBackfill(repository: repo, index: index);

      expect(repo.checkCount, 1);
    });

    test('a failed read stops it before any write', () async {
      final repo = FakeCountryBackfillRepository()
        ..readFailure = const NetworkFailure();

      final result = await runCountryBackfill(repository: repo, index: index);

      expect(result.getLeft().toNullable(), isA<NetworkFailure>());
      expect(repo.calls, ['photos']);
    });

    test('a failed achievement check is reported', () async {
      final repo = FakeCountryBackfillRepository()
        ..checkFailure = const NetworkFailure();

      final result = await runCountryBackfill(repository: repo, index: index);

      expect(result.isLeft(), isTrue);
    });
  });
}
