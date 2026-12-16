import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_images.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_layers.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_photo_mask.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_print.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scene_montage.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';

import 'sk_render_helper.dart';

/// Photo clarity on a phone (#551): the grain, caustics, leaf shadows and
/// flash leave a settled photo clean, and photos are decoded for the
/// biggest print.
void main() {
  group('decode size', () {
    test('a 3× phone decodes at least 1080 px and at most 1600', () {
      // iPhone 15 Pro Max: 430 × 932 pt, 3×. The film is width-limited.
      final fit = math.min(430 / SkFrame.width, 932 / SkFrame.height);
      final side = SkImages.photoSideFor(fit: fit, dpr: 3);
      expect(side, greaterThanOrEqualTo(1080));
      expect(side, lessThanOrEqualTo(1600));
      // …and covers the biggest print's window at physical pixels.
      expect(side, greaterThanOrEqualTo(SkImages.maxPrintUnits * fit * 3));
    });

    test('a big or dense screen is capped, a small one has the floor', () {
      expect(SkImages.photoSideFor(fit: 3, dpr: 3), SkImages.maxPhotoSide);
      expect(SkImages.photoSideFor(fit: 0.5, dpr: 1), SkImages.minPhotoSide);
    });
  });

  test('the montage flash bloom is gone 0.3 s after the shot', () {
    expect(SkMontageScene.bloom(0), closeTo(1, 1e-9));
    expect(SkMontageScene.bloom(0.1), greaterThan(0.2));
    expect(SkMontageScene.bloom(0.3), 0);
    expect(SkMontageScene.bloom(0.31), 0);
  });

  testWidgets('grain is a 0.04 over photo windows and 0.10 elsewhere', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final images = SkTestImages();
      await images.load(const []);
      const window = ui.Rect.fromLTWH(100, 200, 200, 200);
      const probe = ui.Rect.fromLTWH(340, 200, 100, 100);

      // A flat mid-grey frame, grain over it, the window masked.
      Future<({double window, double frame})> spread({
        bool masked = true,
      }) async {
        final rec = ui.PictureRecorder();
        final canvas = ui.Canvas(rec, SkFrame.rect);
        canvas.drawRect(
          SkFrame.rect,
          ui.Paint()..color = const ui.Color(0xFF808080),
        );
        final mask = SkPhotoMask.collect(() {
          if (masked) {
            SkPhotoMask.current!.add(Float64List.fromList(_identity), window);
          }
        });
        SkLayers.grain(canvas, images, 0.0, 0, mask);
        final pic = rec.endRecording();
        final img = await pic.toImage(540, 960);
        final px = (await img.toByteData())!.buffer.asUint8List();
        pic.dispose();
        img.dispose();
        double sd(ui.Rect r) {
          final v = <int>[];
          for (var y = r.top.toInt() + 6; y < r.bottom - 6; y++) {
            for (var x = r.left.toInt() + 6; x < r.right - 6; x++) {
              v.add(px[(y * 540 + x) * 4]);
            }
          }
          final m = v.reduce((a, b) => a + b) / v.length;
          return math.sqrt(
            v.map((e) => (e - m) * (e - m)).reduce((a, b) => a + b) / v.length,
          );
        }

        return (window: sd(window), frame: sd(probe));
      }

      final masked = await spread();
      final plain = await spread(masked: false);
      // The frame keeps its grain; the window gets 0.4 of it.
      expect(masked.frame, closeTo(plain.frame, plain.frame * 0.05));
      expect(masked.window, lessThan(plain.window * 0.5));
      expect(masked.window, greaterThan(0));
      images.dispose();
    });
  });

  testWidgets('a rotated, camera-zoomed print is masked where it is drawn', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final images = SkTestImages();
      final photos = skTestPhotos(1);
      await images.load(photos);
      final canvas = ui.Canvas(ui.PictureRecorder(), SkFrame.rect);
      final windows = ui.Path();
      final mask = SkPhotoMask.collect(() {
        canvas
          ..save()
          ..scale(1.2)
          ..translate(10, 20);
        SkPrint.draw(
          canvas,
          SkPrintPhoto.from(images.photo('p0')!),
          200,
          300,
          160,
          0.3,
          windowOut: windows,
        );
        canvas.restore();
      });
      // The window's centre is under both the mask and the caller's path.
      final d = SkPrintDims.of(SkOrientation.landscape, 160, SkPrintKind.print);
      final c = ui.Offset(
        0,
        -d.h / 2 + d.wy + d.wh / 2,
      );
      final local = ui.Offset(
        200 + math.cos(0.3) * c.dx - math.sin(0.3) * c.dy,
        300 + math.sin(0.3) * c.dx + math.cos(0.3) * c.dy,
      );
      expect(windows.contains(local), isTrue);
      final screen = ui.Offset((local.dx + 10) * 1.2, (local.dy + 20) * 1.2);
      expect(mask.path.contains(screen), isTrue);
      expect(mask.path.contains(const ui.Offset(5, 5)), isFalse);
      images.dispose();
    });
  });
}

const _identity = <double>[1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1];
