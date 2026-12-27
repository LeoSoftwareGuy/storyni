import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_glow.dart';

/// [draw] on black, [w] × [h] px, as RGBA bytes.
Future<List<int>> _render(int w, int h, void Function(Canvas c) draw) async {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec)..drawColor(const Color(0xFF000000), BlendMode.src);
  draw(c);
  final image = await rec.endRecording().toImage(w, h);
  final bytes = (await image.toByteData())!.buffer.asUint8List();
  image.dispose();
  return bytes;
}

/// The baked glow is the same picture as the blurred stroke (#633).
void main() {
  const color = Color.fromRGBO(255, 51, 153, 0.8);
  // A heart tile (54), a sheet tile popping in (64) and at rest (106.5),
  // a sheet hero (225) and a 3-photo sheet's tall box: radius 5 or 10,
  // border 2.5 or 3, σ 3. Scales: the export's (1), a 1320 px screen's
  // (1.22), 2, and a laser zoom's (6).
  const cases = [
    (Size.square(54), 5.0, 2.5, 1.0, 0.0),
    (Size.square(54), 5.0, 2.5, 1.22, 4.0),
    (Size.square(54), 5.0, 2.5, 2.0, -3.0),
    (Size.square(64), 10.0, 3.0, 1.0, 0.0),
    (Size.square(106.5), 10.0, 3.0, 1.22, 0.0),
    (Size.square(106.5), 10.0, 3.0, 6.0, 0.0),
    (Size.square(225), 10.0, 3.0, 1.0, 0.0),
    (Size(300, 225), 10.0, 3.0, 1.0, 2.0),
  ];
  for (final (size, radius, border, scale, turn) in cases) {
    testWidgets('a baked glow matches the blurred stroke: '
        '${size.width}×${size.height}, ×$scale', (tester) async {
      await tester.runAsync(() async {
        final rrect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: size.width,
            height: size.height,
          ),
          Radius.circular(radius),
        );
        final w = ((size.width + 40) * scale).ceil();
        final h = ((size.height + 40) * scale).ceil();
        void place(Canvas c) => c
          ..translate(w / 2, h / 2)
          ..scale(scale)
          ..rotate(turn * math.pi / 180);
        final direct = await _render(w, h, (c) {
          place(c);
          c.drawRRect(
            rrect,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = border
              ..color = color
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
          );
        });
        final baked = await _render(w, h, (c) {
          place(c);
          NeonGlow.rrectStroke(
            c,
            rrect,
            border: border,
            sigma: 3,
            color: color,
          );
        });
        var worst = 0, sum = 0;
        for (var i = 0; i < direct.length; i++) {
          final d = (direct[i] - baked[i]).abs();
          worst = math.max(worst, d);
          sum += d;
        }
        final mean = sum / direct.length;
        expect(mean, lessThan(1), reason: 'mean $mean, worst $worst');
        expect(worst, lessThanOrEqualTo(12), reason: 'mean $mean');
      });
    });
  }

  testWidgets('a tile popping in reuses one bake at every size', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final before = NeonGlow.bakedCount;
      await _render(200, 200, (c) {
        c.translate(100, 100);
        for (var s = 0.3; s <= 1.06; s += 0.01) {
          NeonGlow.rrectStroke(
            c,
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: Offset.zero,
                width: 106.5 * s,
                height: 106.5 * s,
              ),
              const Radius.circular(7),
            ),
            border: 3,
            sigma: 3,
            color: color,
          );
        }
      });
      expect(NeonGlow.bakedCount, before + 1);
    });
  });
}
