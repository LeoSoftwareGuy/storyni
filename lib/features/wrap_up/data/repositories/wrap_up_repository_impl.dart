import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/film_template.dart';
import '../../domain/entities/wrap_up_entity.dart';
import '../../domain/repositories/wrap_up_repository.dart';
import '../datasources/wrap_up_remote_data_source.dart';

class WrapUpRepositoryImpl implements WrapUpRepository {
  WrapUpRepositoryImpl({required WrapUpRemoteDataSource remote})
    : _remote = remote;

  final WrapUpRemoteDataSource _remote;

  @override
  Future<Either<Failure, WrapUpEntity>> getOrGenerate(
    String tripId, {
    required String language,
  }) async {
    try {
      return Right(await _remote.getOrGenerate(tripId, language: language));
    } on StoryniDirectorOffException {
      return const Left(StoryniDirectorOffFailure());
    } on AuthenticationException catch (e) {
      return Left(AuthenticationFailure(message: e.message));
    } on PermissionException catch (e) {
      return Left(PermissionFailure(message: e.message));
    } on NotFoundException catch (e) {
      return Left(NotFoundFailure(message: e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(message: e.message));
    } on NetworkException {
      return const Left(NetworkFailure());
    } on AppException catch (e) {
      return Left(UnknownFailure(message: e.message));
    }
  }

  @override
  Future<Either<Failure, bool>> hasFilm(String tripId) async {
    try {
      return Right(await _remote.hasFilm(tripId));
    } on AuthenticationException catch (e) {
      return Left(AuthenticationFailure(message: e.message));
    } on NetworkException {
      return const Left(NetworkFailure());
    } on AppException catch (e) {
      return Left(UnknownFailure(message: e.message));
    }
  }

  @override
  Future<Either<Failure, void>> publish(String tripId) async {
    try {
      await _remote.publish(tripId);
      return const Right(null);
    } on AuthenticationException catch (e) {
      return Left(AuthenticationFailure(message: e.message));
    } on FilmLockedException {
      // A preview can't be kept (#600).
      return const Left(FilmLockedFailure());
    } on NetworkException {
      return const Left(NetworkFailure());
    } on AppException catch (e) {
      return Left(UnknownFailure(message: e.message));
    }
  }

  @override
  Future<Either<Failure, FilmTemplate>> previewFilm(
    String tripId,
    List<String> vibes,
  ) async {
    try {
      final code = await _remote.previewFilm(tripId, vibes);
      final template = FilmTemplate.byCode(code);
      return template == null
          ? Left(UnknownFailure(message: 'unknown film template: $code'))
          : Right(template);
    } on AuthenticationException catch (e) {
      return Left(AuthenticationFailure(message: e.message));
    } on PermissionException catch (e) {
      return Left(PermissionFailure(message: e.message));
    } on NetworkException {
      return const Left(NetworkFailure());
    } on AppException catch (e) {
      return Left(UnknownFailure(message: e.message));
    }
  }

  @override
  Future<Either<Failure, void>> rebuildKept(
    String tripId, {
    required String language,
  }) async {
    try {
      await _remote.rebuildKept(tripId, language: language);
      return const Right(null);
    } on AuthenticationException catch (e) {
      return Left(AuthenticationFailure(message: e.message));
    } on PermissionException catch (e) {
      return Left(PermissionFailure(message: e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(message: e.message));
    } on NetworkException {
      return const Left(NetworkFailure());
    } on AppException catch (e) {
      return Left(UnknownFailure(message: e.message));
    }
  }
}
