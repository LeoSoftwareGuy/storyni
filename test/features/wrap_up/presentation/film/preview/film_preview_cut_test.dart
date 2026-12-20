import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_scene_spec.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_timeline.dart';
import 'package:traviato/features/wrap_up/presentation/film/preview/film_preview_cut.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_scene_spec.dart';
import 'package:traviato/features/wrap_up/presentation/film/sky_story/sky_story_timeline.dart';

void main() {
  group('the cut rule (#600)', () {
    test("stops where chapter 2's first scene starts", () {
      final stop = FilmPreviewCut.stopAt([
        (start: 0, chapter: null),
        (start: 4, chapter: 0),
        (start: 9, chapter: 0),
        (start: 15, chapter: 1),
        (start: 22, chapter: 2),
        (start: 40, chapter: null),
      ], 50);
      expect(stop, 15);
    });

    test('a scene with no chapter between chapters stays in chapter 1', () {
      // A note scene after chapter 1's moments (Neon Night).
      final stop = FilmPreviewCut.stopAt([
        (start: 0, chapter: null),
        (start: 3, chapter: 0),
        (start: 10, chapter: null),
        (start: 16, chapter: 1),
      ], 40);
      expect(stop, 16);
    });

    test('one chapter: the last scene boundary up to 18 s', () {
      final stop = FilmPreviewCut.stopAt([
        (start: 0, chapter: null),
        (start: 5, chapter: 0),
        (start: 12, chapter: 0),
        (start: 17.5, chapter: 0),
        (start: 24, chapter: 0),
        (start: 40, chapter: null),
      ], 50);
      expect(stop, 17.5);
    });

    test('one chapter with no boundary before 18 s stops at 18 s', () {
      final stop = FilmPreviewCut.stopAt([
        (start: 0, chapter: null),
        (start: 30, chapter: 0),
      ], 50);
      expect(stop, FilmPreviewCut.singleChapterStop);
    });
  });

  group('templates', () {
    test("Sky Story stops at the interlude into page 2", () {
      final timeline = SkyStoryTimeline.forChapters(3);
      final interlude = timeline.scenes.firstWhere(
        (s) =>
            s.spec is SkyInterludeSpec &&
            (s.spec as SkyInterludeSpec).index == 1,
      );
      expect(FilmPreviewCut.sky(timeline), interlude.start);
      final page1 = timeline.scenes.firstWhere(
        (s) =>
            s.spec is SkyChapterSpec && (s.spec as SkyChapterSpec).index == 0,
      );
      expect(interlude.start, page1.end);
    });

    test('a one-page Sky Story stops within its page', () {
      final timeline = SkyStoryTimeline.forChapters(1);
      final stop = FilmPreviewCut.sky(timeline);
      expect(stop, greaterThan(0));
      expect(stop, lessThanOrEqualTo(FilmPreviewCut.singleChapterStop));
    });

    test("Neon Night stops at chapter 2's card", () {
      final timeline = NeonNightTimeline.standard(3);
      final card = timeline.film.scenes.firstWhere(
        (s) =>
            s.spec is NnChapterCardSpec &&
            (s.spec as NnChapterCardSpec).chapter == 1,
      );
      expect(FilmPreviewCut.neonNight(timeline), card.start);
    });

    test("Field Notes stops at its second group's first scene", () {
      final film = FieldNotesCanvas.filmFor(FnExamples.hike);
      final groups = film.timeline.scenes
          .where((s) => s.scene.group != null)
          .toList();
      final second = groups.firstWhere(
        (s) => s.scene.group != groups.first.scene.group,
      );
      expect(FilmPreviewCut.fieldNotes(film.timeline), second.start);
      expect(second.start, lessThan(film.timeline.total));
    });
  });
}
