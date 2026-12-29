import '../../domain/entities/storyni_director_answer.dart';

abstract interface class StoryniDirectorRemoteDataSource {
  /// The signed-in user's row; null when they were never asked.
  Future<StoryniDirectorAnswer?> fetch();

  /// Sends an answer given [answeredAgo]; the server keeps the newest one
  /// and returns it.
  Future<StoryniDirectorAnswer> send(
    StoryniDirectorAnswer answer, {
    required Duration answeredAgo,
  });
}
