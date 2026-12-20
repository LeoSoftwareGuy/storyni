import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/subscription/domain/entities/film_access_entity.dart';
import 'package:traviato/features/subscription/domain/entities/film_plan_entity.dart';
import 'package:traviato/features/subscription/presentation/providers/subscription_providers.dart';

import '../../fakes/fake_film_access_repository.dart';

void main() {
  Future<bool> isPreview({
    required Either<Failure, FilmAccessEntity> access,
    FilmPlanEntity plan = const FilmPlanEntity(firstFilmUsed: true),
  }) async {
    final c = ProviderContainer(
      overrides: [
        filmAccessRepositoryProvider.overrideWithValue(
          FakeFilmAccessRepository()
            ..accessResult = access
            ..planResult = Right(plan),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c.read(filmIsPreviewProvider('t1').future);
  }

  test('a locked film after the first free one reads Preview', () async {
    expect(
      await isPreview(access: const Right(FilmAccessEntity(isFull: false))),
      isTrue,
    );
  });

  test('an unlocked film reads Film', () async {
    expect(
      await isPreview(access: const Right(FilmAccessEntity(isFull: true))),
      isFalse,
    );
  });

  test('before the first free film is used, the next one reads Film', () async {
    expect(
      await isPreview(
        access: const Right(FilmAccessEntity(isFull: false)),
        plan: const FilmPlanEntity(),
      ),
      isFalse,
    );
  });

  test('a failed read reads Film (the server decides on play)', () async {
    expect(await isPreview(access: const Left(NetworkFailure())), isFalse);
  });
}
