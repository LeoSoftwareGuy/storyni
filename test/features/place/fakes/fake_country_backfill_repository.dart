import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/place/domain/country_backfill.dart';
import 'package:traviato/features/place/domain/repositories/country_backfill_repository.dart';
import 'package:traviato/features/trip/domain/entities/trip_place.dart';

class FakeCountryBackfillRepository implements CountryBackfillRepository {
  List<BackfillPhoto> photos = const [];
  List<BackfillTrip> trips = const [];
  Failure? readFailure;
  Failure? checkFailure;

  final writtenPhotoCountries = <String, String>{};
  final writtenTripPlaces = <String, TripPlace>{};
  var checkCount = 0;

  /// Every call, in order.
  final calls = <String>[];

  @override
  Future<Either<Failure, List<BackfillPhoto>>> photosWithoutCountry() async {
    calls.add('photos');
    final failure = readFailure;
    return failure == null ? Right(photos) : Left(failure);
  }

  @override
  Future<Either<Failure, List<BackfillTrip>>> tripsWithoutCountry() async {
    calls.add('trips');
    return Right(trips);
  }

  @override
  Future<Either<Failure, Unit>> setPhotoCountries(
    Map<String, String> byId,
  ) async {
    calls.add('setPhotos');
    writtenPhotoCountries.addAll(byId);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> setTripPlaces(
    Map<String, TripPlace> byId,
  ) async {
    calls.add('setTrips');
    writtenTripPlaces.addAll(byId);
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> checkAchievements() async {
    calls.add('check');
    checkCount++;
    final failure = checkFailure;
    return failure == null ? const Right(unit) : Left(failure);
  }
}
