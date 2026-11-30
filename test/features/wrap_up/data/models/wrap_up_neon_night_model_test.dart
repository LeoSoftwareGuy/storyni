import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_model.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_neon_night_model.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_neon_night.dart';

Map<String, dynamic> _content() => {
  'neon_night': {
    'nn_version': 1,
    'title': 'Night out',
    'start_date': '2026-11-14',
    'place': 'Tallinn',
    'plan': [
      {'time': '22:00', 'title': 'Pre-drinks', 'done': true},
      {'time': '25:00', 'title': 'Bad time'},
      {'time': '03:00', 'title': 'Afterparty', 'done': false},
    ],
    'chapters': [
      {
        'title': 'Doors open',
        'photos': [
          {'id': 'p1', 'taken_at': '2026-11-14T20:10:00Z'},
          {
            'id': 'p2',
            'taken_at': '2026-11-14T20:20:00Z',
            'caption': 'Lost the keys',
            'hero_score': 4,
          },
          {'id': 'broken'},
        ],
        'note': 'Queue was worth it.',
        'card_photo_ids': ['p2', 3],
        'card_zooms': 1,
        'moments': [
          {
            'type': 'split',
            'photo_ids': ['p1', 'p2'],
            'place': 'Main stage',
            'words': [
              {'photo_id': 'p2', 'text': 'Lost the keys'},
              {'photo_id': 'p1'},
            ],
          },
          {
            'type': 'slideshow',
            'photo_ids': ['p1', 'p2'],
          },
        ],
      },
      {'title': 'No photos', 'photos': <Object>[], 'moments': <Object>[]},
    ],
    'note': {
      'text': 'Best night ever',
      'number': 4,
      'written_at': '2026-11-14T22:31:00Z',
      'photo_id': 'p2',
    },
    'headline': 'Best night ever',
    'first_name': 'Leo',
    'totals': {'photos': 2, 'notes': 4, 'ticks': 1, 'moments': 2},
    'heart_photo_ids': ['p1', 7, 'p2'],
  },
};

