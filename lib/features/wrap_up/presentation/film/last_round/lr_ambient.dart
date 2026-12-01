import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'lr_beat.dart';

/// The air of the bar (#476), every value a pure function of film time:
/// the hand-held drift, smoke, grain and the front vignette. The reduced
/// version keeps the camera still and the smoke slower and fainter.
class LrAmbient {
  const LrAmbient({this.reduced = false});

  final bool reduced;

  static const double width = 1080;
  static const double height = 1920;

  /// The hand-held camera at [t]: a slow, small wander (px, radians).
  ({Offset shift, double angle}) drift(double t) {
    if (reduced) return (shift: Offset.zero, angle: 0);
    return (
      shift: Offset(
        6 * math.sin(0.9 * t) + 3 * math.sin(2.3 * t + 1),
        5 * math.sin(0.7 * t + 2) + 2 * math.sin(1.9 * t),
      ),
      angle: 0.0025 * math.sin(0.5 * t + 0.4),
    );
  }

  /// Applies [drift] about the frame's centre.
  void applyDrift(Canvas canvas, double t) {
    final d = drift(t);
    canvas
      ..translate(width / 2 + d.shift.dx, height / 2 + d.shift.dy)
      ..rotate(d.angle)
      ..translate(-width / 2, -height / 2);
  }

  /// Smoke: a few large soft plumes drifting up and across.
  void paintSmoke(Canvas canvas, double t) {
    final speed = reduced ? 0.4 : 1.0;
    final alpha = reduced ? 0.6 : 1.0;
    for (var i = 0; i < _plumes.length; i++) {
      final (x, y, r, a, vx, vy) = _plumes[i];
      final travel = t * speed;
      final cx = (x + vx * travel) % (width + 2 * r) - r;
      final cy = (y - vy * travel) % (height + 2 * r) - r;
      final breathe = 1 + 0.08 * math.sin(0.4 * travel + i);
      final c = Offset(cx, cy);
      canvas.drawCircle(
        c,
        r * breathe,
        Paint()
          ..shader = ui.Gradient.radial(c, r * breathe, [
            Color.fromRGBO(255, 225, 190, a * alpha),
            const Color.fromRGBO(255, 225, 190, 0),
          ]),
      );
    }
  }

  /// (x, y, radius, alpha, px/s across, px/s up).
  static const _plumes = [
    (180.0, 700.0, 420.0, 0.05, 9.0, 6.0),
    (820.0, 1200.0, 480.0, 0.045, -7.0, 8.0),
    (520.0, 300.0, 380.0, 0.04, 5.0, 4.0),
    (300.0, 1650.0, 360.0, 0.035, 11.0, 5.0),
  ];

  /// Grain (the shared seeded tile, moving once a frame) and the front
  /// vignette.
  void paintFront(Canvas canvas, double t, ui.Image grain) {
    final frame = LrBeat.frameAt(t);
    final ox = (frame * 37) % grain.width;
    final oy = (frame * 61) % grain.height;
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, width, height),
      Paint()
        ..blendMode = BlendMode.overlay
        ..color = const Color(0x14FFFFFF)
        ..shader = ImageShader(
          grain,
          TileMode.repeated,
          TileMode.repeated,
          Matrix4Values.translation(-ox.toDouble(), -oy.toDouble()),
        ),
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, width, height),
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(width / 2, height / 2),
          height * 0.62,
          const [Color(0x00000000), Color(0x00000000), Color(0x66000000)],
          const [0, .6, 1],
        ),
    );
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
