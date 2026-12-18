import 'package:equatable/equatable.dart';

import '../../../../core/utils/place_time.dart';
import '../photo_day_check.dart';

/// A photo attached to a memory, optionally tagged to a day/place/people.
/// [imageUrl] is a signed URL resolved at fetch time (the `trip-photos`
/// bucket is private) — it is not a persisted column.
class PhotoEntity extends Equatable {
  const PhotoEntity({
    required this.id,
    required this.tripId,
    this.dayDate,
    required this.storagePath,
    this.caption,
    this.lat,
    this.lng,
    this.placeText,
    this.peopleTags = const [],
    this.takenAt,
    required this.createdAt,
    this.imageUrl,
    this.inFilm = true,
    this.filmPickSetAt,
    this.utcOffsetMinutes,
  });

  final String id;
  final String tripId;
  final DateTime? dayDate;
  final String storagePath;
  final String? caption;
  final double? lat;
  final double? lng;
  final String? placeText;
  final List<String> peopleTags;
  final DateTime? takenAt;
  final DateTime createdAt;
  final String? imageUrl;

  /// Whether the Wrap-Up Film may use this photo (#294; one boolean since
  /// #577). `false` = never anywhere in the film.
  final bool inFilm;

  /// When [inFilm] last changed (server time) — newer than a kept film's
  /// `generated_at` means the film is out of date.
  final DateTime? filmPickSetAt;

  /// The UTC offset where it was taken (#461): stored at upload, or
  /// resolved from the memory's zone ([onClockOf]); null = the phone's.
  final int? utcOffsetMinutes;

  /// When it was taken (else added), on the clock of where it was taken:
  /// for showing and for its day, never for ordering.
  DateTime get localTime => placeTime(takenAt ?? createdAt, utcOffsetMinutes);

  /// Added to a Journal day it wasn't taken on (#483): its time (taken,
  /// else added) isn't on [dayDate] by the logical-day rule — a friend's
  /// photo, a scan, a screenshot added after the trip. Shown as "added
  /// later" at the end of its day, never with its date, until "Edit time"
  /// sets when it happened.
  bool get isAddedLater {
    final day = dayDate;
    return day != null && !photoFitsDay(localTime, day);
  }

  /// This photo with an offset from [zone] (the memory's) when it has
  /// none of its own.
  PhotoEntity onClockOf(String? zone) {
    if (utcOffsetMinutes != null) return this;
    final offset = zoneOffsetAt(zone, takenAt ?? createdAt);
    return offset == null ? this : copyWith(utcOffsetMinutes: offset);
  }

  PhotoEntity copyWith({
    DateTime? takenAt,
    bool? inFilm,
    DateTime? filmPickSetAt,
    int? utcOffsetMinutes,
  }) => PhotoEntity(
    id: id,
    tripId: tripId,
    dayDate: dayDate,
    storagePath: storagePath,
    caption: caption,
    lat: lat,
    lng: lng,
    placeText: placeText,
    peopleTags: peopleTags,
    takenAt: takenAt ?? this.takenAt,
    createdAt: createdAt,
    imageUrl: imageUrl,
    inFilm: inFilm ?? this.inFilm,
    filmPickSetAt: filmPickSetAt ?? this.filmPickSetAt,
    utcOffsetMinutes: utcOffsetMinutes ?? this.utcOffsetMinutes,
  );

  @override
  List<Object?> get props => [
    id,
    tripId,
    dayDate,
    storagePath,
    caption,
    lat,
    lng,
    placeText,
    peopleTags,
    takenAt,
    createdAt,
    imageUrl,
    inFilm,
    filmPickSetAt,
    utcOffsetMinutes,
  ];
}
