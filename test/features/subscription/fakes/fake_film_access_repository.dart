import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/subscription/domain/entities/film_access_entity.dart';
import 'package:traviato/features/subscription/domain/entities/film_plan_entity.dart';
import 'package:traviato/features/subscription/domain/repositories/film_access_repository.dart';

/// Answers what the test sets; full by default, so films play whole.
class FakeFilmAccessRepository implements FilmAccessRepository {
  Either<Failure, FilmAccessEntity> startResult = const Right(
    FilmAccessEntity(isFull: true),
  );
  Either<Failure, FilmAccessEntity> unlockResult = const Right(
    FilmAccessEntity(isFull: true),
  );
  Either<Failure, FilmAccessEntity> accessResult = const Right(
    FilmAccessEntity(isFull: true),
  );
  Either<Failure, FilmPlanEntity> planResult = const Right(FilmPlanEntity());
  Either<Failure, bool> firstFilmResult = const Right(true);
  final startCalls = <String>[];
  final unlockCalls = <String>[];

  @override
  Future<Either<Failure, bool>> isFirstFilm(String tripId) async =>
      firstFilmResult;

  @override
  Future<Either<Failure, FilmAccessEntity>> filmAccess(String tripId) async =>
      accessResult;

  @override
  Future<Either<Failure, FilmPlanEntity>> filmPlan() async => planResult;

  @override
  Future<Either<Failure, FilmAccessEntity>> startFilm(String tripId) async {
    startCalls.add(tripId);
    return startResult;
  }

  @override
  Future<Either<Failure, FilmAccessEntity>> unlockFilm(String tripId) async {
    unlockCalls.add(tripId);
    return unlockResult;
  }
}
