import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_ambient.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_ambient_painter.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_balloon.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_grain.dart';
import 'package:traviato/features/wrap_up/presentation/film/neon_night/neon_night_timeline.dart';

void main() {
  final timeline = NeonNightTimeline.reference();

  test('the grain tile is the same bytes every time', () {
    final a = NeonGrain.pixels();
    expect(a, hasLength(240 * 240 * 4));
    expect(listEquals(a, NeonGrain.pixels()), isTrue);
    // Not flat: neighbouring pixels differ.
    expect(a[0] == a[4] && a[4] == a[8] && a[8] == a[12], isFalse);
  });

  group('export-ready (#345 rules)', () {
    Future<Uint8List> render(double t, {bool reduced = false}) async {
      final grain = await NeonGrain.load();
      final ambient = NeonAmbient(timeline, reducedFlashing: reduced);
      final balloon = NeonBalloon(timeline, reducedFlashing: reduced);
      final time = ValueNotifier(t);
      const size = Size(NeonAmbient.width, NeonAmbient.height);
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      for (final painter in <CustomPainter>[
        NeonBackPainter(ambient: ambient, time: time),
        NeonLaserPainter(ambient: ambient, time: time),
        NeonBalloonPainter(balloon: balloon, time: time),
        NeonFrontPainter(ambient: ambient, grain: grain, time: time),
      ]) {
        painter.paint(canvas, size);
      }
      final picture = recorder.endRecording();
      final image = await picture.toImage(1080, 1920);
      final bytes = await image.toByteData();
      image.dispose();
      picture.dispose();
      return bytes!.buffer.asUint8List();
    }

    testWidgets('the same instant renders the same pixels every time', (
      tester,
    ) async {
      await tester.runAsync(() async {
        for (final t in const [0.05, 3.0, 12.0, 40.0, 55.5, 64.5]) {
          expect(
            listEquals(await render(t), await render(t)),
            isTrue,
            reason: 't = $t',
          );
        }
        expect(
          listEquals(
            await render(55.5, reduced: true),
            await render(55.5, reduced: true),
          ),
          isTrue,
        );
        expect(listEquals(await render(3), await render(40)), isFalse);
      });
    });
  });

  group('lasers drawn without a screen blend or a blur (#634)', () {
    test('a beam profile is a stroke smoothed by a Gaussian', () {
      // The coverage at d, integrated numerically: ∫ stroke(x) g(d − x) dx.
      double integrated(double d, double width, double sigma) {
        const n = 4000;
        final h = width / n;
        var sum = 0.0;
        for (var i = 0; i <= n; i++) {
          final x = -width / 2 + i * h;
          final w = i == 0 || i == n ? 1 : (i.isOdd ? 4 : 2);
          final u = (d - x) / sigma;
          sum += w * math.exp(-u * u / 2) / (sigma * math.sqrt(2 * math.pi));
        }
        return sum * h / 3;
      }

      for (final (width, sigma) in const [(3.0, 11.0), (2.0, 4.0)]) {
        for (final d in const [0.0, 1.0, 3.5, 10.0, 25.0]) {
          expect(
            NeonBeamProfile.at(d, width, sigma),
            closeTo(integrated(d, width, sigma), 1e-6),
            reason: 'w $width σ $sigma d $d',
          );
        }
        final profile = NeonBeamProfile.of(width, sigma);
        expect(profile.half, width / 2 + 4 * sigma);
        expect(profile.coverage.first, lessThan(1 / 255));
        expect(profile.coverage.last, lessThan(1 / 255));
        for (var i = 0; i < profile.coverage.length; i++) {
          expect(
            profile.coverage[i],
            closeTo(profile.coverage[profile.coverage.length - 1 - i], 1e-9),
          );
        }
      }
    });

    testWidgets('the beams look as the screen-blended blurred lines did', (
      tester,
    ) async {
      // The drawing before #634, as a reference.
      void old(Canvas canvas, NeonAmbient ambient, double t) {
        final opacity = ambient.laserOpacity(t).clamp(0.0, 1.0);
        for (final laser in NeonAmbient.lasers) {
          final color = ambient.laserColor(laser, t).withValues(alpha: opacity);
          final end = ambient.laserEnd(laser, t);
          for (final sigma in const [11.0, 4.0, 0.0]) {
            canvas.drawLine(
              laser.pivot,
              end,
              Paint()
                ..blendMode = BlendMode.screen
                ..color = color
                ..strokeWidth = laser.width
                ..maskFilter = sigma > 0
                    ? MaskFilter.blur(BlurStyle.normal, sigma)
                    : null,
            );
          }
        }
      }

      Future<Uint8List> render(
        double t, {
        required bool before,
        bool lasers = true,
      }) async {
        final ambient = NeonAmbient(timeline);
        final time = ValueNotifier(t);
        const size = Size(NeonAmbient.width, NeonAmbient.height);
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        NeonBackPainter(ambient: ambient, time: time).paint(canvas, size);
        if (!lasers) {
        } else if (before) {
          old(canvas, ambient, t);
        } else {
          NeonLaserPainter(ambient: ambient, time: time).paint(canvas, size);
        }
        final picture = recorder.endRecording();
        final image = await picture.toImage(1080, 1920);
        final bytes = await image.toByteData();
        image.dispose();
        picture.dispose();
        return bytes!.buffer.asUint8List();
      }

      await tester.runAsync(() async {
        for (final t in const [12.0, 30.0, 40.0]) {
          final a = await render(t, before: true);
          final b = await render(t, before: false);
          var sum = 0;
          var over = 0;
          for (var i = 0; i < a.length; i++) {
            if (i % 4 == 3) continue;
            final d = (a[i] - b[i]).abs();
            sum += d;
            if (d > 12) over++;
          }
          final values = a.length * 3 / 4;
          // The beams are on screen: they change ~1 % of the frame or more.
          final bare = await render(t, before: true, lasers: false);
          var lit = 0;
          for (var i = 0; i < a.length; i++) {
            if (i % 4 != 3 && (a[i] - bare[i]).abs() > 12) lit++;
          }
          expect(lit / values, greaterThan(0.01), reason: 't $t');
          expect(sum / values, lessThan(TestLimits.meanDiff), reason: 't $t');
          expect(over / values, lessThan(TestLimits.overShare), reason: 't $t');
        }
      });
    });
  });
}

/// How close a drawing must stay to the one it replaces.
abstract final class TestLimits {
  /// Mean difference per channel, out of 255.
  static const meanDiff = 1.0;

  /// Share of channel values more than 12/255 apart.
  static const overShare = 0.005;
}
