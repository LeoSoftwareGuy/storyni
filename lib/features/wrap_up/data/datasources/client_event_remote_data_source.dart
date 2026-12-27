import '../../domain/entities/film_fallback_event.dart';

/// Writes to `client_events`: insert-only, the signed-in user's own rows
/// (#632).
abstract interface class ClientEventRemoteDataSource {
  Future<void> insertFilmFallback(FilmFallbackEvent event);
}
