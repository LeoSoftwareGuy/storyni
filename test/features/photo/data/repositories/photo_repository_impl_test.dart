import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/exceptions.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/photo/data/datasources/photo_remote_data_source.dart';
import 'package:traviato/features/photo/data/models/photo_model.dart';
import 'package:traviato/features/photo/data/repositories/photo_repository_impl.dart';
import 'package:traviato/features/photo/domain/entities/film_pick.dart';

import '../../fakes/fake_photo_repository.dart';

class _FakePhotoRemoteDataSource implements PhotoRemoteDataSource {
  _FakePhotoRemoteDataSource({
    this.exception,
    this.deleteRowException,
    this.removeFileException,
  });

  Exception? exception;
  Exception? deleteRowException;
  Exception? removeFileException;
  String? lastAddedId;
  String? lastAddedCountryCode;

  /// Rows and storage objects, as a real backend would hold them.
  final rows = <String>{'p1'};
  final files = <String>{'u1/t1/p1.jpg'};

  /// Every delete call, in order — `row:<id>` / `file:<path>`.
  final calls = <String>[];

  final filmPicks = <(String, FilmPick)>[];

  @override
  Future<DateTime?> setFilmPick(String photoId, FilmPick pick) async {
    if (exception != null) throw exception!;
    filmPicks.add((photoId, pick));
    return DateTime.utc(2026, 7, 1, 12);
  }

  final photoTimes = <(String, DateTime, int)>[];

  @override
  Future<void> setPhotoTime({
    required String photoId,
    required DateTime takenAt,
    required int utcOffsetMinutes,
  }) async {
    if (exception != null) throw exception!;
    photoTimes.add((photoId, takenAt, utcOffsetMinutes));
  }

  @override
  Future<void> deletePhotoRow(String id) async {
    calls.add('row:$id');
    if (deleteRowException != null) throw deleteRowException!;
    rows.remove(id);
  }

  @override
  Future<void> removePhotoFile(String storagePath) async {
    calls.add('file:$storagePath');
    if (removeFileException != null) throw removeFileException!;
    files.remove(storagePath);
  }

  @override
  Future<List<PhotoModel>> getPhotosForTrip(String tripId) async {
    if (exception != null) throw exception!;
    return const [];
  }

  @override
  Future<PhotoModel> addPhoto({
    required String id,
    required String tripId,
    DateTime? dayDate,
    required Uint8List bytes,
    required String fileExtension,
    String? caption,
    String? placeText,
    double? lat,
    double? lng,
    String? countryCode,
    DateTime? takenAt,
    int? utcOffsetMinutes,
    String? utcOffsetSource,
  }) async {
    if (exception != null) throw exception!;
    lastAddedId = id;
    lastAddedCountryCode = countryCode;
    return PhotoModel(
      id: id,
      tripId: tripId,
      dayDate: dayDate,
      storagePath: '$tripId/$id.$fileExtension',
      caption: caption,
      placeText: placeText,
      lat: lat,
      lng: lng,
      takenAt: takenAt,
      createdAt: DateTime(2026, 1, 1),
    );
  }
}

