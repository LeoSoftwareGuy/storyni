import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/storyni_director/domain/entities/storyni_director_answer.dart';
import 'package:traviato/features/storyni_director/presentation/controllers/storyni_director_controller.dart';

/// The Storyni Director's answer for page tests: on by default, so films
/// are made as usual.
class FakeStoryniDirectorController extends StoryniDirectorController {
  FakeStoryniDirectorController({this.enabled = true});

  /// Null: never asked.
  final bool? enabled;
  final answers = <bool>[];
  Either<Failure, void> syncResult = const Right(null);
  var syncCalls = 0;

  @override
  Future<StoryniDirectorAnswer?> build() async {
    final enabled = answers.isEmpty ? this.enabled : answers.last;
    return enabled == null ? null : StoryniDirectorAnswer(enabled: enabled);
  }

  @override
  Future<void> answer({required bool enabled}) async {
    answers.add(enabled);
    state = AsyncData(StoryniDirectorAnswer(enabled: enabled));
  }

  @override
  Future<Either<Failure, void>> sync() async {
    syncCalls++;
    return syncResult;
  }
}
