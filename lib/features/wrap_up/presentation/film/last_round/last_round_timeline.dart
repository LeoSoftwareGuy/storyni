import 'dart:math' as math;

import '../../../domain/film_text_rules.dart';
import '../timeline/film_timeline.dart';
import 'last_round_scene_spec.dart';
import 'last_round_story.dart';
import 'lr_beat.dart';
import 'lr_note_layout.dart';

/// Last Round's scenes on the film clock (#476).
///
/// Ignition, the optional Specials, then per chapter its card and its
/// moments, the optional Note (placed so no 3 scenes of one kind play in a
/// row), the Finale and the Ending. Every length is in beats. The
/// reference night lays out as the reference render cuts:
///
/// | scene | beats | at (120 bpm) |
/// |---|---|---|
/// | Ignition | 8 | 0 s |
/// | Specials | 12 | 4 s |
/// | Ch 1 chalkboard card, 3 zooms | 16 | 10 s |
/// | Ch 1 taped prints | 8 | 18 s |
/// | Ch 1 pile of prints | 8 | 22 s |
/// | Ch 2 wall of shame, 3 zooms | 8 | 26 s |
/// | Ch 2 strip | 12 | 30 s |
/// | Ch 3 chalkboard card, 3 zooms | 16 | 36 s |
/// | Ch 3 Last orders | 8 | 44 s |
/// | Note | 12 | 48 s |
/// | Finale | 16 | 54 s |
/// | Ending | 12 | 62 s → 68 s |
///
/// Words get their reading time ([FilmTextRules.readingTime]): a card
/// plays until its line is read, a captioned zoom holds until its caption
/// is, a moment until its labels are, the Note until it is typed and read.
class LastRoundTimeline {
  factory LastRoundTimeline.forStory(
    LastRoundStory story, {
    LrBeat beat = const LrBeat(),
  }) {
    final count = story.chapters.length;
    final noteLines = story.note == null
        ? null
        : LrNoteLines.forNote(story.note!.text);
    final cards = [
      for (var i = 0; i < count; i++) _card(story, i, beat),
    ];
    final moments = [
      for (final (i, c) in story.chapters.indexed)
        [
          for (final (j, m) in c.moments.indexed)
            LrMomentSpec(
              chapter: i,
              index: j,
              type: m.type,
              minBeats: _momentBeats(m, beat),
            ),
        ],
    ];
    final noteAt = noteLines == null
        ? null
        : noteAfter(
            story.note!.afterChapter,
            [for (final m in moments) m.length],
            hasSpecials: story.hasSpecials,
          );
    final specs = <LastRoundSceneSpec>[
      const LrIgnitionSpec(),
      if (story.hasSpecials) const LrSpecialsSpec(),
      for (var i = 0; i < count; i++) ...[
        cards[i],
        ...moments[i],
        if (noteAt == i) LrNoteSpec(minBeats: _noteBeats(noteLines!, beat)),
      ],
      const LrFinaleSpec(),
      const LrEndingSpec(),
    ];
    final starts = <int>[];
    var cursor = 0;
    for (final spec in specs) {
      starts.add(cursor);
      cursor += spec.beats;
    }
    return LastRoundTimeline._(
      beat: beat,
      startBeats: List.unmodifiable(starts),
      totalBeats: cursor,
      noteLines: noteAt == null ? null : noteLines,
      film: FilmTimeline.sequence([
        for (final spec in specs) (beat.beatToSec(spec.beats), spec),
      ]),
    );
  }

  const LastRoundTimeline._({
    required this.beat,
    required this.startBeats,
    required this.totalBeats,
    required this.film,
    required this.noteLines,
  });

  static const int maxChapters = 5;

  /// The most zooms a card plays.
  static const int maxZooms = 3;

  final LrBeat beat;
  final FilmTimeline<LastRoundSceneSpec> film;

  /// Each scene's cue in beats, in play order (parallel to `film.scenes`).
  final List<int> startBeats;
  final int totalBeats;

  /// The Note's lines as the receipt types them; null = no Note scene.
  final LrNoteLines? noteLines;

  double get total => film.total;

  List<TimedScene<LastRoundSceneSpec>> get scenes => film.scenes;

  /// The cue table: every scene's name and start, s.
  List<(String, double)> get cues => [
    for (final s in scenes) (cueName(s.spec), s.start),
  ];

  static String cueName(LastRoundSceneSpec spec) => switch (spec) {
    LrIgnitionSpec() => 'Ignition',
    LrSpecialsSpec() => 'Specials',
    LrCardSpec(:final chapter, :final look) =>
      'Ch ${chapter + 1} ${look == LrCardKind.wall ? 'wall' : 'card'}',
    LrMomentSpec(:final chapter, :final type) =>
      'Ch ${chapter + 1} ${type.name}',
    LrNoteSpec() => 'Note',
    LrFinaleSpec() => 'Finale',
    LrEndingSpec() => 'Ending',
  };

