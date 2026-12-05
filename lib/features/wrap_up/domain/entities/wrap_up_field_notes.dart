import 'package:equatable/equatable.dart';

/// The Field Notes film for a draft (#494), from `content.field_notes`
/// (#495): the scenes code cut for an Adventure, Road trip or Wildlife
/// memory, their beats and words. Ids only for photos; the film resolves
/// them against the memory's own.
class WrapUpFieldNotes extends Equatable {
  const WrapUpFieldNotes({
    required this.bpm,
    required this.title,
    required this.language,
    required this.variant,
    required this.coverPhotoId,
    required this.scenes,
    this.firstName,
    this.startDate,
    this.endDate,
    this.counts = const WrapUpFnCounts(),
    this.groups = const [],
    this.quests = const [],
    this.finalePhotoIds = const [],
    this.photoScores = const {},
    this.seconds,
  });

  /// The tempo the beats were counted at (96).
  final double bpm;

  /// The memory's name, exactly.
  final String title;
  final String? firstName;

  /// The fixed labels' language: `en` or `ru`.
  final String language;
  final DateTime? startDate;
  final DateTime? endDate;

  /// Day transitions over the painted route map, or the camp morning.
  final WrapUpFnVariant variant;
  final String coverPhotoId;

  /// 0 = hidden on the closing.
  final WrapUpFnCounts counts;

  /// Each day group's days and its stop on the route.
  final List<WrapUpFnGroup> groups;
  final List<WrapUpFnQuest> quests;

  /// In play order.
  final List<WrapUpFnScene> scenes;

  /// Every film photo, in time order: the mosaic finale.
  final List<String> finalePhotoIds;

  /// Each film photo's hero score, 1–5: the film roll circles the best.
  final Map<String, double> photoScores;

  /// The server's length estimate, s.
  final double? seconds;

  @override
  List<Object?> get props => [
    bpm,
    title,
    firstName,
    language,
    startDate,
    endDate,
    variant,
    coverPhotoId,
    counts,
    groups,
    quests,
    scenes,
    finalePhotoIds,
    photoScores,
    seconds,
  ];
}

enum WrapUpFnVariant { route, camp }

/// The design's scene types (FIELD_NOTES_SPEC.md §7).
enum WrapUpFnSceneType {
  opening,
  plan,
  daytrans,
  chapter,
  hero,
  lake,
  specimen,
  filmstrip,
  note,
  campfire,
  roll,
  finale,
  closing,
}

/// The time-of-day grades (spec §2).
enum WrapUpFnTod { dawn, morning, noon, golden, fire, night }

class WrapUpFnCounts extends Equatable {
  const WrapUpFnCounts({
    this.days = 0,
    this.photos = 0,
    this.notes = 0,
    this.places = 0,
  });

  final int days;
  final int photos;
  final int notes;
  final int places;

  @override
  List<Object?> get props => [days, photos, notes, places];
}

class WrapUpFnGroup extends Equatable {
  const WrapUpFnGroup({
    required this.firstDay,
    required this.lastDay,
    this.place,
    this.lat,
    this.lng,
  });

  /// 1-based days of the memory.
  final int firstDay;
  final int lastDay;

  /// The user's own name for the stop, or null (a GPS-only stop).
  final String? place;
  final double? lat;
  final double? lng;

  @override
  List<Object?> get props => [firstDay, lastDay, place, lat, lng];
}

class WrapUpFnQuest extends Equatable {
  const WrapUpFnQuest({
    required this.text,
    this.time,
    this.done = false,
    this.day,
  });

  final String text;

  /// `HH:MM`, or null.
  final String? time;
  final bool done;

  /// The quest's day number (1 = the memory's first day), or null.
  final int? day;

  @override
  List<Object?> get props => [text, time, done, day];
}

class WrapUpFnScene extends Equatable {
  const WrapUpFnScene({
    required this.type,
    required this.tod,
    required this.beats,
    this.group,
    this.photoIds = const [],
    this.title,
    this.line,
    this.lineNoteId,
    this.must = false,
  });

  final WrapUpFnSceneType type;

  /// Its day group (0-based), or null.
  final int? group;
  final List<String> photoIds;
  final WrapUpFnTod tod;
  final int beats;

  /// A day transition's or a clothesline's title.
  final String? title;

  /// A clothesline's, a campfire's or the note page's line.
  final String? line;
  final String? lineNoteId;

  /// The trims never drop it (the blanket board).
  final bool must;

  WrapUpFnScene copyWith({int? beats, List<String>? photoIds}) => WrapUpFnScene(
    type: type,
    tod: tod,
    beats: beats ?? this.beats,
    group: group,
    photoIds: photoIds ?? this.photoIds,
    title: title,
    line: line,
    lineNoteId: lineNoteId,
    must: must,
  );

  @override
  List<Object?> get props => [
    type,
    group,
    photoIds,
    tod,
    beats,
    title,
    line,
    lineNoteId,
    must,
  ];
}
