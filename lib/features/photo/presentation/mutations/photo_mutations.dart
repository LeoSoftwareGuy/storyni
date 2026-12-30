import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/experimental/mutation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/errors/presentation_failure_exception.dart';
import '../../../../core/events/global_event.dart';
import '../../../../core/events/global_event_bus.dart';
import '../../../../core/places/place_index_provider.dart';
import '../../../journal/presentation/controllers/journal_controller.dart';
import '../../../analytics/domain/analytics_event.dart';
import '../../../analytics/presentation/controllers/analytics_consent_controller.dart';
import '../../../wrap_up/presentation/mutations/wrap_up_mutations.dart';
import '../../domain/entities/photo_entity.dart';
import '../../domain/photo_capture_time.dart';
import '../providers/photo_providers.dart';

final addPhotoMutation = Mutation<PhotoEntity>();
final deletePhotoMutation = Mutation<void>();
final setInFilmMutation = Mutation<void>();
final setPhotoTimeMutation = Mutation<void>();

/// Reads EXIF, compresses, uploads, inserts the row, and awards ✦2.
///
/// [rawBytes] must be the *original* picked bytes — EXIF is read from them
/// before [PhotoCompressor] (which strips EXIF) runs. GPS is only kept when
/// [locationPermissionGranted] — the caller resolves that (with its rationale
/// UI) before invoking this, since permission prompts need a `BuildContext`
/// that a mutation shouldn't own.
Future<PhotoEntity> runAddPhoto({
  required WidgetRef ref,
  required String tripId,
  required DateTime dayDate,
  required Uint8List rawBytes,
  required bool locationPermissionGranted,
  String? caption,
  String? placeText,
}) {
  return addPhotoMutation.run(ref, (tsx) async {
    final repo = tsx.get(photoRepositoryProvider);
    final compressor = tsx.get(photoCompressorProvider);
    final exifReader = tsx.get(photoExifReaderProvider);
    final controller = tsx.get(journalControllerProvider(tripId).notifier);

    final exif = await exifReader.read(rawBytes);
    final captured = PhotoCaptureTime.of(
      exifTakenAt: exif.takenAt,
      exifOffsetMinutes: exif.utcOffsetMinutes,
      now: DateTime.now(),
    );
    final compressed = await compressor.compress(rawBytes);
    final lat = locationPermissionGranted ? exif.lat : null;
    final lng = locationPermissionGranted ? exif.lng : null;
    final countryCode = await _countryAt(tsx, lat, lng);

    Future<Either<Failure, PhotoEntity>> add() => repo.addPhoto(
      tripId: tripId,
      dayDate: dayDate,
      bytes: compressed,
      fileExtension: 'jpg',
      caption: caption,
      placeText: placeText,
      lat: lat,
      lng: lng,
      countryCode: countryCode,
      takenAt: captured.takenAt,
      utcOffsetMinutes: captured.utcOffsetMinutes,
      utcOffsetSource: captured.source,
    );
    // No photo cap: the journal is free and unlimited (#600). The server
    // keeps only its 2,000-a-memory technical ceiling (TRV03).
    final result = await add();
    return result.fold(
      (failure) => throw PresentationFailureException(failure),
      (
        photo,
      ) {
        controller.applyPhotoAdded(photo);
        tsx
            .get(analyticsConsentControllerProvider.notifier)
            .track(AnalyticsEvent.photoAdded);
        tsx.get(globalEventBusProvider).add(const StarsAwardedDispatched());
        return photo;
      },
    );
  });
}

/// The country of a photo's GPS from the offline place list (#487) — null
/// without GPS, far from any listed city, or when the list can't load (a
/// photo is never blocked on it).
Future<String?> _countryAt(
  MutationTransaction tsx,
  double? lat,
  double? lng,
) async {
  if (lat == null || lng == null) return null;
  try {
    final index = await tsx.get(placeIndexProvider.future);
    return index.countryAt(lat, lng);
  } catch (e) {
    debugPrint('Place list unavailable, photo saved without country: $e');
    return null;
  }
}

