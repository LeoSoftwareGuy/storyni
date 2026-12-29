import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:traviato/features/storyni_director/presentation/controllers/storyni_director_controller.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/core/events/global_event.dart';
import 'package:traviato/core/events/global_event_bus.dart';
import 'package:traviato/features/wrap_up/presentation/controllers/film_build_controller.dart';
import 'package:traviato/features/wrap_up/presentation/providers/wrap_up_providers.dart';

import '../../../storyni_director/fakes/fake_storyni_director_controller.dart';
import '../../fakes/fake_wrap_up_repository.dart';

void main() {
  late FakeWrapUpRepository repo;
  late GlobalEventBus bus;
  late FakeStoryniDirectorController director;
  late ProviderContainer container;
  var clock = DateTime(2026, 12, 24, 12);

  setUp(() {
    clock = DateTime(2026, 12, 24, 12);
    FilmBuildController.now = () => clock;
    repo = FakeWrapUpRepository()..delay = const Duration(seconds: 2);
    bus = GlobalEventBus();
    director = FakeStoryniDirectorController();
    container = ProviderContainer(
      overrides: [
        storyniDirectorControllerProvider.overrideWith(() => director),
        wrapUpRepositoryProvider.overrideWithValue(repo),
        globalEventBusProvider.overrideWithValue(bus),
      ],
    );
    addTearDown(container.dispose);
  });
  tearDown(() => FilmBuildController.now = DateTime.now);

  FilmBuildController build() =>
      container.read(filmBuildControllerProvider('t1').notifier);
  FilmBuildState state() => container.read(filmBuildControllerProvider('t1'));

  test('the newest Storyni Director answer reaches the server before a film '
      'is asked for (#672)', () async {
    director.syncResult = const Left(NetworkFailure());
    final result = await build().wait(language: 'en');
    expect(result, const Left<Failure, Object>(NetworkFailure()));
    expect(repo.getOrGenerateCallCount, 0);
    expect(state().phase, FilmBuildPhase.idle);

    director.syncResult = const Right(null);
    await build().wait(language: 'en');
    expect(director.syncCalls, 2);
    expect(repo.getOrGenerateCallCount, 1);
  });

  test('a second open while building waits on the same build', () async {
    final first = build().wait(language: 'en');
    await Future<void>.delayed(Duration.zero);
    expect(state().isBuilding, isTrue);
    expect(state().startedAt, clock);

    final second = build().wait(language: 'en');
    await Future.wait([first, second]);
    expect(repo.getOrGenerateCallCount, 1);
  });

  test('a film built with no player open is ready for the next open', () async {
    await build().wait(language: 'en');
    expect(state().phase, FilmBuildPhase.ready);
    expect(build().hasReadyFilm, isTrue);

    // The next open takes it at once, with no second request.
    await build().wait(language: 'en');
    expect(repo.getOrGenerateCallCount, 1);

    // Taken: the open after that builds again (a draft rebuilds, #596).
    build().consume();
    expect(state().phase, FilmBuildPhase.idle);
    await build().wait(language: 'en');
    expect(repo.getOrGenerateCallCount, 2);
  });

  test('a ready film expires after 15 minutes', () async {
    await build().wait(language: 'en');
    clock = clock.add(const Duration(minutes: 16));
    expect(build().hasReadyFilm, isFalse);
    await build().wait(language: 'en');
    expect(repo.getOrGenerateCallCount, 2);
  });

  test('a change to the memory or its photos drops a ready film', () async {
    await build().wait(language: 'en');
    bus.add(const FilmPhotosChangedDispatched(tripId: 'other'));
    await Future<void>.delayed(Duration.zero);
    expect(build().hasReadyFilm, isTrue);

    bus.add(const FilmPhotosChangedDispatched(tripId: 't1'));
    await Future<void>.delayed(Duration.zero);
    expect(build().hasReadyFilm, isFalse);
    expect(state().phase, FilmBuildPhase.idle);
  });

  test('a failed build goes back to idle; the next open starts over', () async {
    repo.getOrGenerateResult = const Left(NetworkFailure());
    final result = await build().wait(language: 'en');
    expect(result.isLeft(), isTrue);
    expect(state().phase, FilmBuildPhase.idle);
    expect(build().hasReadyFilm, isFalse);

    repo.getOrGenerateResult = null;
    await build().wait(language: 'en');
    expect(repo.getOrGenerateCallCount, 2);
  });
}
