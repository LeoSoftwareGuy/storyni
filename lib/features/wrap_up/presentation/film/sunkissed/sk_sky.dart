import 'dart:math' as math;
import 'dart:ui' as ui;

import 'sk_math.dart';
import 'sk_scene_day.dart';
import 'sk_tokens.dart';

const _w = SkFrame.width;
const _h = SkFrame.height;

/// The day page's sky (#569), drawn instead of plate 03: a smooth vertical
/// gradient per grade, the sun, and thin cloud wisps. Everything is vector
/// (gradients and paths, no bitmap), so it is drawn at the screen's own
/// resolution and stays sharp under any camera zoom; the plate was soft
/// and, zoomed, multiplied and grained, read as smeared.
abstract final class SkSky {
  /// Plate 03's own colours, top to bottom (its mean row, sampled at these
  /// stops): the base the grade multiplies, as on the plate. The horizon
  /// haze is at 0.80–0.84.
  static const _base = <(double, ui.Color)>[
    (0, ui.Color(0xFFA3ACBB)),
    (0.15, ui.Color(0xFFC5C0C6)),
    (0.3, ui.Color(0xFFD8D2D0)),
    (0.45, ui.Color(0xFFEDE1D4)),
    (0.6, ui.Color(0xFFF8E8D0)),
    (0.72, ui.Color(0xFFFCE1B4)),
    (0.8, ui.Color(0xFFF8D2A0)),
    (0.84, ui.Color(0xFFEDC08E)),
    (1, ui.Color(0xFFD8AA7E)),
  ];

  /// Noon's own sky (#569: the plate's grey-blue top made it grey): a
  /// clear blue overhead, the spec's pale noon blue, then Sunkissed's cream
  /// (`SkColors.cream`) and gold toward the horizon. No grey: every stop's
  /// colour is blue, cream or gold, only near-white where blue meets cream.
  static const _noon = <(double, ui.Color)>[
    (0, ui.Color(0xFF4FA8E2)),
    (0.15, ui.Color(0xFF6DB9E9)),
    (0.3, ui.Color(0xFF9ACFEE)),
    (0.45, ui.Color(0xFFC6E3EF)),
    (0.52, ui.Color(0xFFE4EEEA)),
    (0.6, ui.Color(0xFFFBF1DE)),
    (0.72, ui.Color(0xFFFBE6BE)),
    (0.8, ui.Color(0xFFF6D59A)),
    (0.84, ui.Color(0xFFF0C77E)),
    (1, ui.Color(0xFFE9B96A)),
  ];

  /// Where the stops of the sky's gradient sit.
  static const stops = [
    0.0,
    0.15,
    0.3,
    0.45,
    0.52,
    0.6,
    0.72,
    0.8,
    0.84,
    1.0,
  ];

  /// The horizon: the sun sets behind it.
  static const horizon = 0.82;

  /// The sun's disc radius and its glow's, in frame widths.
  static const sunRadius = 0.055;
  static const glowRadius = 0.3;

  static ui.Color _lerpStops(List<(double, ui.Color)> s, double y) {
    for (var i = 1; i < s.length; i++) {
      if (y <= s[i].$1) {
        final f = (y - s[i - 1].$1) / (s[i].$1 - s[i - 1].$1);
        return ui.Color.lerp(s[i - 1].$2, s[i].$2, f)!;
      }
    }
    return s.last.$2;
  }

  static double _mul(double base, double grade, double a) =>
      base * (1 - a + a * grade);

  /// The sky's colour at height [y] (0 top, 1 bottom) for [g]: the plate's
  /// colour, multiplied by the grade's gradient (top / mid at 0.6 / bottom,
  /// SUNKISSED.md §2, scene 3) at its alpha, then dimmed by its darken;
  /// noon is its own clear blue to cream and gold (#569).
  static ui.Color colorAt(SkGrade g, double y) {
    if (g == SkGrade.noon) return _lerpStops(_noon, y);
    final base = _lerpStops(_base, y);
    final grade = _lerpStops([(0, g.top), (0.6, g.mid), (1, g.bottom)], y);
    final k = 1 - g.dark;
    // The darken is rgba(30, 20, 50, dark) over the graded sky.
    double ch(double b, double gr, double dim) =>
        _mul(b, gr, g.alpha) * k + dim / 255 * g.dark;
    return ui.Color.from(
      alpha: 1,
      red: ch(base.r, grade.r, 30),
      green: ch(base.g, grade.g, 20),
      blue: ch(base.b, grade.b, 50),
    );
  }

