import '../../domain/entities/film_access_entity.dart';

/// `film_access_for`'s answer (migration 20261220120000), as returned by
/// film_access, start_film and unlock_film: `{access, passes, pro_active}`.
class FilmAccessModel extends FilmAccessEntity {
  const FilmAccessModel({
    required super.isFull,
    super.passes,
    super.isProActive,
  });

  /// Anything unexpected reads as a preview with no passes: the film never
  /// plays whole by mistake.
  factory FilmAccessModel.fromJson(Object? json) {
    final map = json is Map ? json : const {};
    final passes = map['passes'];
    return FilmAccessModel(
      isFull: map['access'] == 'full',
      passes: passes is num ? passes.toInt() : 0,
      isProActive: map['pro_active'] == true,
    );
  }
}
