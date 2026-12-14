import 'package:equatable/equatable.dart';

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
  final Map<String, String> features;

  @override
  List<Object?> get props => [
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