  /// The scene playing at film time [t] (clamped to the film) and how many
  /// beats into it [t] is (its local beat `lb`).
  ({TimedScene<LastRoundSceneSpec> scene, double lb}) sceneAt(double t) {
    final clamped = t.clamp(0.0, total);
    var i = scenes.length - 1;
    while (i > 0 && clamped < scenes[i].start) {
      i--;
    }
    final scene = scenes[i];
    return (scene: scene, lb: beat.secToBeat(t - scene.start));
  }

  TimedScene<LastRoundSceneSpec> get finale => film.first<LrFinaleSpec>()!;
  TimedScene<LastRoundSceneSpec> get ending => film.first<LrEndingSpec>()!;

  /// The chapter whose card or moment plays at [t], or null.
  int? chapterAt(double t) => switch (sceneAt(t).scene.spec) {
    LrCardSpec(:final chapter) => chapter,
    LrMomentSpec(:final chapter) => chapter,
    _ => null,
  };

  /// Where the Note plays (after which chapter, from 0): [asked] when it's
  /// a chapter of the film, else the place with the fewest runs of 3
  /// scenes of one kind (#473), the latest on a tie. [moments] is each
  /// chapter's moment count.
  static int noteAfter(
    int? asked,
    List<int> moments, {
    bool hasSpecials = true,
  }) {
    final count = moments.length;
    if (asked != null && asked >= 0 && asked < count) return asked;
    var best = count - 1;
    var bestRuns = 1 << 30;
    for (var at = count - 1; at >= 0; at--) {
      final runs = tripleRuns(_kinds(moments, at, hasSpecials));
      if (runs < bestRuns) {
        bestRuns = runs;
        best = at;
      }
    }
    return best;
  }

  static List<LrSceneKind> _kinds(List<int> moments, int noteAt, bool sp) => [
    LrSceneKind.opening,
    if (sp) LrSceneKind.board,
    for (var i = 0; i < moments.length; i++) ...[
      LrSceneKind.card,
      for (var j = 0; j < moments[i]; j++) LrSceneKind.moment,
      if (i == noteAt) LrSceneKind.note,
    ],
    LrSceneKind.finale,
    LrSceneKind.ending,
  ];

  /// How many places in [kinds] start a third scene of one kind in a row.
  static int tripleRuns(List<LrSceneKind> kinds) {
    var runs = 0;
    for (var i = 2; i < kinds.length; i++) {
      if (kinds[i] == kinds[i - 1] && kinds[i] == kinds[i - 2]) runs++;
    }
    return runs;
  }

  /// The film's scene kinds in order.
  List<LrSceneKind> get kinds => [for (final s in scenes) s.spec.kind];

  // --- Lengths ---------------------------------------------------------

  static LrCardSpec _card(LastRoundStory story, int i, LrBeat beat) {
    final c = story.chapters[i];
    final look = story.cardKindOf(i);
    final tiles = zoomTilesFor(
      c.cardPhotos,
      look,
      most: c.zooms,
      earlier: story.earlierPhotos(i).length,
    );
    final base = LrCardTiming(kind: look, holds: const []).labelBeats;
    final holds = [
      for (final k in tiles) _holdFor(c.cardPhotos[k], base, beat),
    ];
    final timing = LrCardTiming(kind: look, holds: holds);
    final line = c.line?.trim();
    final minBeats = line == null || line.isEmpty
        ? 0
        : (timing.lineStart +
                  // Typed at a character a frame, then read.
                  beat.secToBeat(line.runes.length / LrBeat.fps) +
                  beat.secToBeat(FilmTextRules.readingTime(line)))
              .ceil();
    return LrCardSpec(
      chapter: i,
      chapters: story.chapters.length,
      look: look,
      zoomTiles: tiles,
      zoomHolds: holds,
      minBeats: minBeats,
    );
  }

  /// The extra beats a zoom of [photo] holds over its [base] so its
  /// caption can be read; a time needs none.
  static int _holdFor(LrPhoto photo, double base, LrBeat beat) {
    final c = photo.caption?.trim();
    if (c == null || c.isEmpty) return 0;
    final need = beat.secToBeat(FilmTextRules.readingTime(c));
    return math.max(0, (need - base - 1e-9).ceil());
  }

