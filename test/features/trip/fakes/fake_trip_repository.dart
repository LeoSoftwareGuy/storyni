import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';
import 'package:traviato/core/errors/failures.dart';
import 'package:traviato/features/trip/domain/entities/trip_card_entity.dart';
import 'package:traviato/features/trip/domain/entities/trip_dates_change_entity.dart';
import 'package:traviato/features/trip/domain/entities/trip_entity.dart';
import 'package:traviato/features/trip/domain/entities/trip_place.dart';
import 'package:traviato/features/trip/domain/repositories/trip_repository.dart';

/// Test double for [TripRepository]. Returns [tripsResult] (defaulting to an
/// empty list) and records how many times it was called.
class FakeTripRepository implements TripRepository {
  Either<Failure, List<TripCardEntity>>? tripsResult;
  Either<Failure, TripCardEntity>? tripCardResult;
  Either<Failure, TripEntity>? createTripResult;

  /// Consumed one per [createTrip] call before falling back to
  /// [createTripResult] — e.g. a server rejection followed by a retry.
  List<Either<Failure, TripEntity>> createTripResultQueue = [];
  Either<Failure, void>? deleteTripResult;
  Either<Failure, TripEntity>? updateTripResult;
  Either<Failure, TripEntity>? updateTripPlaceResult;
  Either<Failure, TripDatesChangeEntity>? previewTripDatesResult;
  Either<Failure, TripDatesChangeEntity>? setTripDatesResult;
  Either<Failure, String>? uploadCoverImageResult;
  Either<Failure, void>? deleteCoverImageResult;
  Either<Failure, String>? getCoverImageUrlResult;
  var callCount = 0;
  var getTripCardCallCount = 0;
  var createTripCallCount = 0;
  var deleteTripCallCount = 0;
  var updateTripCallCount = 0;
  var updateTripPlaceCallCount = 0;
  var previewTripDatesCallCount = 0;
  var setTripDatesCallCount = 0;
  var uploadCoverImageCallCount = 0;
  var deleteCoverImageCallCount = 0;
  var getCoverImageUrlCallCount = 0;
  String? lastDeletedTripId;
  String? lastCreateTripCoverImagePath;
  String? lastCreateTripDestination;
  TripPlace? lastCreateTripPlace;
  String? lastUpdatePlaceTripId;
  String? lastUpdateDestination;
  TripPlace? lastUpdatePlace;
  String? lastUpdateTripId;
  String? lastUpdateName;
  String? lastUpdateCoverImagePath;
  List<String>? lastUpdateVibes;
  String? lastSetDatesTripId;
  DateTime? lastSetStartDate;
  DateTime? lastSetEndDate;
  String? lastUploadCoverTripId;
  Uint8List? lastUploadCoverBytes;
  String? lastDeleteCoverTripId;
  Duration delay = Duration.zero;

  @override
  Future<Either<Failure, String>> uploadCoverImage({
    required String tripId,
    required Uint8List bytes,
  }) async {
    uploadCoverImageCallCount++;
    lastUploadCoverTripId = tripId;
    lastUploadCoverBytes = bytes;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return uploadCoverImageResult ?? Right('u1/$tripId/cover.jpg');
  }

  @override
  Future<Either<Failure, void>> deleteCoverImage(String tripId) async {
    deleteCoverImageCallCount++;
    lastDeleteCoverTripId = tripId;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return deleteCoverImageResult ?? const Right(null);
  }

  @override
  Future<Either<Failure, String>> getCoverImageUrl(String storagePath) async {
    getCoverImageUrlCallCount++;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return getCoverImageUrlResult ??
        Right('https://signed.example/$storagePath');
  }

  @override
  Future<Either<Failure, List<TripCardEntity>>> getTripCards() async {
    callCount++;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return tripsResult ?? const Right([]);
  }

  @override
  Future<Either<Failure, TripCardEntity>> getTripCard(String tripId) async {
    getTripCardCallCount++;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return tripCardResult ?? Right(buildTripCard(id: tripId));
  }

