import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/film_captions.dart';

typedef _P = ({String id, String? caption, String? place});

List<_P> _once(List<_P> photos, {List<String?> shown = const []}) =>
    onceACaption<_P>(
      photos,
      caption: (p) => p.caption,
      place: (p) => p.place,
      withCaption: (p, c) => (id: p.id, caption: c, place: p.place),
      shown: shown,
    );

void main() {
  group('onceACaption (#561)', () {
    test(
      'a twin caption shows on the first print only, the second its place',
      () {
        final out = _once([
          (id: 'a', caption: 'Sunset', place: 'Muscat'),
          (id: 'b', caption: 'sunset!', place: 'Nizwa'),
        ]);
        expect(out.map((p) => p.caption), ['Sunset', 'Nizwa']);
      },
    );

    test('a twin whose place is shown already gets no caption', () {
      final out = _once([
        (id: 'a', caption: 'Beach', place: null),
        (id: 'b', caption: 'Muscat', place: null),
        (id: 'c', caption: 'Beach', place: 'Muscat'),
      ]);
      expect(out.map((p) => p.caption), ['Beach', 'Muscat', null]);
    });

    test("a print never repeats the scene's own words", () {
      final out = _once(
        [
          (id: 'a', caption: 'Rovaniemi', place: 'Rovaniemi'),
          (id: 'b', caption: 'Reindeer', place: 'Rovaniemi'),
        ],
        shown: ['Rovaniemi', null],
      );
      expect(out.map((p) => p.caption), [null, 'Reindeer']);
    });

    test('different captions stay as they are', () {
      final photos = <_P>[
        (id: 'a', caption: 'One', place: 'X'),
        (id: 'b', caption: null, place: 'X'),
        (id: 'c', caption: 'Two', place: 'X'),
      ];
      expect(_once(photos), photos);
    });
  });
}
