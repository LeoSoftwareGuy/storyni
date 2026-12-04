import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/core/places/place_index_provider.dart';
import 'package:traviato/features/auth/domain/entities/user_entity.dart';
import 'package:traviato/features/auth/presentation/controllers/auth_controller.dart';
import 'package:traviato/features/auth/presentation/controllers/auth_state.dart';
import 'package:traviato/features/place/data/country_backfill_prefs.dart';
import 'package:traviato/features/place/domain/country_backfill.dart';
import 'package:traviato/features/place/presentation/controllers/country_backfill_lifecycle_controller.dart';
import 'package:traviato/features/place/presentation/providers/place_providers.dart';

import '../../../../core/places/place_fixture.dart';
import '../../fakes/fake_country_backfill_repository.dart';

class _SignedIn extends AuthController {
  @override
  AuthState build() =>
      const AuthState.authenticated(UserEntity(id: 'u1', email: 'a@b.c'));
}

class _SignedOut extends AuthController {
  @override
  AuthState build() => const AuthState.unauthenticated();
}

/// Starts the controller and lets its run finish.
Future<ProviderContainer> _start(
  FakeCountryBackfillRepository repo, {
  AuthController Function()? auth,
}) async {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      authControllerProvider.overrideWith(auth ?? _SignedIn.new),
      placeIndexProvider.overrideWith((ref) => testPlaceIndex()),
      countryBackfillRepositoryProvider.overrideWithValue(repo),
    ],
  );
  addTearDown(container.dispose);
  container.read(countryBackfillLifecycleControllerProvider);
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(Duration.zero);
  }
  return container;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('runs once per account and records the list version', () async {
    final repo = FakeCountryBackfillRepository()
      ..trips = const [BackfillTrip(id: 't1', destination: 'Tallinn')];

    await _start(repo);

    expect(repo.writtenTripPlaces.keys, ['t1']);
    expect(await const CountryBackfillPrefs().doneVersion('u1'), 3);

    // A later launch with the same list does nothing.
    final again = FakeCountryBackfillRepository();
    await _start(again);
    expect(again.calls, isEmpty);
  });

  test('runs again when the list version is newer', () async {
    SharedPreferences.setMockInitialValues({
      CountryBackfillPrefs.keyFor('u1'): 2,
    });
    final repo = FakeCountryBackfillRepository();

    await _start(repo);

    expect(repo.checkCount, 1);
  });

  test('a failure is not recorded, so it is tried again', () async {
    final repo = FakeCountryBackfillRepository()
      ..checkFailure = const NetworkFailure();

    await _start(repo);

    expect(await const CountryBackfillPrefs().doneVersion('u1'), 0);
  });

  test('nothing while signed out', () async {
    final repo = FakeCountryBackfillRepository();

    await _start(repo, auth: _SignedOut.new);

    expect(repo.calls, isEmpty);
  });
}
