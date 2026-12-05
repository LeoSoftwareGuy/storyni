import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/domain/entities/wrap_up_field_notes.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_canvas.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/field_notes_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_examples.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_random.dart';
import 'package:traviato/features/wrap_up/presentation/film/field_notes/fn_timeline.dart';

void main() {
  group('seeded random (#494)', () {
    test('hash and rng match the engine', () {
      // Values from field-notes-engine.js under node.
      expect(fnHash('routehike'), 1037594001);
      expect(fnHash('ph-x'), 1970220288);
      expect(fnHash('Олени'), 3589865348);
      final g = fnRng('clhike-3');
      expect(g.next(), closeTo(0.13241422618739307, 1e-15));
      expect(g.next(), closeTo(0.509195550577715, 1e-15));
      expect(fnRng(77).next(), closeTo(0.4256013557314873, 1e-15));
    });
  });

  group('FnFit (#494)', () {
    test('the limits: min(75 s, 40 s + 0.9 s a photo), 46 s up to 20', () {
      expect(FnFit.limitFor(15), closeTo(53.5, 1e-9));
      expect(FnFit.limitFor(40), 75);
      expect(FnFit.floorFor(20), 46);
      expect(FnFit.floorFor(21), 0);
    });

    test("the examples play at the server's length (spec §9)", () {
      const seconds = {
        'fishing': 52.5,
        // #503: its hero's line was written hours from the photo — the
        // hero plays without it.
        'hike': 68.75,
        'roadtrip': 75,
        'one_day': 46.25,
        'quiet': 46.25,
      };
      for (final MapEntry(key: name, value: s) in seconds.entries) {
        final story = FnExamples.byName(name);
        final film = FieldNotesCanvas.filmFor(story);
        expect(film.story, story, reason: '$name is already fitted');
        expect(film.timeline.total, closeTo(s, 0.01), reason: name);
      }
    });

    test('the examples keep their scene mixes (spec §10)', () {
      List<String> kinds(String name) => [
        for (final s in FnExamples.byName(name).scenes) s.type.name,
      ];
      expect(kinds('hike'), [
        'opening',
        'plan',
        'daytrans',
        'chapter',
        'daytrans',
        'hero',
        'campfire',
        'daytrans',
        'chapter',
        'specimen',
        'daytrans',
        'hero',
        'note',
        'filmstrip',
        'finale',
        'closing',
      ]);
      expect(FnExamples.hike.variant, WrapUpFnVariant.route);
      expect(FnExamples.fishing.variant, WrapUpFnVariant.camp);
      expect(kinds('roadtrip'), contains('roll'));
      expect(kinds('quiet'), isNot(contains('note')));
      expect(kinds('quiet'), isNot(contains('plan')));
    });

    test('a faster track re-fits the film within its limits', () {
      for (final name in FnExamples.names) {
        final story = FnExamples.byName(name);
        for (final bpm in [72.0, 96.0, 128.0]) {
          final beat = FnBeat(bpm);
          final fitted = FnFit.toLimit(story, beat: beat);
          final photos = story.finalePhotos.length;
          final total = FnFit.measure(fitted, beat: beat);
          expect(
            total,
            lessThanOrEqualTo(FnFit.limitFor(photos) + 1e-6),
            reason: '$name @ $bpm',
          );
          expect(
            total,
            greaterThanOrEqualTo(FnFit.floorFor(photos) - 1e-6),
            reason: '$name @ $bpm',
          );
          final types = fitted.scenes.map((s) => s.type).toList();
          for (var i = 1; i < types.length; i++) {
            expect(types[i], isNot(types[i - 1]), reason: '$name @ $bpm');
          }
          // The note page, the ends and every day page stay.
          for (final keep in [
            WrapUpFnSceneType.opening,
            WrapUpFnSceneType.finale,
            WrapUpFnSceneType.closing,
            WrapUpFnSceneType.note,
            WrapUpFnSceneType.daytrans,
          ]) {
            expect(
              types.where((t) => t == keep).length,
              story.scenes.where((s) => s.type == keep).length,
              reason: '$name @ $bpm keeps every ${keep.name}',
            );
          }
        }
      }
    });

    test('a film over its limit drops its weakest optional scene first', () {
      final story = FnExamples.roadtrip;
      // Every scene four beats longer: far past 75 s.
      final long = story.withScenes([
        for (final s in story.scenes) s.copyWith(beats: s.beats + 4),
      ]);
      final fitted = FnFit.toLimit(long);
      expect(FnFit.measure(fitted), lessThanOrEqualTo(75 + 1e-6));
      expect(fitted.scenes.length, lessThan(long.scenes.length));
    });

    test("a hero's line counts like a caption (#500)", () {
      // #503: a hero's line belongs to its photo; fishing keeps one.
      final story = FnExamples.fishing;
      final lined = story.scenes.firstWhere(
        (s) =>
            (s.type == WrapUpFnSceneType.hero ||
                s.type == WrapUpFnSceneType.lake) &&
            s.line != null,
      );
      expect(lined.photos.first.caption, isNull);
      final bare = FnScene(
        type: WrapUpFnSceneType.lake,
        tod: lined.tod,
        beats: 1,
        photos: lined.photos,
      );
      final withLine = FnScene(
        type: WrapUpFnSceneType.lake,
        tod: lined.tod,
        beats: 1,
        photos: lined.photos,
        line: lined.line,
      );
      const beat = FnBeat(96);
      expect(
        FnFit.beatsOf(withLine, beat),
        greaterThan(FnFit.beatsOf(bare, beat)),
      );
      expect(
        FnFit.priorityOf(withLine),
        greaterThan(FnFit.priorityOf(bare)),
      );
    });

    test('a short film stretches its holds up to the floor', () {
      final story = FnExamples.quiet;
      final short = story.withScenes([
        for (final s in story.scenes)
          s.copyWith(beats: s.beats > 5 ? s.beats - 3 : s.beats),
      ]);
      expect(FnFit.measure(short), lessThan(46));
      expect(FnFit.measure(FnFit.toLimit(short)), greaterThanOrEqualTo(46));
    });
  });

  test('the timeline: scenes back to back, the crossfade under a beat', () {
    final t = FnTimeline.forStory(FnExamples.hike);
    for (var i = 1; i < t.scenes.length; i++) {
      expect(t.scenes[i].start, closeTo(t.scenes[i - 1].end, 1e-9));
    }
    expect(t.crossfade, closeTo(0.45, 1e-9));
    expect(
      FnTimeline.forStory(FnExamples.hike, beat: const FnBeat(160)).crossfade,
      closeTo(60 / 160 * 0.75, 1e-9),
    );
    expect(t.indexAt(0), 0);
    expect(t.indexAt(t.total - 0.01), t.scenes.length - 1);
  });

  test('the story keeps a photo-less day page, drops a photo-less board', () {
    final fn = FnExamples.hike;
    expect(
      fn.scenes.where((s) => s.photos.isEmpty).map((s) => s.type),
      everyElement(isIn([WrapUpFnSceneType.plan, WrapUpFnSceneType.daytrans])),
    );
    expect(fn.cover, isA<FnPhoto>());
  });
}
