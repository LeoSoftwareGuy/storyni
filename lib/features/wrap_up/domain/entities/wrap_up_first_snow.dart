import 'package:equatable/equatable.dart';
import 'film_day_part.dart';

/// The First Snow film for a draft (#508), from `content.first_snow`: the
/// scenes code cut for a winter memory, their beats and words. Ids only
/// for photos; the film resolves them against the memory's own.
class WrapUpFirstSnow extends Equatable {
  const WrapUpFirstSnow({
    required this.bpm,
    required this.title,
    required this.language,
    required this.variant,
    required this.scenes,
    this.firstName,
    this.startDate,
    this.endDate,
    this.multiDay = false,
    this.counts = const WrapUpFsCounts(),
    this.chapters = const [],
    this.quests = const [],
    this.finalePhotoIds = const [],
    this.photoScores = const {},
    this.seconds,
  });

  /// The tempo the beats were counted at (92).
  final double bpm;

  /// The memory's name, exactly.
  final String title;
  final String? firstName;

  /// The fixed labels' language: `en` or `ru`.
  final String language;
  final DateTime? startDate;
  final DateTime? endDate;

  /// Footprints over the snow with 2+ places, else snowfall.
  final WrapUpFsVariant variant;

  /// More than one photo day: transitions say "Day N".
  final bool multiDay;

  /// 0 = hidden on the ending; places show from 2.
  final WrapUpFsCounts counts;
  final List<WrapUpFsChapter> chapters;
  final List<WrapUpFsQuest> quests;

  /// In play order.
  final List<WrapUpFsScene> scenes;

  /// Every film photo, in time order: the snowflake finale.
  final List<String> finalePhotoIds;

  /// Each film photo's hero score, 1–5: a pair freezes the better one.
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
    multiDay,
    counts,
    chapters,
    quests,
    scenes,
    finalePhotoIds,
    photoScores,
    seconds,
  ];
}

enum WrapUpFsVariant { footprints, snowfall }

/// The design's scene types (FIRST_SNOW_SPEC.md §5).
enum WrapUpFsSceneType {
  opening,
  list,
  snowday,
  footprints,
  hero,
  frozen,
  pair,
  scattered,
  icicle,
  strip,
  window,
  warm,
  note,
  finale,
  ending,
}

/// A snowfall transition's sky.
enum WrapUpFsTod { dawn, noon, dusk, night }

class WrapUpFsCounts extends Equatable {
  const WrapUpFsCounts({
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

class WrapUpFsChapter extends Equatable {
  const WrapUpFsChapter({
    required this.firstDay,
    required this.lastDay,
    this.part,
    this.dayPart,
    this.title,
  });

  final int firstDay;
  final int lastDay;

  /// Its part of a one-day memory, else null.
  final int? part;

  /// That part's time of day (#561: "Day 1 · morning"), else null.
  final FilmDayPart? dayPart;
  final String? title;

  @override
  List<Object?> get props => [firstDay, lastDay, part, dayPart, title];
}

class WrapUpFsQuest extends Equatable {
  const WrapUpFsQuest({
    required this.text,
    this.time,
    this.done = false,
    this.day,
  });

  final String text;

  /// `HH:MM`, or null.
  final String? time;
  final bool done;
  final int? day;

  @override
  List<Object?> get props => [text, time, done, day];
}

class WrapUpFsScene extends Equatable {
  const WrapUpFsScene({
    required this.type,
    required this.beats,
    this.chapter,
    this.photoIds = const [],
    this.line,
    this.lineNoteId,
    this.places = const [],
    this.tod,
    this.frozenIdx,
    this.counter,
    this.montage = false,
  });

  final WrapUpFsSceneType type;

  /// Half beats allowed.
  final double beats;

  /// 0-based, or null (opening, list, finale, ending).
  final int? chapter;
  final List<String> photoIds;

  /// A photo scene's line, the note page's line.
  final String? line;
  final String? lineNoteId;

  /// Footprints: the previous place, then the chapter's (the first may be
  /// null).
  final List<String?> places;
  final WrapUpFsTod? tod;

  /// Pair: the photo frozen in ice.
  final int? frozenIdx;

  /// Hero: "03 / 05".
  final String? counter;

  /// A film-strip montage of photos no other scene shows.
  final bool montage;

  @override
  List<Object?> get props => [
    type,
    beats,
    chapter,
    photoIds,
    line,
    lineNoteId,
    places,
    tod,
    frozenIdx,
    counter,
    montage,
  ];
}
