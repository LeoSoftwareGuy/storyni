import 'dart:math' as math;
import 'dart:ui' as ui;

import 'sk_math.dart';
import 'sk_tokens.dart';

/// The scenes the balloon appears in (spec §4): every entry and exit is
/// unique across the film.
enum SkBalloonScene {
  opening, // top edge → right edge
  day, // left edge → top edge
  route, // shadow, top-right corner → bottom-left corner
  rack, // from behind the rack → rises behind the awning
  water, // right edge → left edge
  night, // bottom-left corner → fades into the lights
  finale, // rises from the horizon → carried across the cut
  ending, // carried across the cut → shrinks to a speck
}

/// Where the balloon is (frame px), its size, alpha and look.
class SkBalloonPose {
  const SkBalloonPose({
    required this.x,
    required this.y,
    required this.s,
    this.alpha = 1,
    this.shadow = false,
    this.dark = false,
  });

  final double x;
  final double y;

  /// The envelope's size in px (the drawing is 100 units wide).
  final double s;
  final double alpha;

  /// Only its shadow (the 2+ places day page).
  final bool shadow;

  /// The dusk-tinted balloon of the night scene.
  final bool dark;
}

/// The recurring character (#551, spec §4): a small coral-and-cream
/// striped hot-air balloon. It sways ±3° (`sin 1.3T`) and is always
/// moving.
abstract final class SkBalloon {
  static const _w = SkFrame.width;
  static const _h = SkFrame.height;

  /// In the ending, the share of the scene the balloon rises over, and where
  /// in it it starts to dissolve into the Storyni mark.
  static const endingRise = 0.72;
  static const endingFade = 0.55;

  /// The balloon's pose [u] seconds into a scene of [d] seconds, or null
  /// when that scene has none (the engine's `balloonPath`).
  static SkBalloonPose? pose(SkBalloonScene scene, double u, double d) {
    final p = skSat(u / d);
    switch (scene) {
      case SkBalloonScene.opening:
        final a = SkEase.out(skSeg(u, 0.4, 2.2));
        return SkBalloonPose(
          x:
              _w * skLerp(0.86, 1.12, SkEase.inn(skSeg(p, 0.55, 1))) +
              math.sin(u) * 4,
          y: _h * skLerp(-0.08, 0.13, a) + math.sin(u * 1.4) * 4,
          s: 26,
        );
      case SkBalloonScene.day:
        return SkBalloonPose(
          x: _w * skLerp(-0.1, 0.72, SkEase.sine(skSeg(p, 0, 0.85))),
          y:
              _h * skLerp(0.48, -0.12, SkEase.inn(skSeg(p, 0.35, 1))) +
              math.sin(u * 1.2) * 5,
          s: 34 + p * 6,
        );
      case SkBalloonScene.route:
        return SkBalloonPose(
          x: _w * skLerp(1.15, -0.2, p),
          y: _h * skLerp(-0.1, 1.05, p),
          s: 150,
          shadow: true,
          alpha: 0.13,
        );
      case SkBalloonScene.rack:
        final a = SkEase.out(skSeg(p, 0.05, 0.4));
        return SkBalloonPose(
          x: _w * skLerp(0.93, 0.6, p),
          y:
              _h * skLerp(0.13, -0.02, SkEase.inn(skSeg(p, 0.6, 1))) +
              math.sin(u) * 3,
          s: 22,
          alpha: a * (1 - skSeg(p, 0.85, 1)),
        );
      case SkBalloonScene.water:
        return SkBalloonPose(
          x: _w * skLerp(1.12, -0.12, p),
          y: _h * (0.1 + math.sin(p * 3) * 0.02),
          s: 24,
        );
      case SkBalloonScene.night:
        final q = SkEase.sine(p);
        return SkBalloonPose(
          x: _w * skLerp(-0.1, 0.18, q),
          y: _h * skLerp(1.0, 0.28, q),
          s: 30,
          dark: true,
          alpha: 1 - skSeg(p, 0.8, 1),
        );
      case SkBalloonScene.finale:
        return SkBalloonPose(
          x: _w * 0.64 + math.sin(u * 0.7) * 8,
          y: _h * skLerp(0.86, 0.06, SkEase.sine(skSeg(p, 0.25, 1))),
          s: 30 + p * 8,
          alpha: skSeg(p, 0.22, 0.3),
        );
      case SkBalloonScene.ending:
        // It rises into the dusk and dissolves, handing off to the Storyni
        // mark (`SkEndingScene.markIn`).
        final q = skSat(p / SkBalloon.endingRise);
        final e = (SkEase.out(q) + q) / 2;
        return SkBalloonPose(
          x: _w * 0.62 + math.sin(u * 0.9) * 16,
          y: _h * skLerp(0.3, 0.07, e),
          s: skLerp(48, 10, e),
          alpha: 1 - skSeg(p, SkBalloon.endingFade, SkBalloon.endingRise),
        );
    }
  }