/// Deletes a photo optimistically (#165): the Journal's strip, day-tab
/// thumbnail and counts drop it at once (the caller has asked first, #424)
/// — and it's put back where it was if
/// the delete fails. The server takes back the photo's ✦2 (kept for a
/// bonus-task photo), so the star badges refetch on success.
///
/// From the timeline's long-press sheet (#424) it leaves after [foldFor] —
/// the tile's fold-away — while the delete is already under way, as a
/// deleted note does (#407).
Future<void> runDeletePhoto({
  required WidgetRef ref,
  required String tripId,
  required PhotoEntity photo,
  Duration foldFor = Duration.zero,
}) {
  return deletePhotoMutation.run(ref, (tsx) async {
    final repo = tsx.get(photoRepositoryProvider);
    final controller = tsx.get(journalControllerProvider(tripId).notifier);

    final isKept = controller.isFilmKept;
    final deleting = repo.deletePhoto(photo);
    if (foldFor > Duration.zero) await Future<void>.delayed(foldFor);
    final deleted = controller.applyPhotoDeleted(photo.id);
    final result = await deleting;
    result.fold(
      (failure) {
        if (deleted != null) controller.applyPhotoRestored(photo, deleted);
        throw PresentationFailureException(failure);
      },
      (_) {
        tsx.get(globalEventBusProvider).add(const StarsAwardedDispatched());
        refreshFilmAfterDelete(tsx, tripId: tripId, isKept: isKept);
      },
    );
  });
}

/// Saves whether a photo is shown in the Wrap-Up Film (#294, #577) at once,
/// no save button: the Journal's tile and the viewer's control update
/// optimistically, and the choice is put back — then this throws — if the write fails.
/// Never an AI call; a kept film only learns of it through the
/// "Photos changed · Rebuild film" check.
Future<void> runSetInFilm({
  required WidgetRef ref,
  required String tripId,
  required PhotoEntity photo,
  required bool inFilm,
}) {
  return setInFilmMutation.run(ref, (tsx) async {
    final repo = tsx.get(photoRepositoryProvider);
    final controller = tsx.get(journalControllerProvider(tripId).notifier);

    final previous = controller.applyPhotoInFilm(photo.id, inFilm);
    final result = await repo.setInFilm(photo.id, inFilm: inFilm);
    result.fold(
      (failure) {
        controller.applyPhotoInFilmSettled(
          photo.id,
          inFilm,
          previous: previous,
        );
        throw PresentationFailureException(failure);
      },
      (setAt) {
        controller.applyPhotoInFilmSettled(photo.id, inFilm, setAt: setAt);
        tsx
            .get(globalEventBusProvider)
            .add(FilmPhotosChangedDispatched(tripId: tripId));
      },
    );
  });
}

/// "Edit time" (#483): when a photo happened on its own Journal day (or
/// that night before 08:00). An "added later" photo then takes its place
/// in the day, and the films read it as a real time. Applied once saved.
Future<void> runSetPhotoTime({
  required WidgetRef ref,
  required String tripId,
  required String photoId,
  required DateTime takenAt,
  required int utcOffsetMinutes,
}) {
  return setPhotoTimeMutation.run(ref, (tsx) async {
    final repo = tsx.get(photoRepositoryProvider);
    final controller = tsx.get(journalControllerProvider(tripId).notifier);
    final result = await repo.setPhotoTime(
      photoId: photoId,
      takenAt: takenAt,
      utcOffsetMinutes: utcOffsetMinutes,
    );
    result.fold(
      (failure) => throw PresentationFailureException(failure),
      (_) => controller.applyPhotoTime(
        photoId,
        takenAt: takenAt,
        utcOffsetMinutes: utcOffsetMinutes,
      ),
    );
  });
}
