import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_draw.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_math.dart';
import 'package:traviato/features/wrap_up/presentation/film/sunkissed/sk_tokens.dart';

import 'sk_render_helper.dart';

/// The opening's plate with one leaf shadow, as the scene draws it.
Future<List<int>> _frame(
  SkTestImages images,
  double t,
  void Function(ui.Canvas canvas) leaf,
) async {
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  SkDraw.plate(canvas, images.plate(SkPlate.p01));
  leaf(canvas);
  final image = await rec.endRecording().toImage(
    SkFrame.width.toInt(),
    SkFrame.height.toInt(),
  );
  final bytes = await image.toByteData();
  image.dispose();
  return bytes!.buffer.asUint8List();
}

void main() {
  testWidgets(
    'a leaf shadow draws the same pixels as multiplying the sprite (#634)',
    (tester) async {
      await tester.runAsync(() async {
        final images = SkTestImages();
        await images.load(const []);
        final sprite = images.sprite(SkSprite.leaf)!;
        for (final (t, alpha) in [(0.0, 0.2), (1.7, 0.18), (3.1, 0.35)]) {
          // What the engine drew before: the sprite multiplied in.
          final before = await _frame(images, t, (canvas) {
            final a = math.sin(t * 0.9 + 1) * 0.05 + skWob(t, 0.4, 1) * 0.04;
            canvas
              ..save()
              ..translate(
                0.92 * SkFrame.width + math.sin(t * 0.7 + 1) * 7,
                0.18 * SkFrame.height + math.cos(t * 0.6 + 1) * 5,
              )
              ..rotate(a + 1)
              ..scale(1.3, 1.3)
              ..drawImage(
                sprite,
                const ui.Offset(-300, -300),
                ui.Paint()
                  ..blendMode = ui.BlendMode.multiply
                  ..color = ui.Color.fromRGBO(0, 0, 0, alpha)
                  ..filterQuality = ui.FilterQuality.medium,
              )
              ..restore();
          });
          final after = await _frame(
            images,
            t,
            (canvas) => SkDraw.leafShadow(
              canvas,
              images,
              t,
              0.92,
              0.18,
              1.3,
              alpha,
              1,
            ),
          );
          var worst = 0;
          var changed = 0;
          for (var i = 0; i < before.length; i++) {
            final d = (before[i] - after[i]).abs();
            if (d > worst) worst = d;
            if (d > 0) changed++;
          }
          expect(
            worst,
            lessThanOrEqualTo(2),
            reason: 'at $t s the leaf differs by up to $worst of 255',
          );
          // The leaf really is drawn (the frames aren't both bare plate).
          final bare = await _frame(images, t, (_) {});
          var shaded = 0;
          for (var i = 0; i < bare.length; i++) {
            if ((bare[i] - after[i]).abs() > 4) shaded++;
          }
          expect(shaded, greaterThan(1000));
          expect(changed, lessThan(before.length));
        }
      });
    },
  );
}