  @override
  Future<Either<Failure, TripEntity>> createTrip({
    required String name,
    String? destination,
    TripPlace? place,
    DateTime? startDate,
    DateTime? endDate,
    List<String> vibes = const [],
    String? coverImagePath,
  }) async {
    createTripCallCount++;
    lastCreateTripCoverImagePath = coverImagePath;
    lastCreateTripDestination = destination;
    lastCreateTripPlace = place;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (createTripResultQueue.isNotEmpty) {
      return createTripResultQueue.removeAt(0);
    }
    return createTripResult ??
        Right(
          buildTripEntity(
            name: name,
            destination: destination,
            startDate: startDate,
            endDate: endDate,
            vibes: vibes,
            coverImagePath: coverImagePath,
          ),
        );
  }

  @override
  Future<Either<Failure, void>> deleteTrip(String id) async {
    deleteTripCallCount++;
    lastDeletedTripId = id;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return deleteTripResult ?? const Right(null);
  }

  @override
  Future<Either<Failure, TripEntity>> updateTrip({
    required String id,
    String? name,
    String? coverImagePath,
    List<String>? vibes,
  }) async {
    updateTripCallCount++;
    lastUpdateTripId = id;
    lastUpdateName = name;
    lastUpdateCoverImagePath = coverImagePath;
    lastUpdateVibes = vibes;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return updateTripResult ??
        Right(
          buildTripEntity(
            id: id,
            name: name ?? 'Weekend in the woods',
            coverImagePath: coverImagePath,
            vibes: vibes ?? const [],
          ),
        );
  }

  @override
  Future<Either<Failure, TripEntity>> updateTripPlace({
    required String id,
    String? destination,
    TripPlace? place,
  }) async {
    updateTripPlaceCallCount++;
    lastUpdatePlaceTripId = id;
    lastUpdateDestination = destination;
    lastUpdatePlace = place;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return updateTripPlaceResult ??
        Right(
          buildTripEntity(
            id: id,
            destination: destination,
            countryCode: place?.countryCode,
          ),
        );
  }

  /// Defaults to "nothing outside the new range".
  @override
  Future<Either<Failure, TripDatesChangeEntity>> previewTripDates({
    required String id,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    previewTripDatesCallCount++;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return previewTripDatesResult ??
        const Right(
          TripDatesChangeEntity(quests: 0, notes: 0, photos: 0, bonusTasks: 0),
        );
  }

  /// Defaults to a clean save that returns the trip with the new dates.
  @override
  Future<Either<Failure, TripDatesChangeEntity>> setTripDates({
    required String id,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    setTripDatesCallCount++;
    lastSetDatesTripId = id;
    lastSetStartDate = startDate;
    lastSetEndDate = endDate;
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return setTripDatesResult ??
        Right(
          TripDatesChangeEntity(
            quests: 0,
            notes: 0,
            photos: 0,
            bonusTasks: 0,
            trip: buildTripEntity(
              id: id,
              startDate: startDate,
              endDate: endDate,
            ),
          ),
        );
  }
}

TripEntity buildTripEntity({
  String id = 't1',
  String userId = 'u1',
  String name = 'Weekend in the woods',
  String? destination,
  String? countryCode,
  DateTime? startDate,
  DateTime? endDate,
  List<String> vibes = const [],
  String? coverImagePath,
}) {
  final now = DateTime(2026, 1, 1);
  return TripEntity(
    id: id,
    userId: userId,
    name: name,
    destination: destination,
    countryCode: countryCode,
    startDate: startDate,
    endDate: endDate,
    vibes: vibes,
    coverImagePath: coverImagePath,
    createdAt: now,
    updatedAt: now,
  );
}

TripCardEntity buildTripCard({
  String id = 't1',
  String userId = 'u1',
  String name = 'Weekend in the woods',
  String? destination,
  DateTime? startDate,
  DateTime? endDate,
  List<String> vibes = const [],
  String? coverImagePath,
  TripStatus status = TripStatus.upcoming,
  int? durationDays,
  int photoCount = 0,
  int questCount = 0,
  int stars = 0,
  double expenseTotal = 0,
  DateTime? wrapUpPublishedAt,
  DateTime? createdAt,
}) {
  final now = DateTime(2026, 1, 1);
  return TripCardEntity(
    id: id,
    userId: userId,
    name: name,
    destination: destination,
    startDate: startDate,
    endDate: endDate,
    vibes: vibes,
    coverImagePath: coverImagePath,
    createdAt: createdAt ?? now,
    updatedAt: now,
    status: status,
    durationDays: durationDays,
    photoCount: photoCount,
    questCount: questCount,
    stars: stars,
    expenseTotal: expenseTotal,
    wrapUpPublishedAt: wrapUpPublishedAt,
  );
}
