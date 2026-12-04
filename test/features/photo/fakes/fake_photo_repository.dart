import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/photo/domain/entities/film_pick.dart';
import 'package:traviato/features/photo/domain/entities/photo_entity.dart';
import 'package:traviato/features/photo/domain/repositories/photo_repository.dart';

class FakePhotoRepository implements PhotoRepository {
  Either<Failure, List<PhotoEntity>>? photosResult;
  var getPhotosCallCount = 0;

  Either<Failure, PhotoEntity>? addPhotoResult;

  /// Per-call results, consumed in call order — takes precedence over
  /// [addPhotoResult] while entries remain, for tests exercising a batch
  /// where different calls need different outcomes (e.g. a partial
  /// failure among several uploads).
  List<Either<Failure, PhotoEntity>>? addPhotoResultsQueue;
  var addPhotoCallCount = 0;
  Uint8List? lastAddedBytes;
  DateTime? lastAddedDayDate;
  String? lastAddedCountryCode;

  /// Called with each added photo's day (#468: a batch's own days).
  void Function(DateTime? dayDate)? onAddPhoto;

  Either<Failure, void>? deletePhotoResult;
  final deletedPhotoIds = <String>[];

  Either<Failure, DateTime?>? setFilmPickResult;
  final filmPickCalls = <(String, FilmPick)>[];

  @override
  Future<Either<Failure, List<PhotoEntity>>> getPhotosForTrip(
    String tripId,
  ) async {
    getPhotosCallCount++;
    return photosResult ?? const Right([]);
  }

  @override
  Future<Either<Failure, PhotoEntity>> addPhoto({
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
    final callIndex = addPhotoCallCount;
    addPhotoCallCount++;
    lastAddedBytes = bytes;
    lastAddedDayDate = dayDate;
    lastAddedCountryCode = countryCode;
    onAddPhoto?.call(dayDate);
    final queue = addPhotoResultsQueue;
    if (queue != null && callIndex < queue.length) return queue[callIndex];
    return addPhotoResult ??
        Right(
          buildPhotoEntity(
            tripId: tripId,
            dayDate: dayDate,
            caption: caption,
            placeText: placeText,
            lat: lat,
            lng: lng,
            takenAt: takenAt,
          ),
        );
  }

  @override
  Future<Either<Failure, void>> deletePhoto(PhotoEntity photo) async {
    deletedPhotoIds.add(photo.id);
    return deletePhotoResult ?? const Right(null);
  }

  @override
  Future<Either<Failure, DateTime?>> setFilmPick(
    String photoId,
    FilmPick pick,
  ) async {
    filmPickCalls.add((photoId, pick));
    return setFilmPickResult ?? Right(DateTime.utc(2026, 7, 1));
  }

  Either<Failure, Unit>? setPhotoTimeResult;
  final photoTimeCalls = <(String, DateTime, int)>[];

  @override
  Future<Either<Failure, Unit>> setPhotoTime({
    required String photoId,
    required DateTime takenAt,
    required int utcOffsetMinutes,
  }) async {
    photoTimeCalls.add((photoId, takenAt, utcOffsetMinutes));
    return setPhotoTimeResult ?? const Right(unit);
  }
}

PhotoEntity buildPhotoEntity({
  String id = 'p1',
  String tripId = 't1',
  DateTime? dayDate,
  String storagePath = 'u1/t1/p1.jpg',
  String? imageUrl,
  String? caption,
  String? placeText,
  double? lat,
  double? lng,
  DateTime? takenAt,
  DateTime? createdAt,
  FilmPick filmPick = FilmPick.auto,
  DateTime? filmPickSetAt,
  int? utcOffsetMinutes,
}) {
  return PhotoEntity(
    id: id,
    tripId: tripId,
    dayDate: dayDate,
    storagePath: storagePath,
    caption: caption,
    placeText: placeText,
    lat: lat,
    lng: lng,
    takenAt: takenAt,
    createdAt: createdAt ?? DateTime(2026, 1, 1),
    imageUrl: imageUrl,
    filmPick: filmPick,
    filmPickSetAt: filmPickSetAt,
    utcOffsetMinutes: utcOffsetMinutes,
  );
}
