import 'dart:math' as math;

import '../timeline/film_timeline.dart';
import 'neon_chapter_card.dart';
import 'neon_beat.dart';
import 'neon_night_scene_spec.dart';
import 'neon_zoom_picks.dart';

/// What the timeline needs to know about one chapter: the moments that
/// follow its card, and how many photos it has (for its laser zooms).
class NnChapterShape {
  const NnChapterShape({
    required this.moments,
    required this.photos,
    this.zoomHolds = const [],
    this.cardMinBeats = 0,
    this.momentMinBeats = const [],
    this.zooms,
    this.zoomTiles,
    this.spareZooms = const [],
    this.hasCard = true,
  }) : assert(photos >= 1, 'a chapter has photos');

  /// Whether its card plays (#564: a split alone has none).
  final bool hasCard;

  /// The tiles its own [zooms] show, best first, with [zoomHolds] in the
  /// same order; null = the seeded picks.
  final List<int>? zoomTiles;

  /// The card's other photos a zoom could show, best first, each with its
  /// hold (#473): they fill the card's time without making it longer.
  final List<({int tile, int hold})> spareZooms;

  /// How many zooms its card plays (#446: never a photo whose caption is
  /// too long for one); null = one per photo, up to the cycles.
  final int? zooms;

  final List<NnMomentType> moments;
  final int photos;

  /// Extra beats each zoom holds on a captioned photo (#399 T1).
  final List<int> zoomHolds;

  /// The fewest beats the card plays so its typed line can be read; whole
  /// bars, 0 = the spec's length.
  final int cardMinBeats;

  /// The same for each of [moments] (their captions and note lines), in
  /// order.
  final List<int> momentMinBeats;
}

/// Neon Night's scenes on the film clock (#363, NEON_NIGHT_SPEC.md §5, §9).
///
/// Laid out in beats and cut hard on every cue: Ignition, the optional
/// Plan, then per chapter its card and its moments (which play its note
/// lines, #426), the optional Note, the
/// Finale (the drop) and the Ending. Every scene is a whole number of bars,
/// so every cue — and the drop — falls on a downbeat.
///
/// The first and the last chapter get the zoom card, the ones between the
/// short one (§9). Photo counts change densities, not length (§8), with
/// one exception (Leo, #363): a zoom card zooms each photo at most once,
/// so a first or last chapter with 1–2 photos gets a 12-beat zoom card
/// instead of 16.
class NeonNightTimeline {
  factory NeonNightTimeline({
    required List<NnChapterShape> chapters,
    bool hasPlan = true,
    bool hasNote = true,
    int noteMinBeats = 0,
    // The chapter (from 0) the Note plays after (#473); null or the last:
    // before the Finale.
    int? noteAfterChapter,
    NeonBeat beat = const NeonBeat(),
  }) {
    assert(
      chapters.isNotEmpty && chapters.length <= maxChapters,
      'chapters: ${chapters.length}',
    );
    final count = chapters.length;
    final noteAt =
        noteAfterChapter != null &&
            noteAfterChapter >= 0 &&
            noteAfterChapter < count
        ? noteAfterChapter
        : count - 1;
    final specs = <NeonNightSceneSpec>[
      const NnIgnitionSpec(),
      if (hasPlan) const NnPlanSpec(),
      for (var i = 0; i < count; i++) ...[
        if (chapters[i].hasCard) _cardSpec(chapters[i], i, count),
        for (final (j, type) in chapters[i].moments.indexed)
          NnMomentSpec(
            chapter: i,
            type: type,
            minBeats: j < chapters[i].momentMinBeats.length
                ? chapters[i].momentMinBeats[j]
                : 0,
          ),
        if (hasNote && i == noteAt) NnNoteSpec(minBeats: noteMinBeats),
      ],
      const NnFinaleSpec(),
      const NnEndingSpec(),
    ];
    final startBeats = <int>[];
    var cursor = 0;
    for (final spec in specs) {
      startBeats.add(cursor);
      cursor += spec.beats;
    }
    return NeonNightTimeline._(
      beat: beat,
      startBeats: List.unmodifiable(startBeats),
      totalBeats: cursor,
      film: FilmTimeline.sequence([
        for (final spec in specs) (beat.beatToSec(spec.beats), spec),
      ]),
    );
  }

  /// [chapterCount] chapters with the spec's moments (§7): Ch 1 split +
  /// burst, Ch 2 timeline, Ch 3 peak, later chapters one two-bar moment.
  /// The reference shape and the fixtures' default; real memories pick
  /// their moments from their photos. Every chapter has [photos] photos.
  factory NeonNightTimeline.standard(
    int chapterCount, {
    int photos = 20,
    bool hasPlan = true,
    bool hasNote = true,
    NeonBeat beat = const NeonBeat(),
  }) => NeonNightTimeline(
    chapters: [
      for (var i = 0; i < chapterCount; i++)
        NnChapterShape(moments: standardMoments(i), photos: photos),
    ],
    hasPlan: hasPlan,
    hasNote: hasNote,
    beat: beat,
  );

