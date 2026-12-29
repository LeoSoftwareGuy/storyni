import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/film_access_entity.dart';
import '../entities/film_plan_entity.dart';

/// A memory's film access (#600): read it, start a film, unlock one.
abstract interface class FilmAccessRepository {
  Future<Either<Failure, FilmAccessEntity>> filmAccess(String tripId);

  /// The film started playing: grants the first free film or records Pro.
  Future<Either<Failure, FilmAccessEntity>> startFilm(String tripId);

  /// Spends a Film pass (or uses Pro) on [tripId]'s film.
  Future<Either<Failure, FilmAccessEntity>> unlockFilm(String tripId);

  /// The account's passes, Pro and first free film.
  Future<Either<Failure, FilmPlanEntity>> filmPlan();

  /// Whether [tripId]'s film is the account's first free one, or would be if
  /// it played now.
  Future<Either<Failure, bool>> isFirstFilm(String tripId);
}