void main() {
  group('PhotoRepositoryImpl.addPhoto', () {
    test('returns Right(photo) and generates a client-side id', () async {
      final remote = _FakePhotoRemoteDataSource();
      final repo = PhotoRepositoryImpl(remote: remote);
      final result = await repo.addPhoto(
        tripId: 't1',
        dayDate: DateTime(2026, 8, 18),
        bytes: Uint8List.fromList([1, 2, 3]),
        fileExtension: 'jpg',
        caption: 'Sunset',
        lat: 41.0,
        lng: 12.0,
      );

      expect(result.isRight(), isTrue);
      expect(remote.lastAddedId, isNotNull);
      expect(remote.lastAddedId, isNotEmpty);
      result.fold(
        (failure) => fail('expected Right, got Left($failure)'),
        (photo) {
          expect(photo.tripId, 't1');
          expect(photo.caption, 'Sunset');
          expect(photo.lat, 41.0);
          expect(photo.lng, 12.0);
        },
      );
    });

    test('passes the GPS country through (#487)', () async {
      final remote = _FakePhotoRemoteDataSource();
      final repo = PhotoRepositoryImpl(remote: remote);
      await repo.addPhoto(
        tripId: 't1',
        bytes: Uint8List.fromList([1]),
        fileExtension: 'jpg',
        lat: 59.437,
        lng: 24.754,
        countryCode: 'EE',
      );

      expect(remote.lastAddedCountryCode, 'EE');
    });

    test('maps a storage failure to UnknownFailure', () async {
      final repo = PhotoRepositoryImpl(
        remote: _FakePhotoRemoteDataSource(
          exception: const StorageServerException(message: 'bucket error'),
        ),
      );
      final result = await repo.addPhoto(
        tripId: 't1',
        bytes: Uint8List.fromList([1, 2, 3]),
        fileExtension: 'jpg',
      );
      result.fold(
        (failure) => expect(
          failure,
          const UnknownFailure(message: 'bucket error'),
        ),
        (_) => fail('expected Left'),
      );
    });

    test('maps NetworkException to NetworkFailure', () async {
      final repo = PhotoRepositoryImpl(
        remote: _FakePhotoRemoteDataSource(
          exception: const NetworkException(),
        ),
      );
      final result = await repo.addPhoto(
        tripId: 't1',
        bytes: Uint8List.fromList([1, 2, 3]),
        fileExtension: 'jpg',
      );
      result.fold(
        (failure) => expect(failure, const NetworkFailure()),
        (_) => fail('expected Left'),
      );
    });

    test('maps AuthenticationException to AuthenticationFailure', () async {
      final repo = PhotoRepositoryImpl(
        remote: _FakePhotoRemoteDataSource(
          exception: const AuthenticationException(message: 'no session'),
        ),
      );
      final result = await repo.addPhoto(
        tripId: 't1',
        bytes: Uint8List.fromList([1, 2, 3]),
        fileExtension: 'jpg',
      );
      result.fold(
        (failure) => expect(
          failure,
          const AuthenticationFailure(message: 'no session'),
        ),
        (_) => fail('expected Left'),
      );
    });

    test(
      'maps PhotoLimitException (server-side TRV02, #139) to '
      'PhotoLimitFailure',
      () async {
        final repo = PhotoRepositoryImpl(
          remote: _FakePhotoRemoteDataSource(
            exception: const PhotoLimitException(
              message: 'Free plan is limited to 40 photos per memory.',
            ),
          ),
        );
        final result = await repo.addPhoto(
          tripId: 't1',
          bytes: Uint8List.fromList([1, 2, 3]),
          fileExtension: 'jpg',
        );
        result.fold(
          (failure) => expect(
            failure,
            const PhotoLimitFailure(
              message: 'Free plan is limited to 40 photos per memory.',
            ),
          ),
          (_) => fail('expected Left'),
        );
      },
    );
  });

  group('PhotoRepositoryImpl.deletePhoto (#165)', () {
    final photo = buildPhotoEntity(id: 'p1', storagePath: 'u1/t1/p1.jpg');

    test('removes both the row and the storage object, row first', () async {
      final remote = _FakePhotoRemoteDataSource();
      final result = await PhotoRepositoryImpl(
        remote: remote,
      ).deletePhoto(photo);

      expect(result.isRight(), isTrue);
      expect(remote.rows, isEmpty);
      expect(remote.files, isEmpty);
      expect(remote.calls, ['row:p1', 'file:u1/t1/p1.jpg']);
    });

    test('a failed row delete fails and leaves the file alone', () async {
      final remote = _FakePhotoRemoteDataSource(
        deleteRowException: const NetworkException(),
      );
      final result = await PhotoRepositoryImpl(
        remote: remote,
      ).deletePhoto(photo);

      expect(result, const Left<Failure, void>(NetworkFailure()));
      expect(remote.files, contains('u1/t1/p1.jpg'));
      expect(remote.calls, ['row:p1']);
    });

    test('maps PermissionException to PermissionFailure', () async {
      final remote = _FakePhotoRemoteDataSource(
        deleteRowException: const PermissionException(message: 'rls'),
      );
      final result = await PhotoRepositoryImpl(
        remote: remote,
      ).deletePhoto(photo);

      expect(
        result,
        const Left<Failure, void>(PermissionFailure(message: 'rls')),
      );
    });

    test('a failed file removal still succeeds — the photo is gone for the '
        'user once its row is', () async {
      final remote = _FakePhotoRemoteDataSource(
        removeFileException: const StorageServerException(message: 'down'),
      );
      final result = await PhotoRepositoryImpl(
        remote: remote,
      ).deletePhoto(photo);

      expect(result.isRight(), isTrue);
      expect(remote.rows, isEmpty);
    });
  });

  group('PhotoRepositoryImpl.setPhotoTime (#483)', () {
    test('passes the time and offset through', () async {
      final remote = _FakePhotoRemoteDataSource();
      final repo = PhotoRepositoryImpl(remote: remote);
      final at = DateTime.utc(2026, 7, 13, 9, 30);

      final result = await repo.setPhotoTime(
        photoId: 'p1',
        takenAt: at,
        utcOffsetMinutes: 60,
      );

      expect(result, const Right<Failure, Unit>(unit));
      expect(remote.photoTimes, [('p1', at, 60)]);
    });

    test('maps a network error to NetworkFailure', () async {
      final remote = _FakePhotoRemoteDataSource()
        ..exception = const NetworkException();
      final repo = PhotoRepositoryImpl(remote: remote);

      final result = await repo.setPhotoTime(
        photoId: 'p1',
        takenAt: DateTime.utc(2026, 7, 13),
        utcOffsetMinutes: 0,
      );

      expect(result, const Left<Failure, Unit>(NetworkFailure()));
    });
  });

  group('PhotoRepositoryImpl.setFilmPick (#294)', () {
    test('passes the pick through and returns the server stamp', () async {
      final remote = _FakePhotoRemoteDataSource();
      final repo = PhotoRepositoryImpl(remote: remote);

      final result = await repo.setFilmPick('p1', FilmPick.never);

      expect(result, Right<Failure, DateTime?>(DateTime.utc(2026, 7, 1, 12)));
      expect(remote.filmPicks, [('p1', FilmPick.never)]);
    });

    test('maps a network error to NetworkFailure', () async {
      final repo = PhotoRepositoryImpl(
        remote: _FakePhotoRemoteDataSource(exception: const NetworkException()),
      );

      final result = await repo.setFilmPick('p1', FilmPick.always);

      expect(result, const Left<Failure, DateTime?>(NetworkFailure()));
    });
  });
}
