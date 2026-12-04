import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../../../trip/domain/entities/trip_place.dart';
import '../country_backfill.dart';

/// The signed-in user's rows the country backfill (#487) reads and writes.
abstract interface class CountryBackfillRepository {
  /// Photos with GPS and no country.
  Future<Either<Failure, List<BackfillPhoto>>> photosWithoutCountry();

  /// Memories with "where" text and no country.
  Future<Either<Failure, List<BackfillTrip>>> tripsWithoutCountry();

  /// Writes each photo's country.
  Future<Either<Failure, Unit>> setPhotoCountries(Map<String, String> byId);

  /// Writes each memory's matched place (its text stays as typed).
  Future<Either<Failure, Unit>> setTripPlaces(Map<String, TripPlace> byId);

  /// `check_achievements()`, so "World Wanderer" catches up.
  Future<Either<Failure, Unit>> checkAchievements();
}
