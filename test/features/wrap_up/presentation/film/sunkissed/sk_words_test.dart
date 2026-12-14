import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_sunkissed_model.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scene.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scene_note.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_text.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sunkissed_story.dart';

import 'sk_render_helper.dart';

// #557: the words of Sunkissed — stop labels, the scenes' note lines, the
// note page's drips — after the Oman phone test.
void main() {
  setUpAll(loadSkFonts);

  group('stop labels', () {
    test('a place name, else a short caption with "…"', () {
      expect(
        skPlaceLabel(
          const SkPhoto(
            id: 'a',
            caption: 'Largest candellier in the world',
            place: 'Muscat',
          ),
        ),
        'Muscat',
      );
      final short = skPlaceLabel(
        const SkPhoto(id: 'a', caption: 'Largest candellier in the world'),
      )!;
      expect(short.runes.length, lessThanOrEqualTo(skLabelChars));
      expect(short, endsWith('…'));
      expect(short, startsWith('Largest candellier'));
    });

    test('a carried photo never repeats the caption the scene before '
        'showed', () {
      // The hero showed its caption (caption ?? place).
      const captioned = SkPhoto(
        id: 'a',
        caption: 'Largest candellier in the world',
        place: 'Muscat',
      );
      expect(skPlaceLabel(captioned, carried: true), 'Muscat');
      // No caption: the hero showed the place, so the route writes none.
      const placeOnly = SkPhoto(id: 'b', caption: 'Nizwa', place: 'Nizwa');
      expect(skPlaceLabel(placeOnly, carried: true), isNull);
      const bare = SkPhoto(id: 'c', caption: 'Wadi Shab');
      expect(skPlaceLabel(bare, carried: true), isNull);
    });
  });

  group('safe area', () {
    const long = 'Largest candellier in the world, Grand Mosque';
    final photos = [
      for (final (i, p) in skTestPhotos(8).indexed)
        SkPhoto(
          id: p.id,
          orientation: p.orientation,
          caption: '$long $i',
          hour: p.hour,
        ),
    ];

    SkSceneSpec spec(SkSceneType type) => SkSceneSpec(
      type: type,
      start: 0,
      dur: type.typicalBeats * SkFrame.beat,
      photos: photos.take(type.maxPhotos).toList(),
      questItems: const [
        'Swim in Wadi Shab before the crowds arrive at noon',
        'Grand Mosque',
        'Mutrah souq',
      ],
      note: 'We went to this small place we would never go ourselves.',
      line: 'We went to this small place we would never go ourselves, at all.',
      day: 3,
      balloon: true,
    );

    for (final type in SkSceneType.values) {
      testWidgets('${type.name}: no free-standing word outside x 0.12–0.88', (
        tester,
      ) async {
        await tester.runAsync(() async {
          final images = SkTestImages();
          await images.load(photos);
          final s = spec(type);
          for (final f in [0.3, 0.6, 0.95]) {
            SkText.debugDrawn = [];
            skFrame(images, s, s.dur * f).dispose();
            for (final (text, r) in SkText.debugDrawn!) {
              expect(
                r.left,
                greaterThanOrEqualTo(SkText.safeLeft * SkFrame.width - 0.5),
                reason: '${type.name} at $f: "$text" from ${r.left}',
              );
              expect(
                r.right,
                lessThanOrEqualTo(SkText.safeRight * SkFrame.width + 0.5),
                reason: '${type.name} at $f: "$text" to ${r.right}',
              );
            }
          }
          SkText.debugDrawn = null;
          images.dispose();
        });
      });
    }

    testWidgets('a scene note line wraps to at most two lines', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final images = SkTestImages();
        await images.load(photos);
        final s = spec(SkSceneType.day);
        SkText.debugDrawn = [];
        skFrame(images, s, s.dur * 0.95).dispose();
        final rows = SkText.debugDrawn!
            .where((e) => s.line!.contains(e.$1))
            .toList();
        expect(rows.length, inInclusiveRange(1, 2));
        expect(rows.map((e) => e.$1).join(' '), s.line);
        SkText.debugDrawn = null;
        images.dispose();
      });
    });
  });

  group('note page drips', () {
    test('a 3-line note: drips run only below the last line, never '
        'across a later line', () {
      const spec = SkSceneSpec(
        type: SkSceneType.note,
        start: 0,
        dur: 12 * SkFrame.beat,
        note: 'Long lunches, cold drinks and nowhere to be.',
      );
      final lines = SkNoteScene.layout(spec);
      expect(lines.length, 3);
      var any = false;
      for (var u = 0.0; u <= spec.dur; u += 0.05) {
        for (final (i, top, bottom) in SkNoteScene.dripSpans(spec, u)) {
          any = true;
          expect(i, lines.length - 1, reason: 'a drip under line ${i + 1}');
          for (final l in lines.where((l) => l.i > i && u > l.t0)) {
            final capTop = SkNoteScene.baselineOf(lines, l, u) - 40;
            expect(bottom, lessThan(capTop));
          }
          expect(top, greaterThan(SkNoteScene.baselineOf(lines, lines[i], u)));
        }
      }
      expect(any, isTrue, reason: 'the last line drips');
    });
  });

  group('content', () {
    Map<String, dynamic> content() => {
      'sunkissed': {
        'sk_version': 1,
        'bpm': 86,
        'title': 'Arabic retreat',
        'dates': '11 – 18 APR 2026',
        'note': {'note_id': 'n1', 'text': 'First page.'},
        'scenes': [
          {
            'type': 'day',
            'beats': 7,
            'photo_ids': ['a'],
            'line': {'note_id': 'n3', 'text': 'Never seen a place like that.'},
          },
          {
            'type': 'note',
            'beats': 8,
            'photo_ids': ['a'],
            'carry_in': 'a',
            'note': {'note_id': 'n1', 'text': 'First page.'},
          },
          {
            'type': 'note',
            'beats': 8,
            'photo_ids': const <String>[],
            'note': {'note_id': 'n2', 'text': 'Second page.'},
          },
          {'type': 'note', 'beats': 8},
        ],
        'photos': {
          'a': {'caption': null, 'place': 'Muscat', 'hour': 10},
        },
        'checks': [
          {'rule': 'no scene type twice in a row', 'ok': true},
          {'rule': 'at least 70 % shown', 'ok': false, 'note': '40 / 62'},
        ],
        'features': {'note': 'two note lines fit: two note pages'},
      },
    };

    test('each note page plays its own line; a photo scene its note '
        'line; checks and features read', () {
      final film = parseWrapUpSunkissed(content())!;
      expect(film.bpm, 86);
      expect(film.scenes[0].line, 'Never seen a place like that.');
      expect(film.checks, [
        '✓ no scene type twice in a row',
        '✗ at least 70 % shown · 40 / 62',
      ]);
      expect(film.features['note'], startsWith('two note lines'));
      final plan = skPlanFromWrapUp(film, available: {'a'});
      expect(plan.scenes[0].line, 'Never seen a place like that.');
      expect(plan.scenes[1].note, 'First page.');
      expect(plan.scenes[2].note, 'Second page.');
      // Content before #557: a note page without its own line plays the
      // film's one note.
      expect(plan.scenes[3].note, 'First page.');
      // 86 bpm: a beat is 60 / 86 s.
      expect(plan.scenes[0].dur, closeTo(7 * 60 / 86, 1e-9));
    });
  });
}
