import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../trip/domain/entities/trip_place.dart';
import '../../domain/country_backfill.dart';
import '../../domain/repositories/country_backfill_repository.dart';
import '../datasources/country_backfill_remote_data_source.dart';

class CountryBackfillRepositoryImpl implements CountryBackfillRepository {
  CountryBackfillRepositoryImpl({
    required CountryBackfillRemoteDataSource remote,
  }) : _remote = remote;

  final CountryBackfillRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<BackfillPhoto>>> photosWithoutCountry() =>
      _run(_remote.photosWithoutCountry);

  @override
  Future<Either<Failure, List<BackfillTrip>>> tripsWithoutCountry() =>
      _run(_remote.tripsWithoutCountry);

  @override
  Future<Either<Failure, Unit>> setPhotoCountries(Map<String, String> byId) =>
      _run(() async {
        if (byId.isNotEmpty) await _remote.setPhotoCountries(byId);
        return unit;
      });

  @override
  Future<Either<Failure, Unit>> setTripPlaces(Map<String, TripPlace> byId) =>
      _run(() async {
        if (byId.isNotEmpty) await _remote.setTripPlaces(byId);
        return unit;
      });

  @override
  Future<Either<Failure, Unit>> checkAchievements() => _run(() async {
    await _remote.checkAchievements();
    return unit;
  });

  Future<Either<Failure, T>> _run<T>(Future<T> Function() call) async {
    try {
      return Right(await call());
    } on AuthenticationException catch (e) {
      return Left(AuthenticationFailure(message: e.message));
    } on PermissionException catch (e) {
      return Left(PermissionFailure(message: e.message));
    } on NetworkException {
      return const Left(NetworkFailure());
    } on AppException catch (e) {
      return Left(UnknownFailure(message: e.message));
    }
  }
}
