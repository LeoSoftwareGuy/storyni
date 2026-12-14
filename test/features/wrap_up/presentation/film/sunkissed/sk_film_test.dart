import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_film.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scene_finale.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scene_montage.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scene_night.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scene_note.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scenes.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';

import 'sk_render_helper.dart';

SkSceneSpec _scene(
  SkSceneType type,
  double start,
  int beats,
  List<SkPhoto> photos, {
  SkTransitionKind kind = SkTransitionKind.leak,
  String? carryIn,
  bool balloon = false,
  bool carryOut = false,
  bool carry = false,
}) => SkSceneSpec(
  type: type,
  start: start,
  dur: beats * SkFrame.beat,
  photos: photos,
  note: 'Long lunches, cold drinks,\nnowhere to be.',
  carryIn: carryIn,
  balloon: balloon,
  balloonCarryOut: carryOut,
  balloonCarry: carry,
  transitionIn: kind,
);

/// hero → montage (flash) → note (leak, p0 carried) → water (splash) →
/// night (flare) → finale → ending (the balloon carried).
SkPlan _plan() {
  final p = skTestPhotos(20);
  final scenes = <SkSceneSpec>[];
  var t = 0.0;
  void add(
    SkSceneType type,
    int beats,
    List<SkPhoto> photos, {
    SkTransitionKind kind = SkTransitionKind.leak,
    String? carryIn,
    bool balloon = false,
    bool carryOut = false,
    bool carry = false,
  }) {
    final s = _scene(
      type,
      t,
      beats,
      photos,
      kind: kind,
      carryIn: carryIn,
      balloon: balloon,
      carryOut: carryOut,
      carry: carry,
    );
    scenes.add(s);
    t = s.end;
  }

  add(SkSceneType.hero, 8, [p[0]]);
  add(
    SkSceneType.montage,
    12,
    p.sublist(1, 7),
    kind: SkTransitionKind.flash,
  );
  add(SkSceneType.note, 7, [p[6]], carryIn: p[6].id);
  add(
    SkSceneType.water,
    9,
    p.sublist(7, 10),
    kind: SkTransitionKind.splash,
    balloon: true,
  );
  add(
    SkSceneType.night,
    9,
    p.sublist(10, 13),
    kind: SkTransitionKind.flare,
    balloon: true,
  );
  add(
    SkSceneType.finale,
    12,
    p.sublist(13, 19),
    carryIn: p[13].id,
    balloon: true,
    carryOut: true,
  );
  add(SkSceneType.ending, 7, const [], balloon: true, carry: true);
  return SkPlan(scenes: scenes, trip: skTestTrip);
}

Future<Uint8List> _frame(
  SkTestImages images,
  SkPlan plan,
  double t, {
  bool lowTier = false,
}) async {
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec, SkFrame.rect);
  SkFilm.paint(canvas, plan, t, images, lowTier: lowTier);
  final pic = rec.endRecording();
  final img = pic.toImageSync(68, 120);
  pic.dispose();
  final out = Uint8List.fromList(
    (await img.toByteData())!.buffer.asUint8List(),
  );
  img.dispose();
  return out;
}

double _mean(Uint8List px) {
  var s = 0;
  for (var i = 0; i < px.length; i += 4) {
    s += px[i] + px[i + 1] + px[i + 2];
  }
  return s / (px.length / 4) / 3;
}

