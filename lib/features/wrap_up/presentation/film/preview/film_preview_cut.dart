import '../field_notes/fn_timeline.dart';
import '../first_snow/fs_timeline.dart';
import '../golden_vows/golden_vows_scene_spec.dart';
import '../golden_vows/golden_vows_story.dart';
import '../golden_vows/golden_vows_timeline.dart';
import '../neon_night/neon_night_scene_spec.dart';
import '../neon_night/neon_night_timeline.dart';
import '../sky_story/sky_scene_spec.dart';
import '../timeline/film_timeline.dart';
import '../sunkissed/sk_story.dart';

/// One scene, for the cut: when it starts on the film's clock, and the
/// chapter it belongs to (null: the opening, a plan, the finale, the end).
typedef PreviewScene = ({double start, int? chapter});

/// Where a locked memory's film stops (#600, docs/design/film-passes/
/// FILM_PASSES.md §4): at the end of chapter 1, which is where chapter 2's
/// first scene starts. Every film's chapters are its Journal days in order
/// (#561), so "chapter 2" is the same thing in every template; each one
/// marks its scenes' chapters in its own way, read below.
///
/// The app owns the films' timing (Neon Night fits its length on the
/// phone, First Snow and Field Notes play their own clock), so the cut is
/// found on the timeline that actually plays, not sent by the server.
abstract final class FilmPreviewCut {
  /// A one-chapter film stops at its last scene boundary up to this time:
  /// about the length of a chapter in a longer film.
  static const singleChapterStop = 18.0;

  /// The stop for [scenes] in play order, on a film of [total] s: chapter
  /// 2's first scene's start, else (one chapter) the last scene boundary
  /// at or before [singleChapterStop], else [singleChapterStop] itself.
  static double stopAt(List<PreviewScene> scenes, double total) {
    int? first;
    for (final s in scenes) {
      final c = s.chapter;
      if (c == null) continue;
      if (first == null) {
        first = c;
      } else if (c != first && s.start > 0) {
        return s.start.clamp(0.0, total);
      }
    }
    var stop = 0.0;
    for (final s in scenes) {
      if (s.start > 0 && s.start <= singleChapterStop) stop = s.start;
    }
    if (stop <= 0) stop = singleChapterStop;
    return stop < total ? stop : total;
  }

  /// Sky Story: page i is chapter i, and the interlude leading into it too.
  static double sky(FilmTimeline<SkySceneSpec> timeline) => stopAt([
    for (final s in timeline.scenes)
      (
        start: s.start,
        chapter: switch (s.spec) {
          SkyInterludeSpec(:final index) => index,
          SkyChapterSpec(:final index) => index,
          _ => null,
        },
      ),
  ], timeline.total);

  /// Golden Vows: each chapter opens on its titled page; a chapter's
  /// second page of prints ([GvChapter.isSecondPage]) and the main pages
  /// after it stay in it.
  static double goldenVows(GoldenVowsTimeline timeline, GoldenVowsStory story) {
    final ordinals = <int>[];
    var n = -1;
    for (final c in story.chapters) {
      if (!c.isSecondPage) n++;
      ordinals.add(n < 0 ? 0 : n);
    }
    int? current;
    return stopAt([
      for (final s in timeline.film.scenes)
        (
          start: s.start,
          chapter: switch (s.spec) {
            GvPageSpec(kind: GvPageKind.chapter, :final index) =>
              current = index < ordinals.length ? ordinals[index] : index,
            GvPageSpec(kind: GvPageKind.hero) => current,
            _ => null,
          },
        ),
    ], timeline.total);
  }

  /// Neon Night: cards and moments carry their chapter.
  static double neonNight(NeonNightTimeline timeline) => stopAt([
    for (final s in timeline.film.scenes)
      (
        start: s.start,
        chapter: switch (s.spec) {
          NnChapterCardSpec(:final chapter) => chapter,
          NnMomentSpec(:final chapter) => chapter,
          _ => null,
        },
      ),
  ], timeline.total);

  /// Field Notes: a scene's group is its chapter (its day page opens it).
  static double fieldNotes(FnTimeline timeline) => stopAt([
    for (final s in timeline.scenes) (start: s.start, chapter: s.scene.group),
  ], timeline.total);

  /// First Snow: scenes carry their chapter.
  static double firstSnow(FsTimeline timeline) => stopAt([
    for (final s in timeline.scenes) (start: s.start, chapter: s.scene.chapter),
  ], timeline.total);

  /// Sunkissed: each day page (day or route) opens a chapter (#562); the
  /// scenes after it are in it, the finale and ending in none.
  static double sunkissed(SkPlan plan) {
    var chapter = -1;
    return stopAt([
      for (final s in plan.scenes)
        (
          start: s.start,
          chapter: switch (s.type) {
            SkSceneType.day || SkSceneType.route => ++chapter,
            SkSceneType.finale || SkSceneType.ending => null,
            _ => chapter < 0 ? null : chapter,
          },
        ),
    ], plan.total);
  }
}
