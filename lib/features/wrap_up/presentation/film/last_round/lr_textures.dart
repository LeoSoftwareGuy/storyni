import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'lr_ambient.dart';
import 'lr_random.dart';
import 'lr_text.dart';

/// Last Round's chalk texture (#476; LAST_ROUND_SPEC §3.5): a 160 px tile
/// of seeded fractal noise whose alpha is `2.15 − 2.6 · n`, so chalk
/// strokes are solid with speckled gaps. Made once, procedurally (no image
/// file), before the first frame.
abstract final class LrChalkMask {
  static const size = 160;

  static ui.Image? _image;
  static Future<ui.Image>? _loading;

  static ui.Image? get cached => _image;

  static Future<ui.Image> load() => _loading ??= _make().then((image) {
    return _image = image;
  });

  static Future<ui.Image> _make() {
    final noise = _fractal(size, LrRandom(1300));
    final pixels = Uint8List(size * size * 4);
    for (var i = 0; i < size * size; i++) {
      final a = (2.15 - 2.6 * noise[i]).clamp(0.0, 1.0);
      pixels
        ..[i * 4] = 255
        ..[i * 4 + 1] = 255
        ..[i * 4 + 2] = 255
        ..[i * 4 + 3] = (a * 255).round();
    }
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      pixels,
      size,
      size,
      ui.PixelFormat.rgba8888,
      done.complete,
    );
    return done.future;
  }

  /// Two octaves of tiling value noise in 0–1, fine like the prototype's
  /// `baseFrequency 1.3`.
  static Float64List _fractal(int n, LrRandom r) {
    final out = Float64List(n * n);
    for (final (cell, weight) in const [(4, .6), (2, .4)]) {
      final g = n ~/ cell;
      final grid = [for (var i = 0; i < g * g; i++) r.next()];
      double at(int x, int y) => grid[(y % g) * g + (x % g)];
      for (var y = 0; y < n; y++) {
        for (var x = 0; x < n; x++) {
          final fx = x / cell, fy = y / cell;
          final x0 = fx.floor(), y0 = fy.floor();
          final tx = _smooth(fx - x0), ty = _smooth(fy - y0);
          final top = at(x0, y0) + (at(x0 + 1, y0) - at(x0, y0)) * tx;
          final bottom =
              at(x0, y0 + 1) + (at(x0 + 1, y0 + 1) - at(x0, y0 + 1)) * tx;
          out[y * n + x] += weight * (top + (bottom - top) * ty);
        }
      }
    }
    // Stretch to 0–1 around its mean, as turbulence spreads.
    var mean = 0.0;
    for (final v in out) {
      mean += v;
    }
    mean /= out.length;
    for (var i = 0; i < out.length; i++) {
      out[i] = (.5 + (out[i] - mean) * 2.2).clamp(0.0, 1.0);
    }
    return out;
  }

  static double _smooth(double t) => t * t * (3 - 2 * t);

  /// Masks what was drawn since the matching `saveLayer` over [bounds]
  /// with the chalk texture, then restores.
  static void apply(Canvas canvas, Rect bounds) {
    final mask = _image;
    if (mask != null) {
      canvas.drawRect(
        bounds,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ImageShader(
            mask,
            TileMode.repeated,
            TileMode.repeated,
            Matrix4Values.translation(0, 0),
          ),
      );
    }
    canvas.restore();
  }

  /// Draws [paint] (in frame units) through the chalk mask.
  static void draw(Canvas canvas, Rect bounds, void Function() paint) {
    final b = bounds.inflate(math.max(8, bounds.height * .3));
    canvas.saveLayer(b, Paint());
    paint();
    apply(canvas, b);
  }

  /// [painter] as chalk: [LrText.draw] through the mask.
  static void text(
    Canvas canvas,
    TextPainter painter,
    Offset at, {
    Offset anchor = Offset.zero,
    double opacity = 1,
    double reveal = 1,
  }) {
    if (opacity <= 0 || reveal <= 0) return;
    final topLeft = at.translate(
      -painter.width * anchor.dx,
      -painter.height * anchor.dy,
    );
    draw(
      canvas,
      topLeft & painter.size,
      () => LrText.draw(
        canvas,
        painter,
        at,
        anchor: anchor,
        opacity: opacity,
        reveal: reveal,
      ),
    );
  }
}
