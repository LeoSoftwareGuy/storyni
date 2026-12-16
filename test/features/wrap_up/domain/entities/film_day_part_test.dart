import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/domain/entities/film_day_part.dart';

void main() {
  test("parses the server's parts, nothing else (#561)", () {
    expect(FilmDayPart.parse('morning'), FilmDayPart.morning);
    expect(FilmDayPart.parse('afternoon'), FilmDayPart.afternoon);
    expect(FilmDayPart.parse('evening'), FilmDayPart.evening);
    expect(FilmDayPart.parse('night'), isNull);
    expect(FilmDayPart.parse(null), isNull);
  });

  test('labels a part of a split day in the film language', () {
    expect(FilmDayPart.morning.after('Day 1', ru: false), 'Day 1 · morning');
    expect(FilmDayPart.afternoon.after('День 2', ru: true), 'День 2 · день');
    expect(FilmDayPart.evening.after('День 2', ru: true), 'День 2 · вечер');
  });
}
