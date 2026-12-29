import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/errors/failures.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/storyni_director_answer.dart';
import '../providers/storyni_director_providers.dart';

part 'storyni_director_controller.g.dart';

/// The signed-in account's Storyni Director answer (#672); null when they
/// were never asked. The server enforces it (`generate_wrap_up`); the app
/// reads it to know when to show the Turn on sheet.
@Riverpod(keepAlive: true)
class StoryniDirectorController extends _$StoryniDirectorController {
  Future<void>? _saving;

  /// How many answers were given: one given while [build] reads wins.
  var _answers = 0;

  String? get _userId => ref.read(authControllerProvider).user?.id;

  @override
  Future<StoryniDirectorAnswer?> build() async {
    final userId = ref.watch(authControllerProvider).user?.id;
    if (userId == null) return null;
    final answersBefore = _answers;
    final result = await ref
        .watch(storyniDirectorRepositoryProvider)
        .read(userId);
    if (_answers != answersBefore) return state.value;
    return result.fold((failure) => throw failure, (answer) => answer);
  }

  /// Whether it's on; null when that can't be read (offline). An earlier
  /// failed read is tried again.
  Future<bool?> isOn() async {
    if (state.hasError) ref.invalidateSelf();
    try {
      return (await future)?.isOn ?? false;
    } on Failure {
      return null;
    }
  }

  /// Turn on, Turn off, Not now. Applies at once and is sent behind it.
  Future<void> answer({required bool enabled}) {
    final userId = _userId;
    if (userId == null) return Future.value();
    _answers++;
    final given = StoryniDirectorAnswer(enabled: enabled);
    state = AsyncData(given);
    return _saving = _save(userId, given);
  }

  Future<void> _save(String userId, StoryniDirectorAnswer given) async {
    final kept = await ref
        .read(storyniDirectorRepositoryProvider)
        .answer(userId, enabled: given.enabled);
    // Not over a newer answer, or another account's.
    if (ref.mounted && _userId == userId && state.value == given) {
      state = AsyncData(kept);
    }
  }

  /// Makes sure the server has the newest answer, before it's asked for a
  /// film.
  Future<Either<Failure, void>> sync() async {
    await _saving;
    final userId = _userId;
    if (userId == null) return const Right(null);
    return ref.read(storyniDirectorRepositoryProvider).sync(userId);
  }
}
