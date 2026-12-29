import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:traviato/features/subscription/data/models/film_plan_model.dart';
import 'package:traviato/features/subscription/data/repositories/film_access_repository_impl.dart';

import '../../fakes/fake_film_access_remote_data_source.dart';

void main() {
  test('the first film is the one that holds it, or the next one played '
      'while it is free', () async {
    final remote = FakeFilmAccessRemoteDataSource()..firstFilmTripId = 't1';
    final repo = FilmAccessRepositoryImpl(remote: remote);
    expect(await repo.isFirstFilm('t2'), const Right<Object, bool>(true));

    remote.plan = const FilmPlanModel(firstFilmUsed: true);
    expect(await repo.isFirstFilm('t1'), const Right<Object, bool>(true));
    expect(await repo.isFirstFilm('t2'), const Right<Object, bool>(false));
  });
}
