import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/film_fallback_event.dart';

/// What the app reports about itself to `client_events` (#632).
abstract interface class ClientEventRepository {
  Future<Either<Failure, void>> logFilmFallback(FilmFallbackEvent event);
}
