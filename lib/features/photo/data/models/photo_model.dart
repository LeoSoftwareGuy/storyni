import '../../domain/photo_capture_time.dart';
import '../../domain/entities/photo_entity.dart';

class PhotoModel extends PhotoEntity {
  const PhotoModel({
    required super.id,
    required super.tripId,
    super.dayDate,
    required super.storagePath,
    super.caption,
    super.lat,
    super.lng,
    super.placeText,
    super.peopleTags,
    super.takenAt,
    required super.createdAt,
    super.imageUrl,
    super.inFilm,
    super.filmPickSetAt,
    super.utcOffsetMinutes,
  });

  factory PhotoModel.fromJson(Map<String, dynamic> json) => PhotoModel(
    id: json['id'] as String,
    tripId: json['trip_id'] as String,
    dayDate: json['day_date'] == null
        ? null
        : DateTime.parse(json['day_date'] as String),
    storagePath: json['storage_path'] as String,
    caption: json['caption'] as String?,
    lat: (json['lat'] as num?)?.toDouble(),
    lng: (json['lng'] as num?)?.toDouble(),
    placeText: json['place_text'] as String?,
    peopleTags:
        (json['people_tags'] as List<dynamic>?)?.cast<String>() ?? const [],
    takenAt: json['taken_at'] == null
        ? null
        : DateTime.parse(json['taken_at'] as String),
    createdAt: DateTime.parse(json['created_at'] as String),
    // One boolean since #577; a missing column reads as shown (the default).
    inFilm: json['use_in_wrap_up'] != false,
    filmPickSetAt: json['use_in_wrap_up_set_at'] == null
        ? null
        : DateTime.parse(json['use_in_wrap_up_set_at'] as String),
    // A wall-clock photo (#468) shows its taken_at as read until the film
    // resolves its zone: offset 0 reads the wall clock's fields.
    utcOffsetMinutes:
        (json['utc_offset_minutes'] as num?)?.toInt() ??
        (json['utc_offset_source'] == PhotoCaptureTime.wallClockSource
            ? 0
            : null),
  );

  /// The row carries no `image_url` column — this attaches the signed URL
  /// resolved separately via `createSignedUrlsResult`.
  PhotoModel withImageUrl(String? imageUrl) => PhotoModel(
    id: id,
    tripId: tripId,
    dayDate: dayDate,
    storagePath: storagePath,
    caption: caption,
    lat: lat,
    lng: lng,
    placeText: placeText,
    peopleTags: peopleTags,
    takenAt: takenAt,
    createdAt: createdAt,
    imageUrl: imageUrl,
    inFilm: inFilm,
    filmPickSetAt: filmPickSetAt,
    utcOffsetMinutes: utcOffsetMinutes,
  );
}
