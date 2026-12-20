import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/auth/domain/entities/user_entity.dart';
import 'package:traviato/features/auth/presentation/controllers/auth_controller.dart';
import 'package:traviato/features/auth/presentation/controllers/auth_state.dart';
import 'package:traviato/features/subscription/data/second_memory_note_prefs.dart';
import 'package:traviato/features/subscription/domain/entities/film_plan_entity.dart';
import 'package:traviato/features/subscription/presentation/controllers/second_memory_note_controller.dart';
import 'package:traviato/features/subscription/presentation/providers/subscription_providers.dart';
import 'package:traviato/features/trip/presentation/providers/trip_providers.dart';

import '../../../trip/fakes/fake_trip_repository.dart';
import '../../fakes/fake_film_access_repository.dart';

class _SignedIn extends AuthController {
  @override
  AuthState build() =>
      const AuthState.authenticated(UserEntity(id: 'u1', email: 'a@b.c'));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  ProviderContainer container({
    int memories = 2,
    FilmPlanEntity plan = const FilmPlanEntity(firstFilmUsed: true),
    bool failPlan = false,
  }) {
    final c = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(_SignedIn.new),
        tripRepositoryProvider.overrideWithValue(
          FakeTripRepository()
            ..tripsResult = Right([
              for (var i = 0; i < memories; i++) buildTripCard(id: 't$i'),
            ]),
        ),
        filmAccessRepositoryProvider.overrideWithValue(
          FakeFilmAccessRepository()
            ..planResult = failPlan
                ? const Left(NetworkFailure())
                : Right(plan),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('shows once the user has a second memory', () async {
    final c = container();
    expect(await c.read(secondMemoryNoteControllerProvider.future), isTrue);
  });

  test('not with a single memory', () async {
    final c = container(memories: 1);
    expect(await c.read(secondMemoryNoteControllerProvider.future), isFalse);
  });

  test('not for Pro', () async {
    final c = container(
      plan: const FilmPlanEntity(isProActive: true, firstFilmUsed: true),
    );
    expect(await c.read(secondMemoryNoteControllerProvider.future), isFalse);
  });

  test('a failed plan read hides it', () async {
    final c = container(failPlan: true);
    expect(await c.read(secondMemoryNoteControllerProvider.future), isFalse);
  });

  test('Got it hides it and remembers, per account', () async {
    final c = container();
    expect(await c.read(secondMemoryNoteControllerProvider.future), isTrue);
    await c.read(secondMemoryNoteControllerProvider.notifier).dismiss();
    expect(c.read(secondMemoryNoteControllerProvider).value, isFalse);
    expect(await const SecondMemoryNotePrefs().isSeen('u1'), isTrue);
    expect(await const SecondMemoryNotePrefs().isSeen('u2'), isFalse);

    // A new open of a journal: still hidden.
    final again = container();
    expect(
      await again.read(secondMemoryNoteControllerProvider.future),
      isFalse,
    );
  });
}
