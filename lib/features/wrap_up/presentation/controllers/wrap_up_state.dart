import 'package:equatable/equatable.dart';

import '../../domain/entities/wrap_up_entity.dart';
import '../film/field_notes/field_notes_story.dart';
import '../film/first_snow/first_snow_story.dart';
import '../film/golden_vows/golden_vows_story.dart';
import '../film/neon_night/neon_night_story.dart';
import '../film/sunkissed/sk_story.dart';
import '../film/sky_story/sky_story.dart';

class WrapUpState extends Equatable {
  const WrapUpState({
    required this.wrapUp,
    this.photoUrlById = const {},
    this.photoTakenAtById = const {},
    this.isOutOfDate = false,
    this.skyStory,
    this.goldenVows,
    this.neonNight,
    this.fieldNotes,
    this.firstSnow,
    this.sunkissed,
  });

  final WrapUpEntity wrapUp;

  /// A kept film whose photos or picks changed since it was built (#294) —
  /// offers "Photos changed · Rebuild film".
  final bool isOutOfDate;

  /// `photos.id -> signed imageUrl`, resolved once for the whole screen —
  /// every moment/flurry photo references a trip photo only by id.
  final Map<String, String> photoUrlById;

  /// When each photo was taken, on the phone's clock: the Plan inspector's
  /// storyboard lists photos by time (#442).
  final Map<String, DateTime> photoTakenAtById;

  /// The Sky Story film for this wrap-up (#345), from `content.sky` and
  /// the memory's photos; null plays the classic film.
  final SkyStory? skyStory;

  /// The Golden Vows film (#346), from `content.golden_vows` and the
  /// memory's photos; it plays before [skyStory] when there is one.
  final GoldenVowsStory? goldenVows;

  /// The Neon Night film (#363), from `content.neon_night` and the
  /// memory's photos; it plays after [goldenVows], before [skyStory].
  final NeonNightStory? neonNight;

  /// The Field Notes film (#494), from `content.field_notes` and the
  /// memory's photos; it plays before [skyStory] when there is one.
  final FieldNotesStory? fieldNotes;

  /// The First Snow film (#508), from `content.first_snow` and the
  /// memory's photos; it plays before [skyStory] when there is one.
  final FirstSnowStory? firstSnow;

  /// The Sunkissed film (#551), from `content.sunkissed`; it plays before
  /// [skyStory] when there is one.
  final SkPlan? sunkissed;

  String? imageUrlForPhoto(String? photoId) =>
      photoId == null ? null : photoUrlById[photoId];

  WrapUpState copyWith({WrapUpEntity? wrapUp}) => WrapUpState(
    wrapUp: wrapUp ?? this.wrapUp,
    photoUrlById: photoUrlById,
    photoTakenAtById: photoTakenAtById,
    isOutOfDate: isOutOfDate,
    skyStory: skyStory,
    goldenVows: goldenVows,
    neonNight: neonNight,
    fieldNotes: fieldNotes,
    firstSnow: firstSnow,
    sunkissed: sunkissed,
  );

  @override
  List<Object?> get props => [
    wrapUp,
    photoUrlById,
    photoTakenAtById,
    isOutOfDate,
    skyStory,
    goldenVows,
    neonNight,
    fieldNotes,
    firstSnow,
    sunkissed,
  ];
}
