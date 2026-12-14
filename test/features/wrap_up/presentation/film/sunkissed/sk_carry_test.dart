import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_film.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_images.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';

import 'sk_render_helper.dart';

/// [base] with photo [id] drawn as [alt] instead: what differs between a
/// frame drawn with each is where that photo is on screen.
class _Swap implements SkImageSource {
  _Swap(this.base, this.id, this.alt);

  final SkImageSource base;
  final String id;
  final ui.Image alt;

  @override
  ui.Image? photo(String i) => i == id ? alt : base.photo(i);

  @override
  ui.Image? plate(SkPlate p) => base.plate(p);

  @override
  ui.Image? cutout(SkCutout c) => base.cutout(c);

  @override
  ui.Image? sprite(SkSprite s) => base.sprite(s);
}

const _w = 135;
const _h = 240;

Future<Uint8List> _px(SkPlan plan, double t, SkImageSource images) async {
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)..scale(_w / SkFrame.width);
  SkFilm.paint(canvas, plan, t, images);
  final pic = rec.endRecording();
  final img = pic.toImageSync(_w, _h);
  pic.dispose();
  final out = Uint8List.fromList(
    (await img.toByteData())!.buffer.asUint8List(),
  );
  img.dispose();
  return out;
}

/// Where photo [id] shows at film time [t]: its pixels (count) and their
/// centre, in frame units.
Future<(int, double, double)> _where(
  SkPlan plan,
  double t,
  SkTestImages images,
  _Swap swapped,
) async {
  final a = await _px(plan, t, images);
  final b = await _px(plan, t, swapped);
  var n = 0;
  var sx = 0.0;
  var sy = 0.0;
  for (var i = 0; i < a.length; i += 4) {
    final d =
        (a[i] - b[i]).abs() +
        (a[i + 1] - b[i + 1]).abs() +
        (a[i + 2] - b[i + 2]).abs();
    if (d > 40) {
      n++;
      sx += (i ~/ 4) % _w;
      sy += (i ~/ 4) ~/ _w;
    }
  }
  final k = SkFrame.width / _w;
  return n == 0 ? (0, 0.0, 0.0) : (n, sx / n * k, sy / n * k);
}

void main() {
  // #557: a photo carried across a cut arrives settled. It is on screen on
  // every frame from the end of scene A through the cut and into scene B,
  // and never jumps (a rise, drop or pop replayed from off its slot).
  const takes = [
    (SkSceneType.day, 3),
    (SkSceneType.route, 3),
    (SkSceneType.rack, 5),
    (SkSceneType.montage, 6),
    (SkSceneType.note, 1),
    (SkSceneType.water, 3),
    (SkSceneType.night, 2),
    (SkSceneType.finale, 8),
    (SkSceneType.pair, 2),
  ];
  for (final (type, n) in takes) {
    testWidgets('${type.name}: a carried photo is drawn on every frame '
        'across the cut and lands settled', (tester) async {
      await tester.runAsync(() async {
        final photos = skTestPhotos(n + 1);
        final carried = photos.first;
        final images = SkTestImages();
        await images.load(photos);
        final rec = ui.PictureRecorder();
        ui.Canvas(rec).drawRect(
          const ui.Rect.fromLTWH(0, 0, 64, 64),
          ui.Paint()..color = const ui.Color(0xFFFF00FF),
        );
        final pic = rec.endRecording();
        final magenta = pic.toImageSync(64, 64);
        pic.dispose();
        final swapped = _Swap(images, carried.id, magenta);
        final a = SkSceneSpec(
          type: SkSceneType.opening,
          start: 0,
          dur: 8 * SkFrame.beat,
          photos: [carried],
          balloon: true,
        );
        final b = SkSceneSpec(
          type: type,
          start: a.end,
          dur: type.typicalBeats * SkFrame.beat,
          photos: photos,
          carryIn: carried.id,
          note: 'Long lunches, cold drinks.',
          transitionIn: SkTransitionKind.leak,
        );
        final plan = SkPlan(scenes: [a, b], trip: skTestTrip);
        const tr = SkFrame.transition;
        const step = 1 / 30;
        (int, double, double)? prev;
        // Its size where the flight sets it down: a print that vanishes
        // or replays an entrance falls far below it.
        final landed = (await _where(plan, a.end + tr / 2, images, swapped)).$1;
        // From just before the window to 1.5 s after the flight lands.
        for (
          var t = a.end - tr / 2 - 0.1;
          t < a.end + tr / 2 + 1.5;
          t += step
        ) {
          final at = await _where(plan, t, images, swapped);
          final when = (t - a.end).toStringAsFixed(2);
          expect(
            at.$1,
            greaterThan(0),
            reason: '${type.name}: not drawn at $when s',
          );
          // The bug (#557): right after landing it vanished for ~0.5 s and
          // rose again. (Later, a montage's next shots stack over it.)
          if (t > a.end + tr / 2 && t < a.end + tr / 2 + 0.5) {
            expect(
              at.$1,
              greaterThan(landed * 0.2),
              reason: '${type.name}: gone after landing at $when s',
            );
          }
          // Once landed, its place moves smoothly (the flight itself is
          // fast) — unless another print now covers
          // part of it (a montage stacks prints on top), which moves the
          // centre of what is left without the print moving.
          final whole =
              t > a.end + tr / 2 &&
              prev != null &&
              prev.$1 > landed * 0.8 &&
              at.$1 > landed * 0.8;
          if (whole) {
            final p = prev;
            final jump = (at.$2 - p.$2).abs() + (at.$3 - p.$3).abs();
            expect(
              jump,
              lessThan(40),
              reason:
                  '${type.name}: jumped ${jump.toStringAsFixed(0)} at '
                  '${(t - a.end).toStringAsFixed(2)} s',
            );
          }
          prev = at;
        }
        magenta.dispose();
        images.dispose();
      });
    });
  }
}
