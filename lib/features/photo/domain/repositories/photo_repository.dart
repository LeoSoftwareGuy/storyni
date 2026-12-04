import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../entities/film_pick.dart';
import '../entities/photo_entity.dart';

abstract interface class PhotoRepository {
  Future<Either<Failure, List<PhotoEntity>>> getPhotosForTrip(String tripId);

  /// Uploads [bytes] to the trip's storage folder, inserts the row, and
  /// awards ✦2 for the trip (award failure does not fail the upload).
  /// [countryCode] is the country of the photo's GPS (#487).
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
  });

  /// Deletes the photo's row, then its storage file (#165). The photo's ✦2
  /// is taken back, unless it completed a bonus task — then all its stars
  /// stay. Only a failed row delete is a [Failure] — once the row is
  /// gone the photo is gone for the user, so a failed file removal is
  /// logged rather than surfaced.
  Future<Either<Failure, void>> deletePhoto(PhotoEntity photo);

  /// Saves the photo's Wrap-Up Film pick (#294). Returns when the server
  /// stamped it, for telling a kept film that its photos changed.
  Future<Either<Failure, DateTime?>> setFilmPick(
    String photoId,
    FilmPick pick,
  );

  /// "Edit time" (#483): when the photo happened on its own Journal day
  /// (or that night before 08:00), at [utcOffsetMinutes]. From then on its
  /// time is a real time for the Journal and the films.
  Future<Either<Failure, Unit>> setPhotoTime({
    required String photoId,
    required DateTime takenAt,
    required int utcOffsetMinutes,
  });
}
