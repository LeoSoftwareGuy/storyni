import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'lr_beat.dart';
import 'lr_random.dart';

/// The air of the bar (#476; LAST_ROUND_SPEC §4, `last-round.jsx`
/// `Piece`, `Smoke`, `Grain`), every value a pure function of film time.
class LrAmbient {
  const LrAmbient({this.reduced = false});

  final bool reduced;

  static const double width = 1080;
  static const double height = 1920;

  /// The hand-held camera at [t]: `translate(dx, dy) rotate(rz)
  /// scale(1.03)` about the frame's centre, halved when [reduced]; [thud]
  /// is the receipt stamp's knock (none when reduced).
  void applyDrift(Canvas canvas, double t, {double thud = 0}) {
    final k = reduced ? .5 : 1.0;
    final tp = 2 * math.pi * t;
    final dx = k * (5 * math.sin(tp / 7.3) + 3 * math.sin(tp / 3.1 + 1));
    final dy =
        k * (4 * math.sin(tp / 5.9 + 2) + 2 * math.sin(tp / 2.3)) +
        (reduced ? 0 : thud);
    final rz = k * .25 * math.sin(tp / 9.7) * math.pi / 180;
    canvas
      ..translate(width / 2 + dx, height / 2 + dy)
      ..rotate(rz)
      ..scale(1.03)
      ..translate(-width / 2, -height / 2);
  }

  /// Smoke: three warm blobs 1400 × 840 wandering slowly, screened, at
  /// [amount] (they fade with the outro).
  void paintSmoke(Canvas canvas, double t, {double amount = 1}) {
    if (amount <= 0) return;
    for (var k = 0; k < 3; k++) {
      final cx =
          const [260.0, 820.0, 480.0][k] + 120 * math.sin(t * .11 + k * 2);
      final cy = const [480.0, 1060.0, 1580.0][k] + 60 * math.cos(t * .09 + k);
      canvas
        ..save()
        ..translate(cx, cy)
        ..rotate((-12 + 6 * k) * math.pi / 180)
        ..scale(1, 420 / 700)
        ..drawCircle(
          Offset.zero,
          700,
          Paint()
            ..blendMode = BlendMode.screen
            ..shader = ui.Gradient.radial(Offset.zero, 700, [
              Color.fromRGBO(255, 214, 170, .11 * amount),
              const Color.fromRGBO(255, 214, 170, 0),
            ]),
        )
        ..restore();
    }
  }

  /// Over the scene, still: the full-frame [flash] (the lift and the
  /// glow-up), the warm grade, the grain (re-rolled each frame), the
  /// vignette and the outro's black ([outro] 0–1).
  void paintFront(
    Canvas canvas,
    double t,
    ui.Image grain, {
    double flash = 0,
    double outro = 0,
    double grainAmount = .10,
  }) {
    const frame = Rect.fromLTWH(0, 0, width, height);
    if (flash > 0) {
      const c = Offset(width * .5, height * .42);
      final r = math.sqrt(c.dx * c.dx + (height - c.dy) * (height - c.dy));
      canvas.drawRect(
        frame,
        Paint()
          ..shader = ui.Gradient.radial(
            c,
            r,
            [
              Color.fromRGBO(255, 255, 255, flash.clamp(0, 1)),
              Color.fromRGBO(255, 214, 160, .75 * flash.clamp(0, 1)),
              const Color.fromRGBO(255, 170, 80, 0),
            ],
            const [0, .45, 1],
          ),
      );
    }
    canvas.drawRect(
      frame,
      Paint()
        ..blendMode = BlendMode.softLight
        ..color = const Color.fromRGBO(255, 150, 60, .08),
    );
    final r = LrRandom(LrBeat.frameAt(t) * 7 + 3);
    final ox = (r.next() * 240).floorToDouble();
    final oy = (r.next() * 240).floorToDouble();
    canvas.drawRect(
      frame,
      Paint()
        ..blendMode = BlendMode.overlay
        ..color = Color.fromRGBO(255, 255, 255, grainAmount)
        ..shader = ImageShader(
          grain,
          TileMode.repeated,
          TileMode.repeated,
          Matrix4Values.translation(ox, oy),
        ),
    );
    // `radial-gradient(ellipse at 50% 45%, clear 50%, rgba(10,3,0,.62))`:
    // a farthest-corner ellipse, √2 × the farthest sides.
    const vc = Offset(width * .5, height * .45);
    const rx = width * .5 * math.sqrt2;
    const ry = height * .55 * math.sqrt2;
    canvas
      ..save()
      ..translate(vc.dx, vc.dy)
      ..scale(1, ry / rx)
      ..drawRect(
        Rect.fromCenter(center: Offset.zero, width: 2 * rx, height: 2 * rx),
        Paint()
          ..shader = ui.Gradient.radial(
            Offset.zero,
            rx,
            const [
              Color(0x00000000),
              Color(0x00000000),
              Color.fromRGBO(10, 3, 0, .62),
            ],
            const [0, .5, 1],
          ),
      )
      ..restore();
    if (outro > 0) {
      canvas.drawRect(
        frame,
        Paint()..color = Color.fromRGBO(0, 0, 0, outro.clamp(0, 1)),
      );
    }
  }
}

/// A column-major 4 × 4 matrix for an [ImageShader].
abstract final class Matrix4Values {
  static Float64List translation(double x, double y) => Float64List.fromList([
    1, 0, 0, 0, //
    0, 1, 0, 0,
    0, 0, 1, 0,
    x, y, 0, 1,
  ]);
}
