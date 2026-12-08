import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_first_snow.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_labels.dart';

void main() {
  final en = FsLabels.of('en');
  final ru = FsLabels.of('ru');

  test('Russian plurals: 1 / 2–4 / 5+ and the teens', () {
    String notes(int n) => ru.countNotes(n);
    expect(notes(1), '1 заметка');
    expect(notes(3), '3 заметки');
    expect(notes(5), '5 заметок');
    expect(notes(11), '11 заметок');
    expect(notes(21), '21 заметка');
    expect(notes(24), '24 заметки');
    // «фото» doesn't decline.
    expect(ru.countPhotos(5), '5 фото');
    expect(ru.countDays(1), contains('день'));
    expect(ru.countDays(2), contains('дня'));
    expect(ru.countDays(12), contains('дней'));
  });

  test('English plurals', () {
    expect(en.countPhotos(1), '1 photo');
    expect(en.countPhotos(15), '15 photos');
    expect(en.countDays(1), '1 day');
  });

  test('counts hide zeros, and places below 2', () {
    const counts = WrapUpFsCounts(days: 5, photos: 35, notes: 0, places: 1);
    final line = en.counts(counts);
    expect(line, contains('35 photos'));
    expect(line, isNot(contains('note')));
    expect(line, isNot(contains('place')));
  });

  test('dates: one day, a range, across months; Russian months in the '
      'genitive', () {
    final a = DateTime(2026, 1, 14);
    final b = DateTime(2026, 1, 18);
    final c = DateTime(2026, 2, 2);
    expect(en.dates(a, a), contains('14'));
    expect(en.dates(a, b), allOf(contains('14'), contains('18')));
    expect(en.dates(a, c), allOf(contains('Jan'), contains('Feb')));
    expect(ru.dates(a, b), contains('января'));
    expect(ru.dates(a, c), allOf(contains('января'), contains('февраля')));
    expect(en.dates(null, null), isEmpty);
  });

  test('a day label in each language', () {
    expect(en.day(3), contains('3'));
    expect(ru.day(3).toLowerCase(), contains('день'));
  });
}
