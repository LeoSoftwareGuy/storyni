import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_first_snow_model.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_first_snow.dart';
import 'package:traviato/features/wrap_up/presentation/film/first_snow/fs_examples.dart';

void main() {
  test("reads the server's content (the ski week)", () {
    final fs = parseWrapUpFirstSnow({
      'first_snow': FsExamples.contentOf('ski'),
    })!;
    expect(fs.bpm, 92);
    expect(fs.scenes.first.type, WrapUpFsSceneType.opening);
    expect(fs.scenes.last.type, WrapUpFsSceneType.ending);
    expect(fs.finalePhotoIds, hasLength(35));
    expect(fs.quests, isNotEmpty);
    expect(fs.seconds, closeTo(74.67, 0.1));
  });

  test('Norway walks its footprints', () {
    final fs = parseWrapUpFirstSnow({
      'first_snow': FsExamples.contentOf('norway'),
    })!;
    expect(fs.variant, WrapUpFsVariant.footprints);
    expect(
      fs.scenes.where((s) => s.type == WrapUpFsSceneType.footprints),
      isNotEmpty,
    );
  });

  Map<String, dynamic> minimal([Map<String, dynamic> extra = const {}]) => {
    'fs_version': 1,
    'title': 'Snow',
    'scenes': [
      {'type': 'opening', 'beats': 8},
      {'type': 'glacier', 'beats': 4},
      {
        'type': 'hero',
        'beats': 0,
        'photo_ids': ['a'],
      },
      {
        'type': 'hero',
        'beats': 7,
        'photo_ids': ['a'],
        'line': {'text': 'Cold hands', 'note_id': 'n1'},
        'tod': 'noon',
        'counter': '1 / 3',
      },
    ],
    'finale_photo_ids': ['a'],
    ...extra,
  };

  test('an unknown scene, or one without beats, is dropped', () {
    final fs = parseWrapUpFirstSnow({'first_snow': minimal()})!;
    expect(fs.scenes, hasLength(2));
    final hero = fs.scenes[1];
    expect(hero.line, 'Cold hands');
    expect(hero.lineNoteId, 'n1');
    expect(hero.tod, WrapUpFsTod.noon);
    expect(hero.counter, '1 / 3');
    // Defaults: 92 bpm, English, snowfall.
    expect(fs.bpm, 92);
    expect(fs.language, 'en');
    expect(fs.variant, WrapUpFsVariant.snowfall);
  });

  test('null when absent, another version, untitled or without scenes', () {
    expect(parseWrapUpFirstSnow({}), isNull);
    expect(parseWrapUpFirstSnow({'first_snow': 'x'}), isNull);
    expect(
      parseWrapUpFirstSnow({
        'first_snow': minimal({'fs_version': 2}),
      }),
      isNull,
    );
    expect(
      parseWrapUpFirstSnow({
        'first_snow': minimal({'title': null}),
      }),
      isNull,
    );
    expect(
      parseWrapUpFirstSnow({
        'first_snow': minimal({'scenes': <Object>[]}),
      }),
      isNull,
    );
  });
}
