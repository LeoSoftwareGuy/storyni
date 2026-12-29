import '../models/film_access_model.dart';
import '../models/film_plan_model.dart';

/// The film-pass RPCs (#600), over `supabase_flutter`. Each answers the
/// memory's access after the call.
abstract interface class FilmAccessRemoteDataSource {
  /// Whether [tripId]'s film is full or a preview (read only).
  Future<FilmAccessModel> filmAccess(String tripId);

  /// The player started [tripId]'s film: grants the first free film (once
  /// per account) or records Pro. Throws [FilmNotReadyException] without a
  /// film.
  Future<FilmAccessModel> startFilm(String tripId);

  /// Unlocks [tripId]'s film with Pro or one Film pass, atomically. Throws
  /// [NoFilmPassException] with neither.
  Future<FilmAccessModel> unlockFilm(String tripId);

  /// The account's passes, Pro and first free film (`film_plan()`).
  Future<FilmPlanModel> filmPlan();

  /// Whether [tripId] holds the account's first free film.
  Future<bool> holdsFirstFilm(String tripId);
}
