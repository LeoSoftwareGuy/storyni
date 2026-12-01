import 'dart:math' as math;

import '../timeline/film_scene_spec.dart';
import 'last_round_story.dart';

/// What one scene of the Last Round film shows (#476). Each scene's length
/// lives on its spec in beats, so the timeline lays the film out on the
/// beat grid and another tempo only rescales it.
sealed class LastRoundSceneSpec extends FilmSceneSpec {
  const LastRoundSceneSpec();

  /// How long the scene lasts, in beats.
  int get beats;

  /// What kind of scene it is, for the "never 3 of a kind in a row" rule.
  LrSceneKind get kind;
}

enum LrSceneKind { opening, board, card, moment, note, finale, ending }

/// The neon balloon sign draws itself over the title and the date coaster.
final class LrIgnitionSpec extends LastRoundSceneSpec {
  const LrIgnitionSpec();

  @override
  int get beats => 8;

  @override
  LrSceneKind get kind => LrSceneKind.opening;

  @override
  List<Object?> get props => const [];
}

/// "Tonight's specials": the memory's quests chalked on a board, ticked.
final class LrSpecialsSpec extends LastRoundSceneSpec {
  const LrSpecialsSpec();

  @override
  int get beats => 12;

  @override
  LrSceneKind get kind => LrSceneKind.board;

  @override
  List<Object?> get props => const [];
}

/// When a card's marker circles and zooms play, in the card's local
/// beats. A chalkboard card zooms every 3 beats from lb 6.6, each held 2;
/// the wall of shame every 2 beats from lb 2.6, each held 1 (the reference
/// render). A captioned zoom holds longer by [holds], so it can be read.
class LrCardTiming {
  LrCardTiming({required this.kind, required this.holds});

  final LrCardKind kind;

  /// The extra beats each zoom holds, in playing order.
  final List<int> holds;

  int get zooms => holds.length;

  bool get _board => kind == LrCardKind.chalkboard;

  double get _first => _board ? 6.6 : 2.6;
  double get _gap => _board ? 1 : 1;
  double get _hold => _board ? 2 : 1;
  double get _tail => _board ? 1.4 : 0.4;

  /// The beats before the zooms: a card without zooms still plays these.
  int get _minimum => _board ? 8 : 6;

  /// Zoom [k]'s start.
  double zoomStart(int k) {
    var at = _first;
    for (var j = 0; j < k; j++) {
      at += zoomLength(j) + _gap;
    }
    return at;
  }

  /// How long zoom [k] holds its print.
  double zoomLength(int k) => _hold + holds[k];

  /// The marker circle comes this many beats before its zoom.
  double get circleLead => _board ? 0.8 : 0.6;

  /// The card's length.
  int get beats {
    if (zooms == 0) return _minimum;
    final end = zoomStart(zooms - 1) + zoomLength(zooms - 1) + _tail;
    return math.max(_minimum, (end - 1e-9).ceil());
  }

  /// When the caption band starts typing.
  double get lineStart => _board ? 4 : 1.5;
}

/// A chapter's card: a chalkboard over its contact sheet, or the wall of
/// shame; the receipt tab, the caption band and marker-circled zooms.
final class LrCardSpec extends LastRoundSceneSpec {
  const LrCardSpec({
    required this.chapter,
    required this.chapters,
    required this.look,
    required this.zoomTiles,
    this.zoomHolds = const [],
    this.minBeats = 0,
  });

  /// Which chapter, from 0.
  final int chapter;

  /// How many chapters the film has.
  final int chapters;

  final LrCardKind look;

  /// The tiles (indices into the card's photos) its zooms show, in
  /// playing order.
  final List<int> zoomTiles;

  /// The extra beats each zoom holds on a captioned print.
  final List<int> zoomHolds;

  /// The fewest beats it plays so its line can be read.
  final int minBeats;

  LrCardTiming get timing => LrCardTiming(
    kind: look,
    holds: [
      for (var k = 0; k < zoomTiles.length; k++)
        k < zoomHolds.length ? zoomHolds[k] : 0,
    ],
  );

  @override
  int get beats => math.max(timing.beats, minBeats);

  @override
  LrSceneKind get kind => LrSceneKind.card;

  @override
  List<Object?> get props => [
    chapter,
    chapters,
    look,
    zoomTiles,
    zoomHolds,
    minBeats,
  ];
}

/// One of a chapter's moments.
final class LrMomentSpec extends LastRoundSceneSpec {
  const LrMomentSpec({
    required this.chapter,
    required this.index,
    required this.type,
    this.minBeats = 0,
  });

  final int chapter;

  /// Which of the chapter's moments, from 0.
  final int index;

  final LrMomentType type;

  /// The fewest beats it plays so its labels can be read.
  final int minBeats;

  @override
  int get beats => math.max(type.beats, minBeats);

  @override
  LrSceneKind get kind => LrSceneKind.moment;

  @override
  List<Object?> get props => [chapter, index, type, minBeats];
}

/// The note typed on a receipt, a phrase circled, signed.
final class LrNoteSpec extends LastRoundSceneSpec {
  const LrNoteSpec({this.minBeats = 0});

  final int minBeats;

  @override
  int get beats => math.max(12, minBeats);

  @override
  LrSceneKind get kind => LrSceneKind.note;

  @override
  List<Object?> get props => [minBeats];
}

/// The prints fly into a balloon, the neon outline draws over them, two
/// pints clink: "One more round".
final class LrFinaleSpec extends LastRoundSceneSpec {
  const LrFinaleSpec();

  @override
  int get beats => 16;

  @override
  LrSceneKind get kind => LrSceneKind.finale;

  @override
  List<Object?> get props => const [];
}

/// The receipt: title, date, numbers, a quote, the Storyni signature.
final class LrEndingSpec extends LastRoundSceneSpec {
  const LrEndingSpec();

  @override
  int get beats => 12;

  @override
  LrSceneKind get kind => LrSceneKind.ending;

  @override
  List<Object?> get props => const [];
}
