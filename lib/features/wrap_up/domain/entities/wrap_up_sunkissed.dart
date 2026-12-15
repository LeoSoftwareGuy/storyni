import 'package:equatable/equatable.dart';
import 'film_day_part.dart';

/// The Sunkissed warm-weather film for a draft (#551), from
/// `content.sunkissed`: the scenes code cut for a warm memory, their beats,
/// photos and words (all the user's, written by code). Photos by id; the
/// film resolves them against the memory's own.
class WrapUpSunkissed extends Equatable {
  const WrapUpSunkissed({
    required this.bpm,
    required this.title,
    required this.dates,
    required this.language,
    required this.scenes,
    this.quests = const [],
    this.note,
    this.photos = const {},
    this.seconds,
    this.checks = const [],
    this.wordsBy = 'code',
    this.features = const {},
  });

  /// The tempo the beats were counted at (100).
  final double bpm;

  /// The memory's name, exactly.
  final String title;

  /// The dates as stamped, month names in the film's language.
  final String dates;

  /// `en` or `ru`.
  final String language;
  final List<WrapUpSkScene> scenes;

  /// The quest list's lines (up to 6).
  final List<String> quests;

  /// The note page's line.
  final String? note;

  /// What the film shows of each photo, by id.
  final Map<String, WrapUpSkPhoto> photos;
  final double? seconds;

  /// The cut's rule checks, `✓ rule · note` / `✗ rule · note` (#557, for
  /// the Plan inspector; empty in content before #557).
  final List<String> checks;

  /// Why each feature scene (water, night, note, route) is in or out.
  /// Who picked the words (#559): `director` (by id from code's
  /// candidates) or `code`.
  final String wordsBy;

  final Map<String, String> features;

  @override
  List<Object?> get props => [
    wordsBy,
    bpm,
    title,
    dates,
    language,
    scenes,
    quests,
    note,
    photos,
    seconds,
    checks,
    features,
  ];
}

class WrapUpSkScene extends Equatable {
  const WrapUpSkScene({
    required this.type,
    required this.beats,
    this.photoIds = const [],
    this.carryIn,
    this.balloon = false,
    this.balloonCarry = false,
    this.transition,
    this.day = 1,
    this.note,
    this.line,
    this.days = const [],
    this.dayPart,
    this.title,
    this.titleFromNote = false,
    this.lines = const [],
    this.captions = const {},
    this.wordsBy = const {},
  });

  /// The server's scene type (`opening`, `quest`, `day`, `route`, `hero`,
  /// `pair`, `rack`, `montage`, `note`, `water`, `night`, `finale`,
  /// `ending`).
  final String type;
  final double beats;
  final List<String> photoIds;

  /// The photo carried in from the scene before.
  final String? carryIn;
  final bool balloon;

  /// The balloon arrives carried across the cut (the ending).
  final bool balloonCarry;

  /// `leak`, `flare`, `flash` or `splash`; null for the first scene.
  final String? transition;
  final int day;

  /// A note page's own line (#557), else null (the film's [note] plays).
  final String? note;

  /// A photo scene's handwritten line of a note of its photos' days
  /// (#557), else null.
  final String? line;

  /// A day page's chapter opener (#559): its Journal days' numbers (the
  /// label "Day N" / "Days N–M"), its title (null: the label alone) and
  /// up to 2 lines of those days' notes. Empty on other scenes and in
  /// content before #559.
  final List<int> days;

  /// A day page of a day split into parts (#561): its part, which the
  /// label says ("Day 3 · evening"); else null.
  final FilmDayPart? dayPart;
  final String? title;

  /// Whether [title] is words of a note (else a caption or place).
  final bool titleFromNote;
  final List<String> lines;

  /// A hero's or pair's print captions by photo id (#559): a note line
  /// about that photo, else its caption or place.
  final Map<String, String> captions;

  /// Who picked each word (#559: `director` or `code`), for the Plan
  /// inspector: `title`, `line0`, `line1`, `note`, `line`, `cap:<photo id>`.
  final Map<String, String> wordsBy;

  @override
  List<Object?> get props => [
    type,
    beats,
    photoIds,
    carryIn,
    balloon,
    balloonCarry,
    transition,
    day,
    note,
    line,
    days,
    dayPart,
    title,
    titleFromNote,
    lines,
    captions,
    wordsBy,
  ];
}

class WrapUpSkPhoto extends Equatable {
  const WrapUpSkPhoto({
    this.caption,
    this.place,
    this.hour = 13,
    this.orientation = 'landscape',
  });

  final String? caption;
  final String? place;

  /// The local hour it was taken (0–24).
  final double hour;

  /// `portrait`, `landscape` or `square`.
  final String orientation;

  @override
  List<Object?> get props => [caption, place, hour, orientation];
}
