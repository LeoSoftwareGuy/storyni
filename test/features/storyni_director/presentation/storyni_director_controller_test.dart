import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/auth/domain/entities/user_entity.dart';
import 'package:traviato/features/auth/presentation/controllers/auth_controller.dart';
import 'package:traviato/features/auth/presentation/controllers/auth_state.dart';
import 'package:traviato/features/storyni_director/domain/entities/storyni_director_answer.dart';
import 'package:traviato/features/storyni_director/domain/repositories/storyni_director_repository.dart';
import 'package:traviato/features/storyni_director/presentation/controllers/storyni_director_controller.dart';
import 'package:traviato/features/storyni_director/presentation/providers/storyni_director_providers.dart';

class _SignedIn extends AuthController {
  @override
  AuthState build() =>
      const AuthState.authenticated(UserEntity(id: 'u1', email: 'a@b.c'));
}

class _FakeRepository implements StoryniDirectorRepository {
  Either<Failure, StoryniDirectorAnswer?> readResult = const Right(null);
  Completer<void>? holdRead;
  Completer<void>? holdAnswer;
  final log = <String>[];

  @override
  Future<Either<Failure, StoryniDirectorAnswer?>> read(String userId) async {
    await holdRead?.future;
    return readResult;
  }

  @override
  Future<StoryniDirectorAnswer> answer(
    String userId, {
    required bool enabled,
  }) async {
    await holdAnswer?.future;
    log.add('answer $enabled');
    return StoryniDirectorAnswer(enabled: enabled);
  }

  @override
  Future<Either<Failure, void>> sync(String userId) async {
    log.add('sync');
    return const Right(null);
  }
}

void main() {
  late _FakeRepository repo;
  late ProviderContainer container;

  setUp(() {
    repo = _FakeRepository();
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        authControllerProvider.overrideWith(_SignedIn.new),
        storyniDirectorRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
  });

  StoryniDirectorController director() =>
      container.read(storyniDirectorControllerProvider.notifier);

  test('never asked is off', () async {
    expect(await director().isOn(), isFalse);
  });

  test("a read that fails says it doesn't know, then tries again", () async {
    repo.readResult = const Left(NetworkFailure());
    expect(await director().isOn(), isNull);
    repo.readResult = const Right(StoryniDirectorAnswer(enabled: true));
    expect(await director().isOn(), isTrue);
  });

  test('an answer applies at once, and wins over a read under way', () async {
    repo.holdRead = Completer();
    container.listen(storyniDirectorControllerProvider, (_, _) {});
    final saved = director().answer(enabled: true);
    expect(
      container.read(storyniDirectorControllerProvider).value?.isOn,
      isTrue,
    );
    repo.holdRead!.complete();
    await saved;
    await Future<void>.delayed(Duration.zero);
    expect(await director().isOn(), isTrue);
  });

  test('sync waits for an answer still being saved', () async {
    await director().isOn();
    repo.holdAnswer = Completer();
    unawaited(director().answer(enabled: true));
    final synced = director().sync();
    await Future<void>.delayed(Duration.zero);
    expect(repo.log, isEmpty);
    repo.holdAnswer!.complete();
    await synced;
    expect(repo.log, ['answer true', 'sync']);
  });
}
