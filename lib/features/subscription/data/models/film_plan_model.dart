import '../../domain/entities/film_plan_entity.dart';

/// `film_plan()`'s answer (migration 20261220120000): `{passes,
/// pro_active, pro_expires_at, pro_ended_at, first_film_used}`. The app
/// doesn't read `pro_ended_at` (no "Pro ended" card since #608).
class FilmPlanModel extends FilmPlanEntity {
  const FilmPlanModel({
    super.passes,
    super.isProActive,
    super.proExpiresAt,
    super.firstFilmUsed,
  });

  factory FilmPlanModel.fromJson(Object? json) {
    final map = json is Map ? json : const {};
    final passes = map['passes'];
    DateTime? date(Object? v) => v is String ? DateTime.tryParse(v) : null;
    return FilmPlanModel(
      passes: passes is num ? passes.toInt() : 0,
      isProActive: map['pro_active'] == true,
      proExpiresAt: date(map['pro_expires_at']),
      firstFilmUsed: map['first_film_used'] == true,
    );
  }
}
