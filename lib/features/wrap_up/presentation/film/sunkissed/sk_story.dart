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

/// A photo as the film shows it: its id, its shape, the words on its
/// caption (the place or "Day N" — never a timestamp) and the local hour
/// it was taken (the day page's sky grade).
class SkPhoto {
  const SkPhoto({
    required this.id,
    this.orientation = SkOrientation.landscape,
    this.caption,
    this.hour,
  });

  final String id;
  final SkOrientation orientation;
  final String? caption;
  final double? hour;
}

/// The memory's words (spec §0: all words come from trip data).
class SkTrip {
  const SkTrip({
    required this.title,
    required this.dates,
    this.brand = 'made with Storyni',
  });

  final String title;

  /// The dates as stamped, e.g. `12 – 24 JUL 2026`.
  final String dates;
  final String brand;
}

/// One scene of a Sunkissed film as the player draws it: where it starts
/// and how long it runs (seconds), its photos, and what its words are.
class SkSceneSpec {
  const SkSceneSpec({
    required this.type,
    required this.start,
    required this.dur,
    this.photos = const [],
    this.day = 1,
    this.questItems = const [],
    this.note = '',
    this.carryIn,
    this.balloon = false,
    this.balloonCarry = false,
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

  /// A photo carried in from the scene before (it is already settled).
  final String? carryIn;

  /// Whether the balloon plays in this scene, and whether it arrives
  /// carried across the cut (finale → ending).
  final bool balloon;
  final bool balloonCarry;

  double get end => start + dur;
}