  /// The reference film (§5): 3 chapters, a plan and a note, 136 beats.
  factory NeonNightTimeline.reference() => NeonNightTimeline.standard(3);

  const NeonNightTimeline._({
    required this.beat,
    required this.startBeats,
    required this.totalBeats,
    required this.film,
  });

  static const int maxChapters = 5;

  /// The spec's moments for chapter [index] (from 0), see [standard].
  static List<NnMomentType> standardMoments(int index) => switch (index) {
    0 => const [NnMomentType.split, NnMomentType.burst],
    1 => const [NnMomentType.timeline],
    2 => const [NnMomentType.peak],
    _ => const [NnMomentType.burst],
  };

  final NeonBeat beat;
  final FilmTimeline<NeonNightSceneSpec> film;

  /// Each scene's cue in beats, in play order (parallel to `film.scenes`).
  final List<int> startBeats;

  final int totalBeats;

  double get total => film.total;

  List<TimedScene<NeonNightSceneSpec>> get scenes => film.scenes;

  int get chapterCount =>
      scenes.where((s) => s.spec is NnChapterCardSpec).length;

  /// The drop: the Finale's cue.
  double get finaleCue => film.first<NnFinaleSpec>()!.start;

  /// The Finale's cue in beats.
  int get finaleBeat => startBeats[_indexOf<NnFinaleSpec>()];

  /// The end card's cue.
  double get endingCue => film.first<NnEndingSpec>()!.start;

  /// Chapter [chapter]'s card (from 0).
  TimedScene<NeonNightSceneSpec> chapterCard(int chapter) => scenes.firstWhere(
    (s) =>
        s.spec is NnChapterCardSpec &&
        (s.spec as NnChapterCardSpec).chapter == chapter,
  );

  /// When the balloon sign leaves its Ignition pose for the corner: the
  /// last beat of Ignition (§4.1).
  (double, double) get ignitionToCorner =>
      (beat.beatToSec(7), beat.beatToSec(8));

  /// When the balloon sign leaves the corner for its Ending pose: Ending
  /// lb 1 → 2.5 (§4.1).
  (double, double) get cornerToEnd =>
      (endingCue + beat.beatToSec(1), endingCue + beat.beatToSec(2.5));

  /// The scene playing at film time [t] (clamped to the film) and how many
  /// beats into it [t] is (its local beat `lb`).
  ({TimedScene<NeonNightSceneSpec> scene, double lb}) sceneAt(double t) {
    final clamped = t.clamp(0.0, total);
    var i = scenes.length - 1;
    while (i > 0 && clamped < scenes[i].start) {
      i--;
    }
    final scene = scenes[i];
    return (scene: scene, lb: beat.secToBeat(t - scene.start));
  }

  /// Whether a chapter card is on screen at [t]: the haze rises and the
  /// lasers take the chapter's colour (§4).
  bool isChapterCard(double t) => sceneAt(t).scene.spec is NnChapterCardSpec;

  int _indexOf<T extends NeonNightSceneSpec>() =>
      scenes.indexWhere((s) => s.spec is T);
}

/// Chapter [i]'s card: its own zooms (every card zooms, #444), then as
/// many of its other photos as its time still holds (#473).
NnChapterCardSpec _cardSpec(NnChapterShape c, int i, int count) {
  final zooms = c.zooms ?? NeonZoomPicks.countFor(c.photos);
  final holds = [
    for (var k = 0; k < zooms; k++) k < c.zoomHolds.length ? c.zoomHolds[k] : 0,
  ];
  final tiles = c.zoomTiles;
  if (tiles == null || zooms == 0 || tiles.length < zooms) {
    return NnChapterCardSpec(
      chapter: i,
      chapters: count,
      zooms: zooms,
      zoomHolds: c.zoomHolds,
      minBeats: c.cardMinBeats,
    );
  }
  final beats = math.max(
    NnCardTiming.beatsFor(zooms, holds),
    c.cardMinBeats,
  );
  final filled = NnCardTiming.fillZooms(
    beats: beats,
    base: [for (var k = 0; k < zooms; k++) (tile: tiles[k], hold: holds[k])],
    spare: c.spareZooms,
  );
  return NnChapterCardSpec(
    chapter: i,
    chapters: count,
    zooms: filled.length,
    zoomHolds: [for (final z in filled) z.hold],
    zoomTiles: [for (final z in filled) z.tile],
    minBeats: beats,
  );
}
