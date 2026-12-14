import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_camera.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_math.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scene_day.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scene_rack.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scenes.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';

import 'sk_render_helper.dart';

const _scenes = [
  SkSceneType.opening,
  SkSceneType.quest,
  SkSceneType.day,
  SkSceneType.route,
  SkSceneType.hero,
  SkSceneType.pair,
  SkSceneType.rack,
  SkSceneType.montage,
  SkSceneType.note,
  SkSceneType.water,
  SkSceneType.night,
  SkSceneType.finale,
  SkSceneType.ending,
];

SkSceneSpec _spec(SkSceneType type, int photos, {int beats = 0}) => SkSceneSpec(
  type: type,
  start: 20,
  dur: (beats == 0 ? type.typicalBeats : beats) * SkFrame.beat,
  photos: skTestPhotos(photos),
  day: 3,
  questItems: const [
    'Climb the Torre del Mangia',
    'Swim at Bagno Vignoni',
    'Pici in Pienza',
    'Sunset over Val d’Orcia',
    'Gelato in every town',
    'Train to Lucca',
  ],
  note: 'Long lunches, cold drinks,\nnowhere to be.',
  balloon: true,
);

Future<Uint8List> _rgba(ui.Image image) async =>
    (await image.toByteData())!.buffer.asUint8List();

