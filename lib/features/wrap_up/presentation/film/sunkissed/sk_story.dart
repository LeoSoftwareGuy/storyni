import 'package:equatable/equatable.dart';

import 'sk_print.dart';

/// The 13 scene types of Sunkissed (#551, spec §2), with the engine's
/// photo range and length (min / typical / max beats) of each.
enum SkSceneType {
  opening(1, 1, 7, 8, 10),
  quest(0, 1, 6, 7, 10),
  day(1, 3, 6, 7, 9),
  route(2, 4, 8, 10, 12),
  hero(1, 1, 7, 8, 10),
  pair(2, 3, 7, 8, 10),
  rack(4, 6, 10, 13, 14),
  montage(5, 8, 9, 12, 14),
  note(0, 1, 6, 7, 12),
  water(2, 4, 8, 9, 11),
  night(2, 3, 8, 9, 11),
  finale(6, 12, 11, 12, 14),
  ending(0, 0, 6, 7, 8);

  const SkSceneType(
    this.minPhotos,
    this.maxPhotos,
    this.minBeats,
    this.typicalBeats,
    this.maxBeats,
  );

  /// Photos a scene shows: [minPhotos]…[maxPhotos].
  final int minPhotos;
  final int maxPhotos;

  /// Its length in beats: min / typical / max.
  final int minBeats;
  final int typicalBeats;
  final int maxBeats;

  /// A reveal moment (hero develop, pair develop, montage flash): at most
  /// 3 in a film, never back to back.
  bool get isReveal => this == hero || this == pair || this == montage;
}

/// The four scene-to-scene transitions (spec §3, 1.2 s centred on the cut
/// since #557).
enum SkTransitionKind {
  /// Light-leak burn: B fades in under three screen-blended radial burns.
  leak,

  /// Sun-flare wipe: a diagonal wipe from the top-left with a bright streak.
  flare,

  /// Camera-flash cut: white out, then B emerges as the white decays.
  /// The montage always enters this way.
  flash,

  /// Splash ripple: displaced 6 px slices and expanding rings. The water
  /// scene always enters this way.
  splash,
}

/// A photo as the film shows it: its id, its shape, the words on its
/// caption (the place or "Day N" — never a timestamp) and the local hour
/// it was taken (the day page's sky grade).
class SkPhoto extends Equatable {
  const SkPhoto({
    required this.id,
    this.orientation = SkOrientation.landscape,
    this.caption,
    this.hour,
    this.place,
  });

  final String id;
  final SkOrientation orientation;
  final String? caption;
  final double? hour;

  /// Its place, written on the print while it flies across a cut.
  final String? place;

  @override
  List<Object?> get props => [id, orientation, caption, hour, place];
}

/// The memory's words (spec §0: all words come from trip data).
class SkTrip extends Equatable {
  const SkTrip({
    required this.title,
    required this.dates,
    this.brand = 'made with Storyni',
  });

  final String title;

  /// The dates as stamped, e.g. `12 – 24 JUL 2026`.
  final String dates;
  final String brand;

  @override
  List<Object?> get props => [title, dates, brand];
}

/// One scene of a Sunkissed film as the player draws it: where it starts
/// and how long it runs (seconds), its photos, and what its words are.
class SkSceneSpec extends Equatable {
  const SkSceneSpec({
    required this.type,
    required this.start,
    required this.dur,
    this.photos = const [],
    this.day = 1,
    this.questItems = const [],
    this.note = '',
    this.line,
    this.label,
    this.title,
    this.lines = const [],
    this.wordsBy = const {},
    this.carryIn,
    this.balloon = false,
    this.balloonCarry = false,
    this.balloonCarryOut = false,
    this.transitionIn = SkTransitionKind.leak,
    this.still = false,
  });

  final SkSceneType type;
  final double start;
  final double dur;
  final List<SkPhoto> photos;

  /// "Day N" on a day page.
  final int day;

  /// The quest list's lines (up to 6).
  final List<String> questItems;

  /// The note page's text.
  final String note;

  /// A photo scene's handwritten line of a note (#557), else null.
  final String? line;

  /// A day page's chapter opener (#559): its day label ("Day 3",
  /// "Days 4–6"), a title and up to 2 lines of its days' notes. With
  /// neither a title nor lines the page shows "Day N · place" as before.
  final String? label;
  final String? title;
  final List<String> lines;

  /// Who picked each word (#559), for the Plan inspector only:
  /// [WrapUpSkScene.wordsBy].
  final Map<String, String> wordsBy;

  /// Whether this day page opens a chapter with words of its notes.
  bool get opens => title != null || lines.isNotEmpty;

  /// A photo carried in from the scene before (it is already settled).
  final String? carryIn;

  /// Whether the balloon plays in this scene, and whether it arrives
  /// carried across the cut (finale → ending).
  final bool balloon;
  final bool balloonCarry;

  /// The finale's balloon leaves carried across the cut into the ending.
  final bool balloonCarryOut;

  /// The transition into this scene (the first scene has none).
  final SkTransitionKind transitionIn;

  /// Reduce Motion: the camera holds at its first frame.
  final bool still;

  /// This scene with its camera held still.
  SkSceneSpec asStill() => SkSceneSpec(
    type: type,
    start: start,
    dur: dur,
    photos: photos,
    day: day,
    questItems: questItems,
    note: note,
    line: line,
    label: label,
    title: title,
    lines: lines,
    wordsBy: wordsBy,
    carryIn: carryIn,
    balloon: balloon,
    balloonCarry: balloonCarry,
    balloonCarryOut: balloonCarryOut,
    transitionIn: transitionIn,
    still: true,
  );

  double get end => start + dur;

  @override
  List<Object?> get props => [
    type,
    start,
    dur,
    photos,
    day,
    questItems,
    note,
    line,
    label,
    title,
    lines,
    wordsBy,
    carryIn,
    balloon,
    balloonCarry,
    balloonCarryOut,
    transitionIn,
    still,
  ];
}

/// A Sunkissed film as the player draws it: its scenes in order and its
/// photos by id (the engine's `plan`).
class SkPlan extends Equatable {
  const SkPlan({
    required this.scenes,
    required this.trip,
    this.wordsBy = 'code',
  });

  final List<SkSceneSpec> scenes;
  final SkTrip trip;

  /// Who picked the words (#559): `director` or `code` (the inspector).
  final String wordsBy;

  double get total => scenes.isEmpty ? 0 : scenes.last.end;

  /// The plan with every camera held still (Reduce Motion).
  SkPlan asStill() => SkPlan(
    scenes: [for (final s in scenes) s.asStill()],
    trip: trip,
    wordsBy: wordsBy,
  );

  @override
  List<Object?> get props => [scenes, trip, wordsBy];

  /// The index of the scene playing at film time [t] (the last one past
  /// the end).
  int sceneAt(double t) {
    for (var i = 0; i < scenes.length; i++) {
      if (t < scenes[i].start + scenes[i].dur) return i;
    }
    return scenes.length - 1;
  }
}
