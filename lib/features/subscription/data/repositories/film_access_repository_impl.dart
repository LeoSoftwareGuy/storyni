import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/film_access_entity.dart';
import '../../domain/entities/film_plan_entity.dart';
import '../../domain/repositories/film_access_repository.dart';
import '../datasources/film_access_remote_data_source.dart';

class FilmAccessRepositoryImpl implements FilmAccessRepository {
  FilmAccessRepositoryImpl({required FilmAccessRemoteDataSource remote})
    : _remote = remote;

  final FilmAccessRemoteDataSource _remote;

  @override
  Future<Either<Failure, FilmAccessEntity>> filmAccess(String tripId) =>
      _run(() => _remote.filmAccess(tripId));

  @override
  Future<Either<Failure, FilmAccessEntity>> startFilm(String tripId) =>
      _run(() => _remote.startFilm(tripId));

  @override
  Future<Either<Failure, FilmAccessEntity>> unlockFilm(String tripId) =>
      _run(() => _remote.unlockFilm(tripId));

  @override
  Future<Either<Failure, FilmPlanEntity>> filmPlan() => _run(_remote.filmPlan);

  // The plan first: a film starting in between then still counts.
  @override
  Future<Either<Failure, bool>> isFirstFilm(String tripId) => _run(
    () async =>
        !(await _remote.filmPlan()).firstFilmUsed ||
        await _remote.holdsFirstFilm(tripId),
  );

  Future<Either<Failure, T>> _run<T>(Future<T> Function() call) async {
    try {
      return Right(await call());
    } on AppException catch (e) {
      return Left(switch (e) {
        NoFilmPassException() => const NoFilmPassFailure(),
        FilmNotReadyException() => const FilmNotReadyFailure(),
        AuthenticationException() => AuthenticationFailure(message: e.message),
        PermissionException() => PermissionFailure(message: e.message),
        NetworkException() => const NetworkFailure(),
        _ => UnknownFailure(message: e.message),
      });
    }
  }
}
