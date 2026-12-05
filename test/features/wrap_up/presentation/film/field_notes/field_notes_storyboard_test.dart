import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/controllers/wrap_up_state.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_storyboard.dart';
import 'package:traviato/features/wrap_up/presentation/pages/film_plan_inspector_page.dart';

import '../../../fakes/fake_wrap_up_repository.dart';

List<String> _rows(String table) =>
    table.split('\n').where((l) => RegExp(r'^\| \d+ \|').hasMatch(l)).toList();

void main() {
  test('Field Notes: one row per scene as the player plays it (#494)', () {
    final story = FnExamples.hike;
    final table = FilmStoryboard.fieldNotes(story, memory: story.title);
    final film = FieldNotesCanvas.filmFor(story);

    expect(table, startsWith('# Kungsleden, four days · Field Notes\n'));
    expect(
      table,
      contains('Length ${film.timeline.total.toStringAsFixed(1)} s'),
    );
    expect(table, contains('route · 96 bpm · max 71.5 s'));
    expect(table, contains('photos in scenes'));
    final rows = _rows(table);
    expect(rows, hasLength(film.timeline.scenes.length));
    expect(rows.first, contains('Opening · trailhead'));
    expect(rows[1], contains('The plan · 5 quests'));
    expect(rows[1], contains('14:20 Swim in a glacier lake ✓'));
    expect(rows[2], contains('Day page · route'));
    expect(rows[2], contains('day 1 · Abisko'));
    expect(rows.any((r) => r.contains('Field notes page')), isTrue);
    expect(rows.last, contains('Closing'));
  });

  test('a small camp film shows its floor', () {
    final story = FnExamples.quiet;
    final table = FilmStoryboard.fieldNotes(story, memory: story.title);
    expect(table, contains('camp · 96 bpm · max 53.5 s · min 46 s'));
  });

  test('the Plan inspector copies Field Notes, then the safety net', () {
    final table = filmStoryboardFor(
      WrapUpState(wrapUp: buildWrapUpEntity(), fieldNotes: FnExamples.hike),
    );
    expect(table, startsWith('# Kungsleden, four days · Field Notes'));
  });
}
