import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_first_snow.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/first_snow_story.dart';

WrapUpFsScene _scene(
  WrapUpFsSceneType type,
  List<String> ids, {
  String? line,
  int? frozenIdx,
}) => WrapUpFsScene(
  type: type,
  beats: 6,
  photoIds: ids,
  line: line,
  frozenIdx: frozenIdx,
);

WrapUpFirstSnow _fs(List<WrapUpFsScene> scenes, {bool multiDay = false}) =>
    WrapUpFirstSnow(
      bpm: 92,
      title: 'Snow',
      language: 'en',
      variant: WrapUpFsVariant.snowfall,
      scenes: [
        _scene(WrapUpFsSceneType.opening, const []),
        ...scenes,
        _scene(WrapUpFsSceneType.finale, const []),
        _scene(WrapUpFsSceneType.ending, const []),
      ],
      chapters: const [WrapUpFsChapter(firstDay: 2, lastDay: 2, title: 'Lift')],
      multiDay: multiDay,
      finalePhotoIds: const ['a', 'b', 'c', 'd', 'e'],
      photoScores: const {'a': 2, 'b': 5},
    );

Map<String, FsPhoto> _photos(Iterable<String> ids) => {
  for (final id in ids) id: FsPhoto(id: id),
};

void main() {
  test('a deleted photo leaves its scene, which retypes to what fits', () {
    final story = firstSnowFromWrapUp(
      _fs([
        _scene(WrapUpFsSceneType.scattered, const ['a', 'b', 'c', 'd']),
        _scene(WrapUpFsSceneType.hero, const ['x']),
      ]),
      photos: _photos(['a', 'b', 'c']),
      seed: 't',
    )!;
    final types = story.scenes.map((s) => s.type).toList();
    // 3 of 4 scattered prints left: an icicle line; the hero is gone.
    expect(types, contains(WrapUpFsSceneType.icicle));
    expect(types, isNot(contains(WrapUpFsSceneType.hero)));
    expect(types, isNot(contains(WrapUpFsSceneType.scattered)));
    expect(story.finalePhotos.map((p) => p.id), ['a', 'b', 'c']);
  });

  test('a pair that lost its frozen print freezes the better one', () {
    final story = firstSnowFromWrapUp(
      _fs([
        _scene(WrapUpFsSceneType.pair, const ['a', 'b', 'c'], frozenIdx: 2),
      ]),
      photos: _photos(['a', 'b']),
      seed: 't',
    )!;
    final pair = story.scenes.firstWhere(
      (s) => s.type == WrapUpFsSceneType.pair,
    );
    expect(pair.frozenIdx, 1); // b scores 5.
  });

  test('a note page without its line is dropped', () {
    final story = firstSnowFromWrapUp(
      _fs([
        _scene(WrapUpFsSceneType.note, const ['a']),
      ]),
      photos: _photos(['a']),
      seed: 't',
    )!;
    expect(
      story.scenes.map((s) => s.type),
      isNot(contains(WrapUpFsSceneType.note)),
    );
  });

  test('a day transition shows the day, then the title, when multi-day', () {
    const scene = WrapUpFsScene(
      type: WrapUpFsSceneType.snowday,
      beats: 3,
      chapter: 0,
    );
    final multi = firstSnowFromWrapUp(
      _fs([scene], multiDay: true),
      photos: _photos(['a']),
      seed: 't',
    )!.scenes.firstWhere((s) => s.type == WrapUpFsSceneType.snowday);
    expect(multi.big, 'Day 2');
    expect(multi.small, 'Lift');
    final one = firstSnowFromWrapUp(
      _fs([scene]),
      photos: _photos(['a']),
      seed: 't',
    )!.scenes.firstWhere((s) => s.type == WrapUpFsSceneType.snowday);
    expect(one.big, 'Lift');
    expect(one.small, isNull);
  });

  test('null when none of its photos can be shown', () {
    expect(
      firstSnowFromWrapUp(_fs(const []), photos: const {}, seed: 't'),
      isNull,
    );
  });
}
