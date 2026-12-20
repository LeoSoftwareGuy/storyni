import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/domain/entities/film_preview_days.dart';

void main() {
  test("reads content.preview (#600)", () {
    final days = parseFilmPreviewDays({
      'preview': {'chapters': 3, 'from_day': 2, 'last_day': 6},
    });
    expect(days, const FilmPreviewDays(chapters: 3, fromDay: 2, lastDay: 6));
    expect(days!.hasDays, isTrue);
    expect(days.isOneDay, isFalse);
  });

  test('a one-chapter film or a one-day memory has no days', () {
    expect(
      parseFilmPreviewDays({
        'preview': {'chapters': 1, 'from_day': null, 'last_day': 4},
      })!.hasDays,
      isFalse,
    );
    expect(
      parseFilmPreviewDays({
        'preview': {'chapters': 2, 'from_day': 1, 'last_day': 1},
      })!.hasDays,
      isFalse,
    );
  });

  test('no preview (a film kept before Film passes) is null', () {
    expect(parseFilmPreviewDays({}), isNull);
    expect(parseFilmPreviewDays({'preview': 'x'}), isNull);
  });
}