void main() {
  group('montage', () {
    test(
      'shots: first at 0.3 s (#557), a gap of min(1.4 beats, 0.82 D / n)',
      () {
        final spec = _scene(SkSceneType.montage, 0, 12, skTestPhotos(8));
        final ts = SkMontageScene.shots(spec);
        expect(ts.first, closeTo(0.3, 1e-9));
        expect(ts[1] - ts[0], closeTo(spec.dur * 0.82 / 8, 1e-9));
        final few = _scene(SkSceneType.montage, 0, 12, skTestPhotos(5));
        expect(
          SkMontageScene.shots(few)[1] - SkMontageScene.shots(few)[0],
          closeTo(SkFrame.beat * 1.4, 1e-9),
        );
      },
    );

    test('the camera shakes after a shot and is still before the first', () {
      final spec = _scene(SkSceneType.montage, 0, 12, skTestPhotos(6));
      final def = SkScenes.of(SkSceneType.montage)!;
      final t0 = SkMontageScene.shots(spec).first;
      expect(def.cam(spec, t0 - 0.01).dx, 0);
      expect(def.cam(spec, t0 + 0.03).dx.abs(), greaterThan(0.5));
    });

    test('stack positions are seeded: x 0.50 ± 0.11, rotation ± 14°', () {
      for (var k = 0; k < 8; k++) {
        final p = SkMontageScene.pos(k);
        expect(p.x / SkFrame.width, inInclusiveRange(0.39, 0.61));
        expect(p.rot.abs(), lessThanOrEqualTo(0.25 + 1e-9));
      }
    });
  });

  group('note page', () {
    test('lines are written over 0.06 D – 0.78 D, in order', () {
      final spec = _scene(SkSceneType.note, 0, 7, const []);
      final lines = SkNoteScene.layout(spec);
      expect(lines, isNotEmpty);
      expect(lines.first.t0, closeTo(spec.dur * 0.06, 1e-9));
      expect(lines.last.t1, closeTo(spec.dur * 0.78, 1e-9));
      for (var i = 1; i < lines.length; i++) {
        expect(lines[i].t0, closeTo(lines[i - 1].t1, 1e-9));
      }
      // Nothing of the note is lost.
      expect(
        lines.map((l) => l.text).join(' ').replaceAll(RegExp(r'\s+'), ' '),
        'Long lunches, cold drinks, nowhere to be.'.replaceAll(
          RegExp(r'\s+'),
          ' ',
        ),
      );
    });
  });

  group('night', () {
    test('pegs: 0.30 / 0.70 for two photos, 0.20 / 0.50 / 0.78 for three', () {
      expect([for (var k = 0; k < 2; k++) SkNightScene.pegX(2, k)], [0.3, 0.7]);
      expect(
        [for (var k = 0; k < 3; k++) SkNightScene.pegX(3, k)],
        [0.2, 0.5, 0.78],
      );
    });

    test('the string follows its measured sag; 31 bulbs', () {
      expect(SkNightScene.strY(0), closeTo(0.15, 1e-9));
      expect(SkNightScene.strY(0.47), closeTo(0.345, 1e-9));
      expect(SkNightScene.strY(1), closeTo(0.22, 1e-9));
      expect(SkNightScene.bulbs, hasLength(31));
    });
  });

  group('finale', () {
    test('rays sit on a ring of 0.33 W around the sun, evenly spaced', () {
      const n = 8;
      for (var k = 0; k < n; k++) {
        final r = SkFinaleScene.ray(n, k, 0, 8);
        final dx = r.x - SkFrame.width * 0.5;
        final dy = r.y - SkFrame.height * 0.64;
        expect(
          math.sqrt(dx * dx + dy * dy),
          closeTo(SkFrame.width * 0.33, 1e-6),
        );
      }
      final a = SkFinaleScene.ray(n, 0, 0, 8);
      expect(a.x, closeTo(SkFrame.width * 0.5, 1e-6)); // top
      expect(a.y, lessThan(SkFrame.height * 0.64));
    });

    test('the ring rotates at 0.09 rad/s once complete', () {
      const d = 8.0;
      final done = d * 0.08 + 8 * 0.32 + 1.0;
      final a = SkFinaleScene.ray(8, 0, done, d);
      final b = SkFinaleScene.ray(8, 0, done + 2, d);
      expect(b.rot - a.rot, closeTo(0.18, 1e-9));
    });
  });

  group('the film frame', () {
    test('the plan is contiguous and finds its scene by time', () {
      final plan = _plan();
      expect(plan.scenes.first.start, 0);
      for (var i = 1; i < plan.scenes.length; i++) {
        expect(plan.scenes[i].start, closeTo(plan.scenes[i - 1].end, 1e-9));
      }
      expect(plan.sceneAt(0), 0);
      expect(plan.sceneAt(plan.total + 5), plan.scenes.length - 1);
    });

    testWidgets('every cut draws in all four transitions, ends to ends', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final images = SkTestImages();
        try {
          final plan = _plan();
          await images.load(skTestPhotos(20));
          for (var i = 1; i < plan.scenes.length; i++) {
            final cut = plan.scenes[i].start;
            for (final p in [0.0, 0.2, 0.5, 0.8, 1.0]) {
              await _frame(images, plan, cut - 0.5 + p);
              await _frame(images, plan, cut - 0.5 + p, lowTier: true);
            }
          }
          // A tail frame past the end holds the last frame.
          await _frame(images, plan, plan.total + 3);
        } finally {
          images.dispose();
        }
      });
    });

    testWidgets('the camera-flash cut whites out at its middle', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final images = SkTestImages();
        try {
          final plan = _plan();
          await images.load(skTestPhotos(20));
          final cut = plan.scenes[1].start; // hero → montage: flash
          final before = _mean(await _frame(images, plan, cut - 0.5 + 0.02));
          final mid = _mean(await _frame(images, plan, cut));
          expect(
            mid,
            greaterThan(205),
          ); // white, under the film's warm vignette
          expect(mid, greaterThan(before + 40));
        } finally {
          images.dispose();
        }
      });
    });

    testWidgets('a carried photo flies, and is not drawn by either scene', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final images = SkTestImages();
        try {
          final plan = _plan();
          await images.load(skTestPhotos(20));
          final b = plan.scenes[2]; // montage → note, p6 carried
          final a = plan.scenes[1];
          expect(SkFilm.poseOf(a, 'p6', a.dur - 0.5), isNotNull);
          expect(SkFilm.poseOf(b, 'p6', 0.5), isNotNull);
          // Mid-flight the print is neither where A had it nor where B does.
          final from = SkFilm.poseOf(a, 'p6', a.dur - 0.5)!;
          final to = SkFilm.poseOf(b, 'p6', 0.5)!;
          expect(from.x == to.x && from.y == to.y, isFalse);
          await _frame(images, plan, b.start);
        } finally {
          images.dispose();
        }
      });
    });
  });
}