  /// Which of [photos] a card zooms, in sheet order: captioned prints
  /// first (they show the user's words), then spread evenly; at most
  /// [maxZooms], one per photo. A chalkboard zooms only with 4 or more
  /// prints on its sheet (the prototype); the wall with any.
  static List<int> zoomTilesFor(
    List<LrPhoto> photos,
    LrCardKind look, {
    int? most,
    int earlier = 0,
  }) {
    final shown = look.ownShown(photos.length, earlier: earlier);
    if (look == LrCardKind.chalkboard && shown < 4) return const [];
    final n = math.min(math.min(maxZooms, most ?? maxZooms), shown);
    final picked = <int>{
      for (var k = 0; k < shown; k++)
        if (photos[k].caption?.trim().isNotEmpty ?? false) k,
    }.take(n).toSet();
    for (var j = 0; picked.length < n && j < n * 4; j++) {
      // Spread over the sheet: 1/6, 1/2, 5/6 of the way, then neighbours.
      final at = ((j % n) * 2 + 1) * shown ~/ (2 * n) + j ~/ n;
      picked.add(at.clamp(0, shown - 1));
    }
    for (var k = 0; picked.length < n; k++) {
      picked.add(k);
    }
    return picked.toList()..sort();
  }

  /// A moment's length: the prototype's (8 beats; a strip 12), longer
  /// when a caption needs its reading time from when it shows.
  static int _momentBeats(LrMoment m, LrBeat beat) {
    double read(LrPhoto p) {
      final c = p.caption?.trim();
      return c == null || c.isEmpty || p.captionHidden
          ? 0
          : beat.secToBeat(FilmTextRules.readingTime(c));
    }

    final need = switch (m) {
      // Tag 1 shows from lb 1, tag 2 from lb 4.
      LrTaped(:final photos) => math.max(
        1 + read(photos[0]),
        4 + read(photos[1]),
      ),
      LrPile(:final photos) => [
        for (final (k, p) in photos.indexed) pileSlap(k) + read(p),
      ].reduce(math.max),
      LrStrip(:final photos) => stripEnd(stripSteps(photos, beat)),
      // Print i lands on 0.25 i; its caption shows from there.
      LrLastOrders(:final photos) => [
        for (final (k, p) in photos.indexed) 0.25 * k + read(p),
      ].reduce(math.max),
    };
    return math.max(m.type.beats, (need - 1e-9).ceil());
  }

  /// When pile (burst) print [k] is slapped down, and picked up again.
  static double pileSlap(int k) => 1.0 + k;
  static double pilePickUp(int k) => 5.0 + k;

  /// How long the strip dwells on each photo: a beat, or a caption's
  /// reading time.
  static List<double> stripSteps(List<LrPhoto> photos, LrBeat beat) => [
    for (final p in photos)
      math.max(
        1.0,
        (p.caption?.trim().isNotEmpty ?? false) && !p.captionHidden
            ? beat.secToBeat(FilmTextRules.readingTime(p.caption!))
            : 0,
      ),
  ];

  /// The strip's first focus (lb 2, then one a step); it holds on the last
  /// until the scene ends.
  static const stripFirst = 2.0;
  static double stripEnd(List<double> steps) =>
      stripFirst + steps.fold(0.0, (a, b) => a + b);

  /// The Note: line i prints from lb 1 + 2i, the signature at 1 + 2L
  /// (12 beats for 5 lines); longer when a line needs its reading time
  /// from when it prints (#399).
  static int _noteBeats(LrNoteLines lines, LrBeat beat) {
    var need = noteLineAt(lines.lines.length) + 1;
    for (final (i, line) in lines.lines.indexed) {
      need = math.max(
        need,
        noteLineAt(i) + beat.secToBeat(FilmTextRules.readingTime(line)),
      );
    }
    return math.max(12, (need - 1e-9).ceil());
  }

  /// When note line [i] starts printing (2 characters a frame); line
  /// `lines.length` is the signature.
  static double noteLineAt(int i) => 1.0 + 2 * i;
}

extension LrCardKindTiles on LrCardKind {
  /// The most prints the card shows: 3 rows of 6 on the sheet, 5 of 6 on
  /// the wall.
  int get tiles => this == LrCardKind.chalkboard ? 18 : 30;

  /// How many prints the card shows for [n] photos (`cardTiles`, the
  /// wall's `cnt`): whole rows of 6 from 6 on. The wall fills its rows
  /// with [earlier] chapters' photos after its own.
  int shownFor(int n, {int earlier = 0}) {
    final avail = this == LrCardKind.wall ? n + earlier : n;
    return avail >= 6 ? math.min(tiles, avail ~/ 6 * 6) : avail;
  }

  /// How many of the chapter's own [n] photos show.
  int ownShown(int n, {int earlier = 0}) =>
      math.min(n, shownFor(n, earlier: earlier));
}
