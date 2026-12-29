import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/storyni_director_answer.dart';
import '../../domain/repositories/storyni_director_repository.dart';
import '../datasources/storyni_director_pending_store.dart';
import '../datasources/storyni_director_remote_data_source.dart';

class StoryniDirectorRepositoryImpl implements StoryniDirectorRepository {
  StoryniDirectorRepositoryImpl({
    required StoryniDirectorRemoteDataSource remote,
    required StoryniDirectorPendingStore pending,
    DateTime Function() now = DateTime.now,
  }) : _remote = remote,
       _pending = pending,
       _now = now;

  final StoryniDirectorRemoteDataSource _remote;
  final StoryniDirectorPendingStore _pending;
  final DateTime Function() _now;

  @override
  Future<Either<Failure, StoryniDirectorAnswer?>> read(String userId) async {
    final waiting = await _pending.read(userId);
    if (waiting != null) {
      final sent = await _send(userId, waiting);
      return Right(sent.getOrElse((_) => waiting.answer));
    }
    return _run(_remote.fetch);
  }

  @override
  Future<StoryniDirectorAnswer> answer(
    String userId, {
    required bool enabled,
  }) async {
    final waiting = PendingDirectorAnswer(
      answer: StoryniDirectorAnswer(enabled: enabled),
      answeredAt: _now(),
    );
    await _pending.write(userId, waiting);
    return (await _send(userId, waiting)).getOrElse((_) => waiting.answer);
  }

  @override
  Future<Either<Failure, void>> sync(String userId) async {
    final waiting = await _pending.read(userId);
    return waiting == null ? const Right(null) : _send(userId, waiting);
  }

  Future<Either<Failure, StoryniDirectorAnswer>> _send(
    String userId,
    PendingDirectorAnswer waiting,
  ) async {
    final result = await _run(
      () => _remote.send(
        waiting.answer,
        answeredAgo: _now().difference(waiting.answeredAt),
      ),
    );
    // A newer answer given while this one was on its way still waits.
    if (result.isRight() && await _pending.read(userId) == waiting) {
      await _pending.clear(userId);
    }
    return result;
  }

  Future<Either<Failure, T>> _run<T>(Future<T> Function() call) async {
    try {
      return Right(await call());
    } on AppException catch (e) {
      return Left(switch (e) {
        AuthenticationException() => AuthenticationFailure(message: e.message),
        NetworkException() => const NetworkFailure(),
        _ => UnknownFailure(message: e.message),
      });
    }
  }
}
