import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_images.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_layers.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_photo_mask.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_print.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_scene_montage.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_story.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';

import 'sk_render_helper.dart';

/// Photo clarity on a phone (#551): the grain, caustics, leaf shadows and
/// flash leave a settled photo clean, and photos are decoded for the
/// biggest print.
void main() {
  group('decode size (#639)', () {
    test('every scene type has a frame; the fallback covers them all', () {
      expect(SkImages.frames.keys.toSet(), SkSceneType.values.toSet());
      for (final box in SkImages.frames.values) {
        for (final aspect in [16 / 9, 1.0, 9 / 16]) {
          final a = box.at(aspect);
          final all = SkImages.largest.at(aspect);
          expect(all.width, greaterThanOrEqualTo(a.width));
          expect(all.height, greaterThanOrEqualTo(a.height));
        }
      }
    });

    test('a carried photo covers both scenes it plays in', () {
      const photo = SkPhoto(id: 'p1', orientation: SkOrientation.landscape);
      const plan = SkPlan(
        scenes: [
          SkSceneSpec(
            type: SkSceneType.hero,
            start: 0,
            dur: 3,
            photos: [photo],
          ),
          SkSceneSpec(type: SkSceneType.note, start: 3, dur: 3, carryIn: 'p1'),
        ],
        trip: SkTrip(title: 't', dates: 'd', brand: 'b'),
      );
      final box = SkImages.boxesFor(plan)['p1']!;
      expect(
        box,
        SkImages.frames[SkSceneType.hero]! | SkImages.frames[SkSceneType.note]!,
      );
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
