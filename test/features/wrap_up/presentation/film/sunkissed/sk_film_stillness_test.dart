import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_film.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scenes.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';

import 'sk_examples.dart';
import 'sk_render_helper.dart';

Future<Uint8List> _frame(
  SkTestImages images,
  SkPlan plan,
  double t, {
  int width = 68,
  bool reduced = false,
}) async {
  final k = width / SkFrame.width;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)..scale(k);
  canvas.clipRect(SkFrame.rect);
  SkFilm.paint(canvas, plan, t, images, reduced: reduced);
  final pic = rec.endRecording();
  final img = pic.toImageSync(width, (width * 960 / 540).round());
  pic.dispose();
  final out = Uint8List.fromList(
    (await img.toByteData())!.buffer.asUint8List(),
  );
  img.dispose();
  return out;
}

List<SkPhoto> _photos(SkPlan plan) => {
  for (final s in plan.scenes)
    for (final p in s.photos) p.id: p,
}.values.toList();

double _mean(Uint8List px) {
  var s = 0;
  for (var i = 0; i < px.length; i += 4) {
    s += px[i] + px[i + 1] + px[i + 2];
  }
  return s / (px.length / 4) / 3;
}

void main() {
  group('the four reference films never stand still (#549)', () {
    for (final name in ['n5', 'n12', 'n18', 'n30']) {
      testWidgets(
        '$name: the #549 meter and the spec meter, cuts and carries included',
        (tester) async {
          await tester.runAsync(() async {
            final ex = SkExample.named(name);
            final plan = ex.plan;
            final images = SkTestImages();
            try {
              await images.load(_photos(plan));

              // The #549 method: a pixel moved when its red changed by more
              // than 16 over 0.1 s; a frame is still under 0.5 % moved.
              var stillSince = -1.0;
              var longest = 0.0;
              for (var t = 0.0; t < plan.total - 0.1; t += 0.25) {
                final a = await _frame(images, plan, t);
                final b = await _frame(images, plan, t + 0.1);
                var moved = 0;
                for (var i = 0; i < a.length; i += 4) {
                  if ((a[i] - b[i]).abs() > 16) moved++;
                }
                if (moved / (a.length / 4) < 0.005) {
                  stillSince = stillSince < 0 ? t : stillSince;
                  longest = math.max(longest, t - stillSince + 0.25);
                } else {
                  stillSince = -1;
                }
              }
              expect(longest, lessThanOrEqualTo(1.5), reason: '$name #549');

              // The spec meter: 68 × 120 at 30 fps, RGB sum change over 10,
              // still under 1 % moved.
              Uint8List? prev;
              var still = 0.0;
              var worst = 0.0;
              for (var t = 0.0; t < plan.total - 1e-3; t += 1 / 30) {
                final a = await _frame(images, plan, t);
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
                    worst = math.max(worst, still);
                  } else {
                    still = 0;
                  }
                }
                prev = a;
              }
              expect(worst, lessThanOrEqualTo(1.5), reason: '$name spec');
            } finally {
              images.dispose();
            }
          });
        },
        timeout: const Timeout(Duration(minutes: 8)),
      );
    }
  });

  group('Reduce Motion', () {
    test('the cameras are held at their first frame', () {
      for (final type in SkSceneType.values) {
        final def = SkScenes.of(type);
        if (def == null) continue;
        final spec = SkSceneSpec(
          type: type,
          start: 0,
          dur: 9 * SkFrame.beat,
        ).asStill();
        final first = def.cam(spec, 0);
        for (final u in [1.0, 2.5, spec.dur]) {
          final c = def.cam(spec, u);
          expect(
            [c.s, c.cx, c.cy, c.dx, c.dy],
            [first.s, first.cx, first.cy, first.dx, first.dy],
            reason: '$type at $u',
          );
        }
      }
    });

    test('asStill keeps everything but the camera', () {
      final plan = SkExample.named('n12').plan;
      final still = plan.asStill();
      expect(still.total, plan.total);
      expect(still.scenes.every((s) => s.still), isTrue);
      expect(plan.scenes.every((s) => !s.still), isTrue);
      for (var i = 0; i < plan.scenes.length; i++) {
        expect(still.scenes[i].photos, plan.scenes[i].photos);
        expect(still.scenes[i].carryIn, plan.scenes[i].carryIn);
        expect(still.scenes[i].dur, plan.scenes[i].dur);
      }
    });

    testWidgets('a cut is a ½-beat crossfade: no flash, no flying photo', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final plan = SkExample.named('n18').plan;
        final images = SkTestImages();
        try {
          await images.load(_photos(plan));
          final montage = plan.scenes.firstWhere(
            (s) => s.type == SkSceneType.montage,
          );
          // Normal: the flash whites the frame out at the cut.
          final flash = _mean(await _frame(images, plan, montage.start));
          final calm = _mean(
            await _frame(images, plan.asStill(), montage.start, reduced: true),
          );
          expect(flash, greaterThan(205));
          expect(calm, lessThan(205));
          // The window is ½ a beat: 0.2 s from the cut is outside it, so the
          // frame is the scene alone (no transition, no flight).
          final out = await _frame(
            images,
            plan.asStill(),
            montage.start + 0.2,
            reduced: true,
          );
          expect(_mean(out), lessThan(205));
        } finally {
          images.dispose();
        }
      });
    });
  });
}
