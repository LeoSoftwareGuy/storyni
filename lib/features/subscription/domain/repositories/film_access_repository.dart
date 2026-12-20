import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/film_access_entity.dart';

/// A memory's film access (#600): read it, start a film, unlock one.
abstract interface class FilmAccessRepository {
  Future<Either<Failure, FilmAccessEntity>> filmAccess(String tripId);

  /// The film started playing: grants the first free film or records Pro.
  Future<Either<Failure, FilmAccessEntity>> startFilm(String tripId);

  /// Spends a Film pass (or uses Pro) on [tripId]'s film.
  Future<Either<Failure, FilmAccessEntity>> unlockFilm(String tripId);
}