void main() {
  test('reads content.neon_night, dropping what is malformed (#363)', () {
    final nn = parseWrapUpNeonNight(_content())!;

    expect(nn.title, 'Night out');
    expect(nn.startDate, DateTime(2026, 11, 14));
    expect(nn.place, 'Tallinn');
    expect(nn.plan, const [
      WrapUpNeonPlanRow(time: '22:00', title: 'Pre-drinks', done: true),
      WrapUpNeonPlanRow(time: '03:00', title: 'Afterparty'),
    ]);
    expect(nn.chapters, hasLength(1));
    final chapter = nn.chapters.single;
    expect(chapter.photos.map((p) => p.id), ['p1', 'p2']);
    expect(chapter.photos.first.takenAt, DateTime.utc(2026, 11, 14, 20, 10));
    // The user's caption (#387); none → null.
    expect(chapter.photos.first.caption, isNull);
    expect(chapter.photos[1].caption, 'Lost the keys');
    // Its hero score (#446); none → null.
    expect(chapter.photos[1].heroScore, 4);
    expect(chapter.photos.first.heroScore, isNull);
    expect(chapter.note, 'Queue was worth it.');
    expect(chapter.moments, const [
      WrapUpNeonMoment(
        type: 'split',
        photoIds: ['p1', 'p2'],
        place: 'Main stage',
        // The words it shows (#448); one without text is dropped.
        words: {'p2': 'Lost the keys'},
      ),
    ]);
    expect(nn.note!.number, 4);
    expect(nn.note!.writtenAt, DateTime.utc(2026, 11, 14, 22, 31));
    expect(nn.note!.photoId, 'p2');
    expect(nn.headline, 'Best night ever');
    expect(nn.firstName, 'Leo');
    expect(
      nn.totals,
      const WrapUpNeonTotals(photos: 2, notes: 4, ticks: 1, moments: 2),
    );
    expect(nn.heartPhotoIds, ['p1', 'p2']);
    // The card's own photos (#390), malformed ids dropped.
    expect(chapter.cardPhotoIds, ['p2']);
    expect(chapter.cardZooms, 1);
  });

  test('older content: no card_zooms, no moment words (#448)', () {
    final content = _content();
    final chapter =
        ((content['neon_night'] as Map)['chapters'] as List).first as Map;
    chapter.remove('card_zooms');
    for (final m in chapter['moments'] as List) {
      (m as Map).remove('words');
    }
    final nn = parseWrapUpNeonNight(content)!;
    expect(nn.chapters.first.cardZooms, isNull);
    expect(nn.chapters.first.moments.first.words, isNull);
  });

  test('older content without heart_photo_ids: an empty list (#378)', () {
    final content = _content();
    (content['neon_night'] as Map).remove('heart_photo_ids');
    expect(parseWrapUpNeonNight(content)!.heartPhotoIds, isEmpty);
  });

  test("a chapter's days and lines (#398); older content has none", () {
    final content = _content();
    final chapter =
        ((content['neon_night'] as Map)['chapters'] as List).first as Map;
    chapter['days'] = ['2026-11-14', 'not a day'];
    chapter['excerpts'] = [
      {
        'text': 'Заказали 4,5 кг рёбер!',
        'note_id': 'n1',
        'photo_id': 'p2',
        'source': 'director',
        'score': 4,
      },
      {'text': 'Lost the keys at 2.', 'note_id': 'n2', 'source': 'code'},
      {'text': '  ', 'note_id': 'n3'},
      {'text': 'No note'},
    ];
    chapter['rejected_excerpts'] = [
      {'text': 'It was fun.', 'score': -2},
      7,
    ];
    final parsed = parseWrapUpNeonNight(content)!.chapters.first;
    expect(parsed.days, [DateTime(2026, 11, 14)]);
    expect(parsed.excerpts, const [
      WrapUpNeonExcerpt(
        text: 'Заказали 4,5 кг рёбер!',
        noteId: 'n1',
        photoId: 'p2',
        fromDirector: true,
        score: 4,
      ),
      WrapUpNeonExcerpt(text: 'Lost the keys at 2.', noteId: 'n2'),
    ]);
    expect(parsed.rejectedExcerpts, const [
      WrapUpNeonRejectedExcerpt(text: 'It was fun.', score: -2),
    ]);

    final older = parseWrapUpNeonNight(_content())!.chapters.first;
    expect(older.excerpts, isEmpty);
    expect(older.days, isEmpty);
  });

  test('no title, no chapter with photos, or another version: none', () {
    for (final edit in <void Function(Map<String, dynamic>)>[
      (nn) => nn['nn_version'] = 2,
      (nn) => nn['title'] = '  ',
      (nn) => nn['chapters'] = [
        {'title': 'Empty', 'photos': <Object>[]},
      ],
    ]) {
      final content = _content();
      edit(content['neon_night'] as Map<String, dynamic>);
      expect(parseWrapUpNeonNight(content), isNull);
    }
    expect(parseWrapUpNeonNight(const {}), isNull);
  });

  test('a wrap-up row carries it', () {
    final model = WrapUpModel.fromRow({
      'content': _content(),
      'generated_at': '2026-11-15T00:00:00Z',
    });
    expect(model.neonNight?.title, 'Night out');
    expect(
      WrapUpModel.fromRow({
        'content': const <String, dynamic>{},
        'generated_at': '2026-11-15T00:00:00Z',
      }).neonNight,
      isNull,
    );
  });

  test("the Note's place among the chapters (#473); older content: none", () {
    final content = _content();
    final note = (content['neon_night'] as Map)['note'] as Map;
    expect(parseWrapUpNeonNight(content)!.note!.afterChapter, isNull);
    note['after_chapter'] = 1;
    expect(parseWrapUpNeonNight(content)!.note!.afterChapter, 1);
    note['after_chapter'] = -1;
    expect(parseWrapUpNeonNight(content)!.note!.afterChapter, isNull);
    note['after_chapter'] = '1';
    expect(parseWrapUpNeonNight(content)!.note!.afterChapter, isNull);
  });
}
