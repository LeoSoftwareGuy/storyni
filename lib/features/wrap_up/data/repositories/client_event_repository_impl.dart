import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/film_fallback_event.dart';
import '../../domain/repositories/client_event_repository.dart';
import '../datasources/client_event_remote_data_source.dart';

class ClientEventRepositoryImpl implements ClientEventRepository {
  ClientEventRepositoryImpl({required ClientEventRemoteDataSource remote})
    : _remote = remote;

  final ClientEventRemoteDataSource _remote;

  @override
  Future<Either<Failure, void>> logFilmFallback(
    FilmFallbackEvent event,
  ) async {
    try {
      await _remote.insertFilmFallback(event);
      return const Right(null);
    } on AppException catch (e) {
      return Left(switch (e) {
        AuthenticationException() => AuthenticationFailure(message: e.message),
        NetworkException() => const NetworkFailure(),
        _ => ServerFailure(message: e.message),
      });
    }
  }
}