void main() {
  test('every scene type is registered', () {
    for (final t in SkSceneType.values) {
      expect(SkScenes.has(t), isTrue, reason: '$t');
    }
  });

  test('the scene table matches the spec (§2)', () {
    expect(
      [for (final t in _scenes) (t.minBeats, t.typicalBeats, t.maxBeats)],
      [
        (7, 8, 10),
        (6, 7, 10),
        (6, 7, 9),
        (8, 10, 12),
        (7, 8, 10),
        (7, 8, 10),
        (10, 13, 14),
        (9, 12, 14),
        (6, 7, 12),
        (8, 9, 11),
        (8, 9, 11),
        (11, 12, 14),
        (6, 7, 8),
      ],
    );
    expect(
      [for (final t in _scenes) (t.minPhotos, t.maxPhotos)],
      [
        (1, 1),
        (0, 1),
        (1, 3),
        (2, 4),
        (1, 1),
        (2, 3),
        (4, 6),
        (5, 8),
        (0, 1),
        (2, 4),
        (2, 3),
        (6, 12),
        (0, 0),
      ],
    );
  });

  group('cameras', () {
    test('never show a plate edge, at any moment of any scene', () {
      for (final type in _scenes) {
        final spec = _spec(type, type.maxPhotos.clamp(1, 6));
        for (var i = 0; i <= 40; i++) {
          final c = SkScenes.of(type)!.cam(spec, spec.dur * i / 40);
          final m = 0.5 / c.s;
          expect(c.s, greaterThanOrEqualTo(1), reason: '$type');
          expect(c.cx, inInclusiveRange(m - 1e-9, 1 - m + 1e-9));
          expect(c.cy, inInclusiveRange(m - 1e-9, 1 - m + 1e-9));
        }
      }
    });

    test('opening: from the lemon at 1.60 to the centre at about 1.04', () {
      final spec = _spec(SkSceneType.opening, 1);
      final cam = SkScenes.of(SkSceneType.opening)!;
      expect(cam.cam(spec, 0).s, closeTo(1.6, 1e-9));
      final half = cam.cam(spec, spec.dur * 0.5);
      expect(half.s, closeTo(1.04 + 0.5 * 0.09, 1e-9));
      expect(half.cx, closeTo(0.5, 0.02));
    });

    test('hero pushes linearly 1.02 → 1.22, never stopping', () {
      final spec = _spec(SkSceneType.hero, 1);
      final def = SkScenes.of(SkSceneType.hero)!;
      expect(def.cam(spec, 0).s, closeTo(1.02, 1e-9));
      expect(def.cam(spec, spec.dur).s, closeTo(1.22, 1e-9));
      final a = def.cam(spec, 1).s;
      final b = def.cam(spec, 2).s;
      final c = def.cam(spec, 3).s;
      expect(b - a, closeTo(c - b, 1e-9));
    });
  });

  group('geometry (spec §2)', () {
    test('day page prints: 1 → (0.50, 0.53); 2 and 3 as listed', () {
      expect(SkDayScene.pos(1, 0), (0.5, 0.53));
      expect(SkDayScene.pos(2, 1), (0.66, 0.62));
      expect(SkDayScene.pos(3, 2), (0.77, 0.67));
      expect(SkDayScene.printWidth(1), SkFrame.width * 0.44);
      expect(SkDayScene.printWidth(3), SkFrame.width * 0.34);
    });

    test('the sky grade follows the mean hour', () {
      expect(SkGrade.ofHours([7, 8]), SkGrade.sunrise);
      expect(SkGrade.ofHours([12, 14]), SkGrade.noon);
      expect(SkGrade.ofHours([17, 18]), SkGrade.golden);
      expect(SkGrade.ofHours([20, 21]), SkGrade.dusk);
      expect(SkGrade.ofHours(const []), SkGrade.noon);
    });

    test('route stops: 2 → zig-zag, 4 → a Z', () {
      expect(SkRouteScene.pos(2, 1), (0.68, 0.66));
      expect(SkRouteScene.pos(4, 3), (0.72, 0.74));
    });

    test('the plane arrives at each stop in turn', () {
      final spec = _spec(SkSceneType.route, 3);
      expect(SkRouteScene.arrival(spec, 0), closeTo(spec.dur * 0.12, 1e-9));
      expect(
        SkRouteScene.arrival(spec, 2),
        closeTo(spec.dur * 0.12 + spec.dur * 0.68, 1e-9),
      );
    });

    test('rack fan: spread min(0.9, 0.22·(n − 1)), centred', () {
      final f4 = [for (var k = 0; k < 4; k++) SkRackScene.fan(4, k)];
      expect(f4.first.rot, closeTo(-0.33, 1e-9));
      expect(f4.last.rot, closeTo(0.33, 1e-9));
      final f6 = [for (var k = 0; k < 6; k++) SkRackScene.fan(6, k)];
      expect(f6.last.rot - f6.first.rot, closeTo(0.9, 1e-9));
      // Photos take rows 3, 1, 5, 2, 6, 4 of 8 slots.
      expect(SkRackScene.rows, [3, 1, 5, 2, 6, 4]);
      expect(SkRackScene.rowY(3), closeTo(0.14 + 3 * 0.0955, 1e-9));
    });

    test('a carried photo has a slot to leave from and arrive at', () {
      for (final type in _scenes) {
        final def = SkScenes.of(type)!;
        final spec = _spec(type, type.maxPhotos.clamp(1, 6));
        if (type == SkSceneType.quest || type == SkSceneType.ending) continue;
        final s = def.slot(spec, spec.dur - 0.5, 0);
        expect(s, isNotNull, reason: '$type');
        expect(s!.w, greaterThan(0));
      }
    });
  });

  testWidgets('every scene draws with real plates, at both ends of its range', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final images = SkTestImages();
      try {
        await images.load(skTestPhotos(8));
        for (final type in _scenes) {
          for (final n in {type.minPhotos, type.maxPhotos}) {
            for (final beats in {type.minBeats, type.maxBeats}) {
              final spec = _spec(type, n, beats: beats);
              for (final f in [0.0, 0.1, 0.35, 0.6, 0.9, 1.0]) {
                skFrame(images, spec, spec.dur * f).dispose();
              }
            }
          }
        }
      } finally {
        images.dispose();
      }
    });
  });

  testWidgets('a carried photo is not drawn by the scene that hides it', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final images = SkTestImages();
      try {
        await images.load(skTestPhotos(3));
        final spec = _spec(SkSceneType.hero, 1);
        final shown = skFrame(images, spec, spec.dur * 0.6);
        final hidden = skFrame(images, spec, spec.dur * 0.6, hide: 'p0');
        final a = await _rgba(shown);
        final b = await _rgba(hidden);
        var diff = 0;
        for (var i = 0; i < a.length; i++) {
          if ((a[i] - b[i]).abs() > 24) diff++;
        }
        expect(diff, greaterThan(a.length ~/ 400));
        shown.dispose();
        hidden.dispose();
      } finally {
        images.dispose();
      }
    });
  });

  testWidgets(
    'something always moves: no still stretch beyond 1.5 s in any scene',
    (tester) async {
      // The #549 method: a pixel moved when its red changed by more than 16
      // over 0.1 s; a frame is still when under 0.5 % moved.
      await tester.runAsync(() async {
        final images = SkTestImages();
        try {
          await images.load(skTestPhotos(8));
          for (final type in _scenes) {
            // The fogged note page is low-contrast by design, so this coarse
            // red-channel meter under-reads it; the spec's own meter below
            // covers it.
            if (type == SkSceneType.note) continue;
            for (final n in {type.minPhotos, type.maxPhotos}) {
              final spec = _spec(type, n);
              var stillSince = -1.0;
              var longest = 0.0;
              for (var u = 0.0; u < spec.dur - 0.1; u += 0.25) {
                final x = skFrame(images, spec, u);
                final y = skFrame(images, spec, u + 0.1);
                final a = await _rgba(x);
                final b = await _rgba(y);
                x.dispose();
                y.dispose();
                var moved = 0;
                for (var i = 0; i < a.length; i += 4) {
                  if ((a[i] - b[i]).abs() > 16) moved++;
                }
                if (moved / (a.length / 4) < 0.005) {
                  stillSince = stillSince < 0 ? u : stillSince;
                  longest = math.max(longest, u - stillSince + 0.25);
                } else {
                  stillSince = -1;
                }
              }
              expect(longest, lessThanOrEqualTo(1.5), reason: '$type × $n');
            }
          }
        } finally {
          images.dispose();
        }
      });
    },
  );

  testWidgets(
    'the spec meter: no still stretch beyond 1.5 s in any of the 13 scenes',
    (tester) async {
      // SUNKISSED.md §4: 68 × 120 frames at 30 fps; a pixel moved when its
      // RGB sum changed by more than 10; a frame is still under 1 % moved.
      await tester.runAsync(() async {
        final images = SkTestImages();
        try {
          await images.load(skTestPhotos(8));
          for (final type in _scenes) {
            for (final n in {type.minPhotos, type.maxPhotos}) {
              final spec = _spec(type, n);
              Uint8List? prev;
              var still = 0.0;
              var longest = 0.0;
              for (var u = 0.0; u < spec.dur; u += 1 / 30) {
                final img = skFrame(images, spec, u, width: 68);
                final a = Uint8List.fromList(await _rgba(img));
                img.dispose();
                if (prev != null) {
                  var moved = 0;
                  for (var i = 0; i < a.length; i += 4) {
                    final d =
                        (a[i] - prev[i]).abs() +
                        (a[i + 1] - prev[i + 1]).abs() +
                        (a[i + 2] - prev[i + 2]).abs();
                    if (d > 10) moved++;
                  }
                  if (moved / (a.length / 4) < 0.01) {
                    still += 1 / 30;
                    longest = math.max(longest, still);
                  } else {
                    still = 0;
                  }
                }
                prev = a;
              }
              expect(longest, lessThanOrEqualTo(1.5), reason: '$type × $n');
            }
          }
        } finally {
          images.dispose();
        }
      });
    },
  );

  test('a frame is a pure function of film time', () {
    // Same inputs, same camera (no hidden state).
    final spec = _spec(SkSceneType.opening, 1);
    final def = SkScenes.of(SkSceneType.opening)!;
    SkCamera cam() => def.cam(spec, 1.7);
    expect(cam().s, cam().s);
    expect(skHash(5), skHash(5));
  });
}
