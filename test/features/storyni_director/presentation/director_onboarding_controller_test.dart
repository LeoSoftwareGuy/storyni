import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/auth/domain/entities/user_entity.dart';
import 'package:traviato/features/auth/presentation/providers/auth_providers.dart';
import 'package:traviato/features/storyni_director/domain/entities/storyni_director_answer.dart';
import 'package:traviato/features/storyni_director/presentation/controllers/director_onboarding_controller.dart';
import 'package:traviato/features/storyni_director/presentation/controllers/storyni_director_controller.dart';

import '../../auth/fakes/fake_auth_repository.dart';
import '../fakes/fake_storyni_director_controller.dart';

const _ada = UserEntity(id: 'u1', email: 'ada@example.com', username: 'ada');
const _bob = UserEntity(id: 'u2', email: 'bob@example.com', username: 'bob');

class _FailingController extends FakeStoryniDirectorController {
  @override
  Future<StoryniDirectorAnswer?> build() async => throw const NetworkFailure();
}

class _NeverController extends FakeStoryniDirectorController {
  @override
  Future<StoryniDirectorAnswer?> build() =>
      Completer<StoryniDirectorAnswer?>().future;
}

void main() {
  late FakeAuthRepository auth;
  late FakeStoryniDirectorController director;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    auth = FakeAuthRepository();
    addTearDown(auth.dispose);
  });

  ProviderContainer start(FakeStoryniDirectorController fake) {
    director = fake;
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        storyniDirectorControllerProvider.overrideWith(() => fake),
      ],
    );
    addTearDown(container.dispose);
    container.listen(directorOnboardingControllerProvider, (_, _) {});
    return container;
  }

  Future<DirectorOnboarding> signIn(
    ProviderContainer container, [
    UserEntity user = _ada,
  ]) async {
    auth.emit(user);
    await pumpEventQueue();
    return container.read(directorOnboardingControllerProvider);
  }

  test('a new account is asked; its answer is given and it goes on', () async {
    final container = start(FakeStoryniDirectorController(enabled: null));
    expect(await signIn(container), DirectorOnboarding.ask);

    container
        .read(directorOnboardingControllerProvider.notifier)
        .answer(enabled: false);
    expect(
      container.read(directorOnboardingControllerProvider),
      DirectorOnboarding.done,
    );
    await pumpEventQueue();
    expect(director.answers, [false]);
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getBool(DirectorOnboardingController.keyFor('u1')),
      isTrue,
    );
  });

  test('an account asked on another phone, yes or no, is not asked', () async {
    for (final enabled in [true, false]) {
      SharedPreferences.setMockInitialValues({});
      final container = start(FakeStoryniDirectorController(enabled: enabled));
      expect(await signIn(container), DirectorOnboarding.done);
    }
  });

  test('asked before on this phone: nothing to wait for', () async {
    SharedPreferences.setMockInitialValues({
      DirectorOnboardingController.keyFor('u1'): true,
    });
    final container = start(_NeverController());
    expect(await signIn(container), DirectorOnboarding.done);
  });

  test('offline the app goes on, and asks at a later start', () async {
    final container = start(_FailingController());
    expect(await signIn(container), DirectorOnboarding.done);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(DirectorOnboardingController.keyFor('u1')), isNull);
  });

  test('it is per account', () async {
    SharedPreferences.setMockInitialValues({
      DirectorOnboardingController.keyFor('u1'): true,
    });
    final container = start(FakeStoryniDirectorController(enabled: null));
    expect(await signIn(container), DirectorOnboarding.done);
    expect(await signIn(container, _bob), DirectorOnboarding.ask);
  });

  testWidgets('a slow check holds the start for 5 s at most', (tester) async {
    final container = start(_NeverController());
    auth.emit(_ada);
    await tester.pump(const Duration(seconds: 4));
    expect(
      container.read(directorOnboardingControllerProvider),
      DirectorOnboarding.checking,
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(
      container.read(directorOnboardingControllerProvider),
      DirectorOnboarding.done,
    );
  });
}
