import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/storyni_director_answer.dart';

abstract interface class StoryniDirectorRepository {
  /// [userId]'s answer; null when they were never asked. An answer the
  /// server doesn't have yet is sent first, and stands if that fails.
  Future<Either<Failure, StoryniDirectorAnswer?>> read(String userId);

  /// Saves the answer on the phone and sends it. Never fails: offline, it
  /// waits on the phone for the next [read] or [sync].
  Future<StoryniDirectorAnswer> answer(String userId, {required bool enabled});

  /// Sends an answer still waiting on the phone, if there is one. A film
  /// build goes ahead only once this succeeds: the server decides whether
  /// the AI may run, so it must know the newest answer first.
  Future<Either<Failure, void>> sync(String userId);
}
