import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_field_notes_model.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_model.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_field_notes.dart';

Map<String, dynamic> _content({Map<String, dynamic> patch = const {}}) => {
  'field_notes': {
    'fn_version': 1,
    'source': 'code',
    'bpm': 96,
    'title': 'Kungsleden, four days',
    'first_name': 'Lena',
    'language': 'en',
    'start_date': '2026-07-20',
    'end_date': '2026-07-23',
    'variant': 'route',
    'cover_photo_id': 'p1',
    'counts': {'days': 4, 'photos': 35, 'notes': 8, 'places': 4},
    'groups': [
      {
        'first_day': 1,
        'last_day': 1,
        'days': ['2026-07-20'],
        'place': 'Abisko',
        'lat': 68.35,
        'lng': 18.83,
      },
    ],
    'quests': [
      {'text': 'Spot a reindeer', 'time': '09:10', 'done': true, 'day': 2},
      {'text': 'Sunrise', 'time': '25:99', 'done': false, 'day': 0},
    ],
    'scenes': [
      {
        'type': 'opening',
        'group': null,
        'photo_ids': ['p1'],
        'tod': 'dawn',
        'beats': 6,
      },
      {
        'type': 'daytrans',
        'group': 0,
        'photo_ids': <String>[],
        'tod': 'morning',
        'beats': 5,
        'title': 'Into the birch forest',
      },
      {
        'type': 'note',
        'group': 0,
        'photo_ids': ['p2'],
        'tod': 'noon',
        'beats': 10,
        'line': {'text': 'Legs gone, heart full.', 'note_id': 'n1'},
      },
      {'type': 'warp', 'beats': 4, 'tod': 'noon'},
      {'type': 'hero', 'beats': 0, 'tod': 'noon'},
    ],
    'finale_photo_ids': ['p1', 'p2'],
    'photo_scores': {'p1': 4.2, 'p2': 3},
    'seconds': 69.4,
    ...patch,
  },
};

void main() {
  group('parseWrapUpFieldNotes (#494)', () {
    test('reads content.field_notes as #495 writes it', () {
      final fn = parseWrapUpFieldNotes(_content())!;
      expect(fn.title, 'Kungsleden, four days');
      expect(fn.firstName, 'Lena');
      expect(fn.bpm, 96);
      expect(fn.variant, WrapUpFnVariant.route);
      expect(fn.startDate, DateTime(2026, 7, 20));
      expect(fn.counts.places, 4);
      expect(fn.groups.single.place, 'Abisko');
      expect(fn.groups.single.lat, 68.35);
      // A quest with a broken time keeps its text, not the time.
      expect(fn.quests.map((q) => q.time), ['09:10', null]);
      // A day is a day number from 1, else none (older content has none).
      expect(fn.quests.map((q) => q.day), [2, null]);
      // Unknown types and scenes without beats are dropped.
      expect(fn.scenes.map((s) => s.type), [
        WrapUpFnSceneType.opening,
        WrapUpFnSceneType.daytrans,
        WrapUpFnSceneType.note,
      ]);
      expect(fn.scenes[1].title, 'Into the birch forest');
      expect(fn.scenes[1].group, 0);
      expect(fn.scenes[2].line, 'Legs gone, heart full.');
      expect(fn.scenes[2].lineNoteId, 'n1');
      expect(fn.photoScores, {'p1': 4.2, 'p2': 3.0});
      expect(fn.seconds, 69.4);
    });

    test('is null for another version, no title or no scenes', () {
      expect(parseWrapUpFieldNotes(const {}), isNull);
      expect(parseWrapUpFieldNotes(_content(patch: {'fn_version': 2})), isNull);
      expect(parseWrapUpFieldNotes(_content(patch: {'title': ' '})), isNull);
      expect(parseWrapUpFieldNotes(_content(patch: {'scenes': []})), isNull);
      expect(
        parseWrapUpFieldNotes({'field_notes': 'broken'}),
        isNull,
      );
    });

    test('a wrap-up row carries it', () {
      final wrapUp = WrapUpModel.fromRow({
        'content': _content(),
        'generated_at': '2026-12-04T10:00:00Z',
      });
      expect(wrapUp.fieldNotes?.title, 'Kungsleden, four days');
    });
  });
}
