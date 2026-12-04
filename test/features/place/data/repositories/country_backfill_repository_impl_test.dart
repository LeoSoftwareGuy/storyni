import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/core/errors/exceptions.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/place/data/datasources/country_backfill_remote_data_source.dart';
import 'package:traviato/features/place/data/repositories/country_backfill_repository_impl.dart';
import 'package:traviato/features/place/domain/country_backfill.dart';
import 'package:traviato/features/trip/domain/entities/trip_place.dart';

class _FakeRemote implements CountryBackfillRemoteDataSource {
  Exception? exception;
  var photoWrites = 0;
  var tripWrites = 0;

  @override
  Future<List<BackfillPhoto>> photosWithoutCountry() async {
    if (exception != null) throw exception!;
    return const [BackfillPhoto(id: 'p1', lat: 1, lng: 2)];
  }

  @override
  Future<List<BackfillTrip>> tripsWithoutCountry() async {
    if (exception != null) throw exception!;
    return const [];
  }

  @override
  Future<void> setPhotoCountries(Map<String, String> byId) async {
    if (exception != null) throw exception!;
    photoWrites++;
  }

  @override
  Future<void> setTripPlaces(Map<String, TripPlace> byId) async {
    if (exception != null) throw exception!;
    tripWrites++;
  }

  @override
  Future<void> checkAchievements() async {
    if (exception != null) throw exception!;
  }
}

void main() {
  test('returns the rows', () async {
    final repo = CountryBackfillRepositoryImpl(remote: _FakeRemote());

    final photos = await repo.photosWithoutCountry();

    expect(photos.getRight().toNullable(), hasLength(1));
  });

  test('skips empty writes', () async {
    final remote = _FakeRemote();
    final repo = CountryBackfillRepositoryImpl(remote: remote);

    await repo.setPhotoCountries(const {});
    await repo.setTripPlaces(const {});
    expect(remote.photoWrites, 0);
    expect(remote.tripWrites, 0);

    await repo.setPhotoCountries(const {'p1': 'EE'});
    expect(remote.photoWrites, 1);
  });

  test('maps exceptions to failures', () async {
    final repo = CountryBackfillRepositoryImpl(
      remote: _FakeRemote()..exception = const NetworkException(),
    );

    final result = await repo.checkAchievements();

    expect(result.getLeft().toNullable(), isA<NetworkFailure>());
  });
}