  static ui.Path _envelope() => ui.Path()
    ..moveTo(0, 40)
    ..cubicTo(-46, 10, -50, -60, 0, -62)
    ..cubicTo(50, -60, 46, 10, 0, 40);

  /// Draws the balloon with its centre at ([x], [y]), [s] px across, at
  /// film time [t] (the sway). [tilt] adds to the sway, in rad. With
  /// [reduceMotion] it is parked: no sway.
  static void draw(
    ui.Canvas canvas,
    double x,
    double y,
    double s,
    double t, {
    double alpha = 1,
    bool shadow = false,
    bool dark = false,
    double tilt = 0,
    bool reduceMotion = false,
  }) {
    if (alpha <= 0 || s <= 0) return;
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate((reduceMotion ? 0 : math.sin(t * 1.3) * 0.05) + tilt);
    canvas.scale(s / 100, s / 100);
    final layer = alpha < 1;
    if (layer) {
      canvas.saveLayer(
        const ui.Rect.fromLTWH(-90, -90, 180, 180),
        ui.Paint()..color = ui.Color.fromRGBO(0, 0, 0, skSat(alpha)),
      );
    }
    if (shadow) {
      // The engine blurs by 6 px on screen, whatever the balloon's size.
      final blur = ui.Paint()
        ..color = const ui.Color(0xFF3C2314)
        ..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, 600 / s);
      canvas.drawPath(_envelope(), blur);
      canvas.drawRect(const ui.Rect.fromLTWH(-9, 52, 18, 13), blur);
    } else {
      _body(canvas, dark);
    }
    if (layer) canvas.restore();
    canvas.restore();
  }

  static void _body(ui.Canvas canvas, bool dark) {
    final env = _envelope();
    canvas.save();
    canvas.clipPath(env, doAntiAlias: true);
    const box = ui.Rect.fromLTWH(-60, -70, 120, 120);
    canvas.drawRect(
      box,
      ui.Paint()..color = dark ? const ui.Color(0xFFC99A86) : SkColors.cream,
    );
    final stripe = ui.Paint()
      ..color = dark ? const ui.Color(0xFFA4523F) : SkColors.coral;
    for (var i = -2; i <= 2; i += 2) {
      canvas.drawOval(
        ui.Rect.fromCenter(
          center: ui.Offset(i * 12.0, -10),
          width: 14,
          height: 120,
        ),
        stripe,
      );
    }
    canvas.drawRect(
      box,
      ui.Paint()
        ..shader = ui.Gradient.linear(
          const ui.Offset(-50, 0),
          const ui.Offset(50, 0),
          const [
            ui.Color.fromRGBO(255, 255, 255, 0.25),
            ui.Color.fromRGBO(0, 0, 0, 0),
            ui.Color.fromRGBO(70, 30, 10, 0.25),
          ],
          const [0, 0.6, 1],
        ),
    );
    canvas.restore();
    final rope = ui.Paint()
      ..color = dark ? const ui.Color(0xFF6A4636) : const ui.Color(0xFF8A5A3C)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawPath(
      ui.Path()
        ..moveTo(-14, 33)
        ..lineTo(-8, 53)
        ..moveTo(14, 33)
        ..lineTo(8, 53),
      rope,
    );
    canvas.drawRect(
      const ui.Rect.fromLTWH(-9, 52, 18, 13),
      ui.Paint()
        ..color = dark
            ? const ui.Color(0xFF6A4636)
            : const ui.Color(0xFFA8744C),
    );
    canvas.drawRect(
      const ui.Rect.fromLTWH(-9, 52, 18, 3),
      ui.Paint()..color = SkColors.turquoise,
    );
  }
}
