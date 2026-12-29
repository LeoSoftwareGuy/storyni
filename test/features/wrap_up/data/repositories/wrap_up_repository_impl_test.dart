import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/exceptions.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/wrap_up/data/datasources/wrap_up_remote_data_source.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_model.dart';
import 'package:traviato/features/wrap_up/data/repositories/wrap_up_repository_impl.dart';
import 'package:traviato/features/wrap_up/domain/film_template.dart';

class _FakeWrapUpRemoteDataSource implements WrapUpRemoteDataSource {
  Exception? exception;
  var publishCallCount = 0;

  @override
  Future<WrapUpModel> getOrGenerate(
    String tripId, {
    required String language,
  }) async {
    throw exception ?? UnimplementedError();
  }

  @override
  Future<bool> hasFilm(String tripId) async {
    if (exception != null) throw exception!;
    return true;
  }

  @override
  Future<void> publish(String tripId) async {
    publishCallCount++;
    if (exception != null) throw exception!;
  }

  var rebuildCallCount = 0;

  @override
  Future<void> rebuildKept(String tripId, {required String language}) async {
    rebuildCallCount++;
    if (exception != null) throw exception!;
  }

  String previewCode = 'sky_story';

  @override
  Future<String> previewFilm(String tripId, List<String> vibes) async {
    if (exception != null) throw exception!;
    return previewCode;
  }
}

void main() {
  test(
    'a film refused for the Storyni Director is its own failure (#672)',
    () async {
      final repo = WrapUpRepositoryImpl(
        remote: _FakeWrapUpRemoteDataSource()
          ..exception = const StoryniDirectorOffException(message: 'off'),
      );
      expect(
        await repo.getOrGenerate('t1', language: 'en'),
        const Left<Failure, Object>(StoryniDirectorOffFailure()),
      );
    },
  );

  test('hasFilm: the answer, or no connection (#672)', () async {
    final remote = _FakeWrapUpRemoteDataSource();
    final repo = WrapUpRepositoryImpl(remote: remote);
    expect(await repo.hasFilm('t1'), const Right<Failure, bool>(true));
    remote.exception = const NetworkException();
    expect(
      await repo.hasFilm('t1'),
      const Left<Failure, bool>(NetworkFailure()),
    );
  });

  group('publish', () {
    // "Keep forever" is a plain UPDATE published_at = now() (#95's plan
    // comment / issue #95 AC): calling it again for an already-published
    // wrap-up must not surface an error.
    test('is idempotent — calling it twice both succeed', () async {
      final dataSource = _FakeWrapUpRemoteDataSource();
      final repo = WrapUpRepositoryImpl(remote: dataSource);

      final first = await repo.publish('t1');
      final second = await repo.publish('t1');

      expect(first, const Right<Failure, void>(null));
      expect(second, const Right<Failure, void>(null));
      expect(dataSource.publishCallCount, 2);
    });

    test('maps an authentication failure', () async {
      final dataSource = _FakeWrapUpRemoteDataSource()
        ..exception = const AuthenticationException(message: 'no session');
      final repo = WrapUpRepositoryImpl(remote: dataSource);

      final result = await repo.publish('t1');

      expect(result, isA<Left<Failure, void>>());
      expect(
        (result as Left<Failure, void>).value,
        isA<AuthenticationFailure>(),
      );
    });
  });

  group('rebuildKept (#294)', () {
    test('succeeds when the function does', () async {
      final dataSource = _FakeWrapUpRemoteDataSource();
      final repo = WrapUpRepositoryImpl(remote: dataSource);

      final result = await repo.rebuildKept('t1', language: 'en');

      expect(result, const Right<Failure, void>(null));
      expect(dataSource.rebuildCallCount, 1);
    });

    test('maps a server error to ServerFailure', () async {
      final repo = WrapUpRepositoryImpl(
        remote: _FakeWrapUpRemoteDataSource()
          ..exception = const ServerException(message: 'boom'),
      );

      final result = await repo.rebuildKept('t1', language: 'en');

      expect(result, const Left<Failure, void>(ServerFailure(message: 'boom')));
    });
  });

  group('previewFilm (#628)', () {
    test('returns the server\'s film', () async {
      final dataSource = _FakeWrapUpRemoteDataSource()
        ..previewCode = 'sunkissed';
      final repo = WrapUpRepositoryImpl(remote: dataSource);
      expect(
        await repo.previewFilm('t1', const ['Chill']),
        const Right<Failure, FilmTemplate>(FilmTemplate.sunkissed),
      );
    });

    test('a film the app doesn\'t know is a failure, not a guess', () async {
      final dataSource = _FakeWrapUpRemoteDataSource()
        ..previewCode = 'last_round';
      final repo = WrapUpRepositoryImpl(remote: dataSource);
      expect((await repo.previewFilm('t1', const [])).isLeft(), isTrue);
    });

    test('maps a network failure', () async {
      final dataSource = _FakeWrapUpRemoteDataSource()
        ..exception = const NetworkException();
      final repo = WrapUpRepositoryImpl(remote: dataSource);
      expect(
        await repo.previewFilm('t1', const []),
        const Left<Failure, FilmTemplate>(NetworkFailure()),
      );
    });
  });
}
