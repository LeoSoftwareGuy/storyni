import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/data/models/wrap_up_sunkissed_model.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_print.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sunkissed_story.dart';

import 'sk_examples.dart';

void main() {
  group('parseWrapUpSunkissed', () {
    test('reads the server cut', () {
      final film = SkExample.named('n12').film;
      expect(film.bpm, 86);
      expect(film.scenes.first.type, 'opening');
      expect(film.scenes.last.type, 'ending');
      expect(film.scenes.last.balloonCarry, isTrue);
      expect(film.quests, hasLength(3));
      expect(film.note, isNotNull);
      expect(film.dates, '11 – 13 JUL 2026');
    });

    test('null without the version, a title or a scene', () {
      final c = Map<String, dynamic>.of(SkExample.named('n12').content);
      expect(parseWrapUpSunkissed({}), isNull);
      expect(
        parseWrapUpSunkissed({
          'sunkissed': {...c, 'sk_version': 2},
        }),
        isNull,
      );
      expect(
        parseWrapUpSunkissed({
          'sunkissed': {...c, 'title': ' '},
        }),
        isNull,
      );
      expect(
        parseWrapUpSunkissed({
          'sunkissed': {...c, 'scenes': []},
        }),
        isNull,
      );
    });

    test('a scene of an unknown type or without beats is dropped', () {
      final c = Map<String, dynamic>.of(SkExample.named('n12').content);
      final scenes = (c['scenes'] as List).cast<Map<String, dynamic>>();
      final film = parseWrapUpSunkissed({
        'sunkissed': {
          ...c,
          'scenes': [
            ...scenes,
            {'type': 'confetti', 'beats': 8},
            {'type': 'hero', 'beats': 0},
          ],
        },
      })!;
      expect(film.scenes, hasLength(scenes.length));
    });
  });

  group('skPlanFromWrapUp', () {
    test('the scenes are the server\'s, contiguous, on the 0.6 s beat', () {
      final ex = SkExample.named('n18');
      final plan = ex.plan;
      expect(plan.scenes, hasLength(ex.film.scenes.length));
      var t = 0.0;
      for (var i = 0; i < plan.scenes.length; i++) {
        final s = plan.scenes[i];
        expect(s.start, closeTo(t, 1e-9));
        expect(s.dur, closeTo(ex.film.scenes[i].beats * SkFrame.beat, 1e-9));
        t = s.end;
      }
      expect(plan.total, closeTo(ex.film.seconds!, 1e-6));
      expect(plan.trip.title, 'Sunny trip');
      expect(plan.trip.dates, '11 – 13 JUL 2026');
    });

    test('words: quests on the quest list, the note on the note page', () {
      final plan = SkExample.named('n12').plan;
      final quest = plan.scenes.firstWhere((s) => s.type == SkSceneType.quest);
      final note = plan.scenes.firstWhere((s) => s.type == SkSceneType.note);
      expect(quest.questItems, ['Quest 0', 'Quest 1', 'Quest 2']);
      expect(note.note, isNotEmpty);
      expect(
        plan.scenes
            .where((s) => s.type != SkSceneType.note)
            .every(
              (s) => s.note.isEmpty,
            ),
        isTrue,
      );
    });

    test('the finale leaves its balloon to the ending; the cut maps', () {
      final plan = SkExample.named('n18').plan;
      final finale = plan.scenes.firstWhere(
        (s) => s.type == SkSceneType.finale,
      );
      final ending = plan.scenes.last;
      expect(finale.balloonCarryOut, isTrue);
      expect(ending.balloonCarry, isTrue);
      final montage = plan.scenes.firstWhere(
        (s) => s.type == SkSceneType.montage,
      );
      expect(montage.transitionIn, SkTransitionKind.flash);
    });

    test(
      'a photo the app does not have is left out; a lost carry is cleared',
      () {
        final ex = SkExample.named('n12');
        final carried = ex.film.scenes.firstWhere((s) => s.carryIn != null);
        final gone = carried.carryIn!;
        final plan = skPlanFromWrapUp(
          ex.film,
          available: ex.photoIds.where((id) => id != gone).toSet(),
        );
        expect(
          plan.scenes.expand((s) => s.photos).any((p) => p.id == gone),
          isFalse,
        );
        expect(plan.scenes.any((s) => s.carryIn == gone), isFalse);
        // No scene is dropped: the timeline is the server's.
        expect(plan.scenes, hasLength(ex.film.scenes.length));
      },
    );

    test('a photo\'s caption is the user\'s, else its place', () {
      final ex = SkExample.named('n30');
      final plan = ex.plan;
      final p = plan.scenes.expand((s) => s.photos).first;
      final src = ex.film.photos[p.id]!;
      expect(p.caption, src.caption ?? src.place);
      expect(p.orientation, SkOrientation.landscape);
    });

    test('a day page opens its chapter; a print takes its chosen caption '
        '(#559)', () {
      final c = Map<String, dynamic>.of(SkExample.named('n12').content);
      final scenes = [
        for (final s in c['scenes'] as List)
          Map<String, dynamic>.of(s as Map<String, dynamic>),
      ];
      final day = scenes.indexWhere((s) => s['type'] == 'day');
      final hero = scenes.indexWhere(
        (s) => s['type'] == 'hero' || s['type'] == 'pair',
      );
      final heroPhoto = (scenes[hero]['photo_ids'] as List).first as String;
      scenes[day] = {
        ...scenes[day],
        'days': [4, 6],
        'title': {
          'text': 'Waterfall inside',
          'note_id': 'n1',
          'by': 'director',
        },
        'lines': [
          {'text': 'It\'s not crowded amazing.', 'note_id': 'n2', 'by': 'code'},
          {'text': ' ', 'note_id': 'n3'},
        ],
      };
      scenes[hero] = {
        ...scenes[hero],
        'captions': {
          heroPhoto: {
            'text': 'Habibi in da house',
            'note_id': 'n4',
            'by': 'director',
          },
        },
      };
      final film = parseWrapUpSunkissed({
        'sunkissed': {...c, 'scenes': scenes, 'language': 'ru'},
      })!;
      expect(film.scenes[day].title, 'Waterfall inside');
      expect(film.scenes[day].titleFromNote, isTrue);
      expect(film.scenes[day].lines, ['It\'s not crowded amazing.']);
      // Who picked each word, for the Plan inspector.
      expect(film.scenes[day].wordsBy, {'title': 'director', 'line0': 'code'});
      expect(film.scenes[hero].wordsBy['cap:$heroPhoto'], 'director');
      final plan = skPlanFromWrapUp(
        film,
        available: {...film.photos.keys},
      );
      expect(plan.scenes[day].label, 'Дни 4–6');
      expect(plan.scenes[day].opens, isTrue);
      expect(
        plan.scenes[hero].photos.firstWhere((p) => p.id == heroPhoto).caption,
        'Habibi in da house',
      );
      // Content before #559: no opener, the page as before.
      final old = skPlanFromWrapUp(
        SkExample.named('n12').film,
        available: {...film.photos.keys},
      );
      expect(old.scenes.where((s) => s.opens), isEmpty);
    });

    test('equal plans are equal (the state compares them)', () {
      expect(SkExample.named('n12').plan, SkExample.named('n12').plan);
      expect(SkExample.named('n12').plan, isNot(SkExample.named('n18').plan));
    });
  });
}
