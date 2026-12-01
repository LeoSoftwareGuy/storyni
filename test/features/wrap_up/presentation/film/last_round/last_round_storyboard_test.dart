import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_storyboard.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_fit.dart';
import 'package:traviato/features/wrap_up/presentation/film/last_round/last_round_story.dart';

import 'lr_test_fonts.dart';

List<String> _rows(String table) =>
    table.split('\n').where((l) => RegExp(r'^\| \d+ \|').hasMatch(l)).toList();

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadLastRoundFonts();
  });

  test('Last Round: one row per scene as the player plays it (#476)', () {
    final story = LastRoundFixtures.reference;
    final table = FilmStoryboard.lastRound(story, memory: 'Friday Drinks');
    final film = LastRoundCanvas.filmFor(LrFit.toLimit(story));

    expect(table, startsWith('# Friday Drinks · Last Round\n'));
    expect(
      table,
      contains('Length ${film.timeline.total.toStringAsFixed(1)} s'),
    );
    expect(table, contains('max 75 s'));
    expect(table, contains('photos shown in scenes'));
    final rows = _rows(table);
    expect(rows, hasLength(film.timeline.scenes.length));
    expect(rows.first, contains('Ignition'));
    expect(rows[1], contains("Tonight's specials"));
    expect(rows[1], contains('19:00'));
    expect(
      rows.firstWhere((r) => r.contains('Ch 1 chalkboard')),
      contains('Queue at the bar. Worth it.'),
    );
    expect(rows.any((r) => r.contains('Ch 2 wall')), isTrue);
    expect(rows.any((r) => r.contains('Ch 2 · strip')), isTrue);
    expect(
      rows.firstWhere((r) => r.contains('Note on a receipt')),
      contains('BEST NIGHT'),
    );
    expect(
      rows.firstWhere((r) => r.contains('Finale')),
      contains('balloon of'),
    );
    expect(rows.last, contains('Ending receipt'));
  });

  test('a film without quests or a note has no such rows', () {
    final table = FilmStoryboard.lastRound(
      LastRoundFixtures.night(
        chapters: 3,
        photoCount: 30,
        specials: false,
        note: false,
      ),
      memory: 'Quiet',
    );
    expect(table, isNot(contains('specials')));
    expect(table, isNot(contains('Note on a receipt')));
  });
}
