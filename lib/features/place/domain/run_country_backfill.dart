import 'package:fpdart/fpdart.dart';

import '../../../core/errors/failures.dart';
import '../../../core/places/place_index.dart';
import '../../trip/domain/entities/trip_place.dart';
import 'country_backfill.dart';
import 'repositories/country_backfill_repository.dart';

/// The one-time country backfill (#487): reads the user's photos with GPS
/// and memories with "where" text that have no country, writes the
/// countries [planCountryBackfill] finds, then re-runs the achievement
/// check so "World Wanderer" catches up. The first failure stops it, so
/// the caller can try again next time; rows already written are kept (a
/// re-run skips them).
Future<Either<Failure, CountryBackfillPlan>> runCountryBackfill({
  required CountryBackfillRepository repository,
  required PlaceIndex index,
}) async {
  final photos = await repository.photosWithoutCountry();
  if (photos case Left(:final value)) return Left(value);
  final trips = await repository.tripsWithoutCountry();
  if (trips case Left(:final value)) return Left(value);

  final plan = planCountryBackfill(
    index: index,
    photos: photos.getOrElse((_) => const []),
    trips: trips.getOrElse((_) => const []),
  );

  final wrotePhotos = await repository.setPhotoCountries(plan.photoCountries);
  if (wrotePhotos case Left(:final value)) return Left(value);
  final wroteTrips = await repository.setTripPlaces({
    for (final MapEntry(key: id, value: place) in plan.tripPlaces.entries)
      id: TripPlace.fromPlace(place),
  });
  if (wroteTrips case Left(:final value)) return Left(value);

  // Also when nothing was written: a badge the old count missed (#482).
  final checked = await repository.checkAchievements();
  if (checked case Left(:final value)) return Left(value);
  return Right(plan);
}
