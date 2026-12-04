import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_field_notes_model.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_field_notes.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_examples_data.dart';

void main() {
  test("the app's examples are the edge function's (write_fn_examples.ts)", () {
    final server = jsonDecode(
      File(
        'supabase/functions/generate_wrap_up/fn_examples.json',
      ).readAsStringSync(),
    );
    expect(jsonDecode(fnExamplesJson), server);
  });

  test('every example plays, with its photos resolved', () {
    for (final name in FnExamples.names) {
      final story = FnExamples.byName(name);
      expect(story.scenes, isNotEmpty, reason: name);
      expect(story.scenes.first.type, WrapUpFnSceneType.opening);
      expect(story.scenes.last.type, WrapUpFnSceneType.closing);
      for (final s in story.scenes) {
        if (s.type == WrapUpFnSceneType.daytrans ||
            s.type == WrapUpFnSceneType.plan) {
          continue;
        }
        expect(s.photos, isNotEmpty, reason: '$name ${s.type}');
      }
    }
    final hike = FnExamples.hike;
    expect(hike.variant, WrapUpFnVariant.route);
    expect(hike.groups.length, 4);
    // The plan by time (#494): the engine's example listed them unsorted.
    expect(hike.quests.map((q) => q.time), [
      '04:30',
      '09:10',
      '14:20',
      '17:45',
      '19:00',
    ]);
    // Journal days and hero scores reach the photos.
    expect(hike.finalePhotos.last.day, 4);
    expect(
      hike.finalePhotos.every((p) => p.quality >= 0 && p.quality <= 1),
      isTrue,
    );
  });

  group('fieldNotesFromWrapUp', () {
    final fn = parseWrapUpFieldNotes({
      'field_notes': {
        'fn_version': 1,
        'title': 'T',
        'cover_photo_id': 'gone',
        'scenes': [
          {
            'type': 'opening',
            'photo_ids': ['gone'],
            'tod': 'dawn',
            'beats': 6,
          },
          {'type': 'daytrans', 'group': 0, 'tod': 'noon', 'beats': 5},
          {
            'type': 'hero',
            'group': 0,
            'photo_ids': ['gone'],
            'tod': 'noon',
            'beats': 4,
          },
          {
            'type': 'specimen',
            'group': 0,
            'photo_ids': ['a', 'gone', 'b'],
            'tod': 'noon',
            'beats': 6,
          },
          {'type': 'finale', 'tod': 'golden', 'beats': 8},
          {
            'type': 'closing',
            'photo_ids': ['gone'],
            'tod': 'golden',
            'beats': 8,
          },
        ],
        'finale_photo_ids': ['a', 'gone', 'b'],
        'photo_scores': {'a': 5, 'b': 1},
      },
    })!;

    test(
      'a gone photo leaves its scene; an empty scene goes; the cover gives way',
      () {
        final story = fieldNotesFromWrapUp(
          fn,
          photos: const {
            'a': FnPhoto(id: 'a'),
            'b': FnPhoto(id: 'b'),
          },
          seed: 't',
        )!;
        expect(story.scenes.map((s) => s.type), [
          WrapUpFnSceneType.opening,
          WrapUpFnSceneType.daytrans,
          WrapUpFnSceneType.specimen,
          WrapUpFnSceneType.finale,
          WrapUpFnSceneType.closing,
        ]);
        expect(story.cover.id, 'a');
        expect(story.scenes[2].photos.map((p) => p.id), ['a', 'b']);
        expect(story.scenes[3].photos.map((p) => p.id), ['a', 'b']);
        expect(story.cover.quality, 1);
        expect(story.finalePhotos.last.quality, 0);
      },
    );

    test('without any photo there is no film', () {
      expect(fieldNotesFromWrapUp(fn, photos: const {}, seed: 't'), isNull);
    });
  });

  test('fnDayOf counts from the first day', () {
    expect(fnDayOf(DateTime(2026, 7, 22), DateTime(2026, 7, 20)), 3);
    expect(fnDayOf(null, DateTime(2026, 7, 20)), 1);
  });

  test('the plan: timed quests by day and time, then untimed in order', () {
    const q = WrapUpFnQuest.new;
    final order = fnPlanOrder([
      q(text: 'pack', day: 1),
      q(text: 'train', time: '08:30', day: 1),
      q(text: 'reindeer', time: '09:10', day: 2),
      q(text: 'abiskojaure', time: '17:00', day: 1),
      q(text: 'postcard', day: 2),
      q(text: 'no day', time: '07:00'),
    ]);
    expect(order.map((x) => x.text), [
      'no day',
      'train',
      'abiskojaure',
      'reindeer',
      'pack',
      'postcard',
    ]);
  });
}
