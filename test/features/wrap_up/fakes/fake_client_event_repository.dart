import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/wrap_up/domain/entities/film_fallback_event.dart';
import 'package:traviato/features/wrap_up/domain/repositories/client_event_repository.dart';

class FakeClientEventRepository implements ClientEventRepository {
  final fallbacks = <FilmFallbackEvent>[];
  Either<Failure, void> result = const Right(null);

  @override
  Future<Either<Failure, void>> logFilmFallback(
    FilmFallbackEvent event,
  ) async {
    fallbacks.add(event);
    return result;
  }
}
