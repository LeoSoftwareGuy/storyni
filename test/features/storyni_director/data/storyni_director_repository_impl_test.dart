import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:traviato/core/errors/exceptions.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/storyni_director/data/datasources/storyni_director_pending_store.dart';
import 'package:traviato/features/storyni_director/data/datasources/storyni_director_remote_data_source.dart';
import 'package:traviato/features/storyni_director/data/repositories/storyni_director_repository_impl.dart';
import 'package:traviato/features/storyni_director/domain/entities/storyni_director_answer.dart';

class _FakeRemote implements StoryniDirectorRemoteDataSource {
  StoryniDirectorAnswer? row;
  AppException? error;
  final sent = <(bool, Duration)>[];

  /// Runs while an answer is on its way.
  Future<void> Function()? whileSending;

  @override
  Future<StoryniDirectorAnswer?> fetch() async {
    if (error case final e?) throw e;
    return row;
  }

  @override
  Future<StoryniDirectorAnswer> send(
    StoryniDirectorAnswer answer, {
    required Duration answeredAgo,
  }) async {
    if (error case final e?) throw e;
    sent.add((answer.enabled, answeredAgo));
    final during = whileSending;
    whileSending = null;
    await during?.call();
    return row = answer;
  }
}

void main() {
  late _FakeRemote remote;
  var clock = DateTime.utc(2026, 12, 29, 12);

  /// A new app launch: nothing in memory, the phone's storage kept.
  StoryniDirectorRepositoryImpl launch() => StoryniDirectorRepositoryImpl(
    remote: remote,
    pending: StoryniDirectorPendingStore(),
    now: () => clock,
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    remote = _FakeRemote();
    clock = DateTime.utc(2026, 12, 29, 12);
  });

  const on = StoryniDirectorAnswer(enabled: true);
  const off = StoryniDirectorAnswer(enabled: false);

  test('never asked is null; a failed read is a failure', () async {
    expect(await launch().read('u1'), const Right<Failure, Object?>(null));
    remote.error = const NetworkException();
    expect(
      await launch().read('u1'),
      const Left<Failure, Object?>(NetworkFailure()),
    );
  });

  test('an answer online is sent at once and leaves nothing waiting', () async {
    final repo = launch();
    expect(await repo.answer('u1', enabled: true), on);
    expect(remote.sent, [(true, Duration.zero)]);
    await repo.sync('u1');
    expect(remote.sent, hasLength(1));
  });

  test('offline it stands, and goes out later with its age', () async {
    remote.error = const NetworkException();
    expect(await launch().answer('u1', enabled: false), off);
    expect(await launch().read('u1'), const Right<Failure, Object?>(off));
    expect((await launch().sync('u1')).isLeft(), isTrue);

    clock = clock.add(const Duration(minutes: 5));
    remote.error = null;
    expect((await launch().sync('u1')).isRight(), isTrue);
    expect(remote.sent, [(false, const Duration(minutes: 5))]);
    await launch().sync('u1');
    expect(remote.sent, hasLength(1));
  });

  test('a waiting answer belongs to its own account', () async {
    remote.error = const NetworkException();
    final repo = launch();
    await repo.answer('u1', enabled: true);
    remote.error = null;
    expect(await repo.read('u2'), const Right<Failure, Object?>(null));
    expect(remote.sent, isEmpty);
  });

  test('a newer answer given while one is sent still goes out', () async {
    final repo = launch();
    remote.whileSending = () async {
      clock = clock.add(const Duration(seconds: 1));
      remote.error = const NetworkException();
      await repo.answer('u1', enabled: false);
      remote.error = null;
    };
    await repo.answer('u1', enabled: true);
    await repo.sync('u1');
    expect([for (final (enabled, _) in remote.sent) enabled], [true, false]);
  });
}
