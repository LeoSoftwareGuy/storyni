import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_film.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_images.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_print.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scenes.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';

import 'sk_render_helper.dart';

/// Before / after crops of a hero, a water and a day print at an iPhone's
/// 3× (1170 px wide). Skipped unless SK_CROP_DIR is set: it renders the film
/// with a detailed 1600 px photo decoded at SK_SIDE (720 before the fix,
/// 1080 after) and writes `${SK_TAG}_hero|water|day.png` there, printing
/// each crop's sharpness (mean luminance gradient).
void main() {
  // ── Before / after crops at 3× ──────────────────────────────────────────
  // Skipped unless SK_CROP_DIR is set: it renders the film at an iPhone's
  // 1170 px width, with a detailed 1600 px photo decoded at SK_SIDE (720
  // before the fix), and writes crops of a hero, a water and a day print.
  final dir = Platform.environment['SK_CROP_DIR'];
  final tag = Platform.environment['SK_TAG'] ?? 'after';
  final side = int.tryParse(Platform.environment['SK_SIDE'] ?? '') ?? 1080;
  testWidgets(
    'renders the 3× crops',
    skip: dir == null,
    (tester) async {
      await tester.runAsync(() async {
        final base = SkTestImages();
        const photo = SkPhoto(
          id: 'p0',
          orientation: SkOrientation.landscape,
          caption: 'Marrakech',
        );
        await base.load([photo]);
        final images = _Detailed(base, await _detailed(side));
        const k = 1170 / SkFrame.width; // 390 pt × 3
        for (final (name, type, n, u) in [
          ('hero', SkSceneType.hero, 1, 3.6),
          ('water', SkSceneType.water, 3, 5.2),
          ('day', SkSceneType.day, 1, 3.4),
        ]) {
          final photos = [
            for (var i = 0; i < n; i++)
              const SkPhoto(
                id: 'p0',
                orientation: SkOrientation.landscape,
                caption: 'Marrakech',
              ),
          ];
          final spec = SkSceneSpec(
            type: type,
            start: 0,
            dur: 9 * SkFrame.beat,
            photos: photos,
          );
          final plan = SkPlan(scenes: [spec], trip: skTestTrip);
          final slot = SkScenes.of(type)!.slot(spec, u, 0)!;
          final rec = ui.PictureRecorder();
          final canvas = ui.Canvas(rec)..scale(k);
          canvas.clipRect(SkFrame.rect);
          SkFilm.paint(canvas, plan, u, images);
          final pic = rec.endRecording();
          final full = await pic.toImage(1170, (SkFrame.height * k).round());
          pic.dispose();
          final w = slot.w * 1.25 * k;
          final crop = ui.Rect.fromCenter(
            center: ui.Offset(slot.x * k, slot.y * k),
            width: w,
            height: w * 1.1,
          ).intersect(const ui.Rect.fromLTWH(0, 0, 1170, 2080));
          final out = ui.PictureRecorder();
          ui.Canvas(out).drawImageRect(
            full,
            crop,
            ui.Rect.fromLTWH(0, 0, crop.width, crop.height),
            ui.Paint()..filterQuality = ui.FilterQuality.none,
          );
          final img = await out.endRecording().toImage(
            crop.width.round(),
            crop.height.round(),
          );
          final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!;
          final file = File('$dir/${tag}_$name.png')
            ..createSync(recursive: true);
          file.writeAsBytesSync(bytes.buffer.asUint8List());
          // Mean luminance gradient inside the crop: what "sharp" measures.
          final raw = (await img.toByteData())!.buffer.asUint8List();
          // ignore: avoid_print
          print(
            'CROP $tag $name ${crop.width.round()}x${crop.height.round()} '
            'sharpness=${_sharpness(raw, img.width, img.height).toStringAsFixed(3)}',
          );
          full.dispose();
          img.dispose();
        }
      });
    },
  );
}

double _sharpness(Uint8List px, int w, int h) {
  var sum = 0.0;
  var n = 0;
  double lum(int x, int y) {
    final i = (y * w + x) * 4;
    return 0.3 * px[i] + 0.59 * px[i + 1] + 0.11 * px[i + 2];
  }

  for (var y = h ~/ 5; y < h * 4 ~/ 5; y++) {
    for (var x = w ~/ 5; x < w * 4 ~/ 5; x++) {
      sum +=
          (lum(x + 1, y) - lum(x, y)).abs() + (lum(x, y + 1) - lum(x, y)).abs();
      n++;
    }
  }
  return sum / n;
}

/// A photo-like 1600 × 1200 image with fine detail (rings, hairlines, a
/// 3 px checker), decoded at [side] px on its long side, as the film does.
Future<ui.Image> _detailed(int side) async {
  const w = 1600.0;
  const h = 1200.0;
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  c.drawRect(
    const ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()
      ..shader = ui.Gradient.linear(ui.Offset.zero, const ui.Offset(0, h), [
        const ui.Color(0xFF6FB6E8),
        const ui.Color(0xFFF6D9AE),
      ]),
  );
  final line = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = const ui.Color(0xFF1E2A33);
  for (var r = 20.0; r < 560; r += 14) {
    c.drawCircle(const ui.Offset(w * 0.68, h * 0.34), r, line);
  }
  for (var x = 0.0; x < w; x += 16) {
    c.drawLine(ui.Offset(x, h * 0.72), ui.Offset(x + 90, h), line);
  }
  final dark = ui.Paint()..color = const ui.Color(0xFF222222);
  for (var y = 0; y < 120; y += 6) {
    for (var x = 0; x < 360; x += 6) {
      if (((x + y) ~/ 6).isEven) {
        c.drawRect(ui.Rect.fromLTWH(60.0 + x, 80.0 + y, 3, 3), dark);
      }
    }
  }
  final pic = rec.endRecording();
  final img = await pic.toImage(w.toInt(), h.toInt());
  pic.dispose();
  final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!;
  final codec = await ui.instantiateImageCodec(
    bytes.buffer.asUint8List(),
    targetWidth: side,
  );
  return (await codec.getNextFrame()).image;
}

class _Detailed implements SkImageSource {
  _Detailed(this._base, this._photo);

  final SkTestImages _base;
  final ui.Image _photo;

  @override
  ui.Image? photo(String id) => _photo;

  @override
  ui.Image? plate(SkPlate plate) => _base.plate(plate);

  @override
  ui.Image? cutout(SkCutout cutout) => _base.cutout(cutout);

  @override
  ui.Image? sprite(SkSprite sprite) => _base.sprite(sprite);
}
