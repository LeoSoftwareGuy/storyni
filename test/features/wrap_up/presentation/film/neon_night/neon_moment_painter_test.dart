import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_moment_painter.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_moments.dart';

import 'neon_blur_cache_helpers.dart';

void main() {
  // The Peak's fan drawn from images, against the blurred rects it drew
  // every frame before #634.
  testWidgets('the Peak beams look as the blurred rects did', (tester) async {
    void fan(Canvas canvas, double opacity, double grow, {required bool old}) {
      const pivot = NnPeakLayout.pivot;
      final length = NnPeakLayout.beamLength * grow;
      for (var k = 0; k < NnPeakLayout.beams; k++) {
        final color = NnPeakLayout.beamColor(k);
        canvas
          ..save()
          ..translate(pivot.dx, pivot.dy)
          ..rotate(NnPeakLayout.beamDegrees(k) * math.pi / 180);
        if (old) {
          final rect = Rect.fromLTWH(-9, -length, 18, length);
          for (final (o, sigma) in [(0.6 * opacity, 15.0), (opacity, 1.5)]) {
            canvas.drawRect(
              rect,
              Paint()
                ..shader = ui.Gradient.linear(Offset.zero, Offset(0, -length), [
                  color.withValues(alpha: o),
                  color.withValues(alpha: 0),
                ])
                ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
            );
          }
        } else {
          canvas.scale(1, grow);
          NnPeakBeam.draw(canvas, color, 15, 0.6 * opacity);
          NnPeakBeam.draw(canvas, color, 1.5, opacity);
        }
        canvas.restore();
      }
    }

    await tester.runAsync(() async {
      final bare = await renderNeonFrame((_) {});
      for (final opacity in const [0.5, 0.9]) {
        final before = await renderNeonFrame(
          (c) => fan(c, opacity, 1, old: true),
        );
        final after = await renderNeonFrame(
          (c) => fan(c, opacity, 1, old: false),
        );
        expect(
          neonFrameDiff(before, bare).over,
          greaterThan(0.01),
          reason: 'the fan is drawn',
        );
        final diff = neonFrameDiff(before, after);
        expect(diff.mean, lessThan(0.5), reason: 'opacity $opacity');
        expect(diff.over, lessThan(0.002), reason: 'opacity $opacity');
      }
      // Growing in, only the soft edge at the pivot differs.
      final diff = neonFrameDiff(
        await renderNeonFrame((c) => fan(c, 0.7, 0.5, old: true)),
        await renderNeonFrame((c) => fan(c, 0.7, 0.5, old: false)),
      );
      expect(diff.mean, lessThan(1));
    });
  });

  test('a beam at no opacity draws nothing', () {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    NnPeakBeam.draw(canvas, NnPeakLayout.beamColor(0), 15, 0);
    recorder.endRecording().dispose();
  });
}