  static final _gradients = <SkGrade, ui.Shader>{};

  static ui.Shader _gradient(SkGrade g) => _gradients[g] ??= ui.Gradient.linear(
    ui.Offset.zero,
    const ui.Offset(0, _h),
    [
      for (final s in stops) colorAt(g, s),
    ],
    stops,
  );

  /// The sun's centre (fractions of the frame) at scene progress [p]: on
  /// its arc, Δx = ±0.06, rising and falling by 0.015, drifting by the
  /// grade's slope.
  static (double, double) sunAt(SkGrade g, double p) => (
    g.sunX + (p - 0.5) * 0.12,
    g.sunY - math.sin(p * math.pi) * 0.015 + (p - 0.5) * g.sunSlope,
  );

  /// The sky of [g] over the frame (and past it, for the camera), the sun
  /// at scene progress [p], the wisps at film time [t].
  static void draw(ui.Canvas canvas, SkGrade g, double p, double t) {
    const big = ui.Rect.fromLTWH(-_w, -_h, _w * 3, _h * 3);
    canvas.drawRect(big, ui.Paint()..shader = _gradient(g));

    // The sun's glow: a soft screen gradient, no hard edge, no blur.
    final (fx, fy) = sunAt(g, p);
    final sx = fx * _w;
    final sy = fy * _h;
    const r = _w * glowRadius;
    canvas.drawCircle(
      ui.Offset(sx, sy),
      r,
      ui.Paint()
        ..blendMode = ui.BlendMode.screen
        ..shader = ui.Gradient.radial(
          ui.Offset(sx, sy),
          r,
          [
            g.glow.withValues(alpha: g.glow.a * 0.7),
            g.glow.withValues(alpha: g.glow.a * 0.18),
            g.glow.withValues(alpha: 0),
          ],
          const [0, 0.35, 1],
        ),
    );

    // The disc, clipped at the horizon, with a thin soft rim.
    canvas.save();
    canvas.clipRect(const ui.Rect.fromLTRB(-_w, -_h, _w * 2, _h * horizon));
    const sr = _w * sunRadius;
    canvas.drawCircle(
      ui.Offset(sx, sy),
      sr * 1.35,
      ui.Paint()
        ..shader = ui.Gradient.radial(
          ui.Offset(sx, sy),
          sr * 1.35,
          [
            g.sun,
            g.sun,
            g.sun.withValues(alpha: 0),
          ],
          const [0, 0.72, 1],
        ),
    );
    canvas.restore();

    _wisps(canvas, g, t);
  }

  /// Four thin wisps drifting left to right at 0.012–0.024 frame widths a
  /// second (the engine's cloud drift and breathing alpha), drawn as long,
  /// flat ellipses of a soft gradient: no round blobs.
  static void _wisps(ui.Canvas canvas, SkGrade g, double t) {
    final light = g == SkGrade.dusk
        ? const ui.Color(0xFFFFD9C8)
        : const ui.Color(0xFFFFFBF4);
    for (var i = 0; i < 4; i++) {
      final len = 300 * (0.7 + skH2(i, 23) * 0.5);
      final x =
          ((skH2(i, 21) * 1.4 + t * (0.012 + i * 0.004)) % 1.6 - 0.3) * _w;
      final y = _h * (0.08 + skH2(i, 22) * 0.45);
      final a = skSat(0.5 + 0.2 * math.sin(t * 0.3 + i)) * 0.55;
      // Two or three streaks a wisp, each a stretched radial gradient.
      for (var k = 0; k < 3; k++) {
        final sl = len * (k == 0 ? 1 : 0.55 - k * 0.08);
        final cx = x + len * (k == 0 ? 0.5 : 0.25 + skH2(i * 3 + k, 24) * 0.6);
        final cy = y + 48 + (k == 0 ? 0 : (k.isOdd ? -1 : 1) * 9.0);
        final th = k == 0 ? 12.0 : 7.0;
        canvas.save();
        canvas.translate(cx, cy);
        canvas.scale(1, th / (sl / 2));
        canvas.drawCircle(
          ui.Offset.zero,
          sl / 2,
          ui.Paint()
            ..shader = ui.Gradient.radial(
              ui.Offset.zero,
              sl / 2,
              [
                light.withValues(alpha: a * (k == 0 ? 1 : 0.75)),
                light.withValues(alpha: a * (k == 0 ? 0.55 : 0.4)),
                light.withValues(alpha: 0),
              ],
              const [0, 0.5, 1],
            ),
        );
        canvas.restore();
      }
    }
  }
}
